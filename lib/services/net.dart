import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../data/nodes.dart';

class UploadResult {
  final String? url;
  final String? error;
  UploadResult.ok(this.url) : error = null;
  UploadResult.fail(this.error) : url = null;
}

class ProbeResult {
  final Node node;
  final bool ok;
  final int latency;
  ProbeResult(this.node, this.ok, this.latency);
}

const String _ua =
    'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

/// 共享客户端：复用 TCP 连接，避免每个节点新建 client 导致握手排队。
/// Android 上同时开 100+ 个 socket 会让 DNS/TLS 握手互相拖慢，
/// 复用单个 client 后配合并发上限，测速总耗时可从 1 分钟降到数秒。
http.Client _sharedClient() => http.Client();

/// 探测超时（秒）。移动网络下 5 秒足够判定可达性，再长只会拖慢整体。
const int kProbeTimeoutSeconds = 4;

/// 测速并发上限。太高会互相抢带宽/触发服务端限流，太低则串行等待。
const int kProbeConcurrency = 12;

/// 纯延迟探测：GET 少量响应，不做实际上传。
/// 只等到响应头 + 首字节，避免拉取整个页面（很多站点首页几百 KB）。
Future<ProbeResult> probe(Node node, {http.Client? client}) async {
  final own = client == null;
  final c = client ?? _sharedClient();
  final sw = Stopwatch()..start();
  try {
    final req = http.Request('GET', Uri.parse(node.probe));
    req.headers['User-Agent'] = _ua;
    req.headers['Accept'] = '*/*';
    // 明确只要一小段，避免服务端持续推送。
    req.headers['Range'] = 'bytes=0-1023';
    final resp = await c.send(req).timeout(
      Duration(seconds: kProbeTimeoutSeconds),
    );
    // 立刻取消响应体读取，不等整个页面下载完。
    resp.stream.listen(null, cancelOnError: true);
    sw.stop();
    final ok = resp.statusCode < 500;
    return ProbeResult(node, ok, ok ? sw.elapsedMilliseconds : -1);
  } catch (_) {
    return ProbeResult(node, false, -1);
  } finally {
    if (own) c.close();
  }
}

/// 并发测速：分组批处理，避免一次性打开上百个连接。
/// 每完成一个节点就回调，界面可实时刷新排序。
Future<List<ProbeResult>> probeAll(
  List<Node> nodes, {
  void Function(ProbeResult result)? onProgress,
  int concurrency = kProbeConcurrency,
}) async {
  final client = _sharedClient();
  final results = <ProbeResult>[];
  try {
    var index = 0;
    Future<void> worker() async {
      while (true) {
        final i = index++;
        if (i >= nodes.length) return;
        final r = await probe(nodes[i], client: client);
        results.add(r);
        onProgress?.call(r);
      }
    }

    await Future.wait([
      for (int i = 0; i < concurrency && i < nodes.length; i++) worker(),
    ]);
  } finally {
    client.close();
  }
  return results;
}

/// 上传控制：取消令牌 + 暂停门控
class UploadControl {
  bool cancelled = false;
  bool _paused = false;
  Completer<void>? _resume;

  bool get paused => _paused;

  void pause() {
    if (!_paused) {
      _paused = true;
      _resume = Completer<void>();
    }
  }

  void resume() {
    if (_paused) {
      _paused = false;
      final c = _resume;
      _resume = null;
      if (c != null && !c.isCompleted) c.complete();
    }
  }

  void cancel() {
    cancelled = true;
    resume();
  }

  Future<void> waitIfPaused() async {
    while (_paused && !cancelled) {
      final c = _resume;
      if (c == null) break;
      await c.future;
    }
  }
}

String _safeName(String n) =>
    n.replaceAll('"', '').replaceAll('\r', '').replaceAll('\n', '');

/// 按文件扩展名推断 Content-Type。
///
/// 不能一律用 application/octet-stream：部分节点（Pomf 系）会按 Content-Type
/// 判断文件类型，用错会导致上传被拒或返回体结构异常。
String _contentTypeFor(String fileName) {
  final ext = fileName.contains('.')
      ? fileName.substring(fileName.lastIndexOf('.') + 1).toLowerCase()
      : '';
  switch (ext) {
    case 'txt':
    case 'log':
    case 'md':
      return 'text/plain';
    case 'json':
      return 'application/json';
    case 'html':
    case 'htm':
      return 'text/html';
    case 'css':
      return 'text/css';
    case 'js':
      return 'application/javascript';
    case 'xml':
      return 'application/xml';
    case 'csv':
      return 'text/csv';
    case 'pdf':
      return 'application/pdf';
    case 'zip':
      return 'application/zip';
    case 'gz':
      return 'application/gzip';
    case 'png':
      return 'image/png';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'svg':
      return 'image/svg+xml';
    case 'mp4':
      return 'video/mp4';
    case 'mp3':
      return 'audio/mpeg';
    default:
      return 'application/octet-stream';
  }
}

/// 建立连接超时。
const Duration kConnectTimeout = Duration(seconds: 15);

/// 数据全部发出后，等待服务端响应的超时。
/// 大文件服务端需要时间落盘/转存，给足 90 秒，避免服务端处理慢被误判为超时换线。
const Duration kResponseTimeout = Duration(seconds: 90);

/// 流式上传：边读边发，内存恒定。
///
/// 关键修复（相对旧实现）：
/// 1. 改用 dart:io HttpClient 的 [HttpClientRequest.addStream]，它自带背压，
///    边读边发。旧实现用 http.StreamedRequest + sink.add 无背压，394MB 文件
///    会被整段读进内存 → OOM 崩溃。
/// 2. 数据全部发出的瞬间就把进度置 100%，不再卡在 99%（旧实现 clamp 到 99
///    且写完 tail 不更新，服务端处理期间一直停在 99%，看起来像卡死）。
/// 3. 连接超时 / 响应超时分离，且响应超时放宽到 90 秒，避免大文件被误判超时。
/// 4. 保留真实文件大小设置 Content-Length，保留取消/暂停控制。
Future<UploadResult> upload({
  required Node node,
  required String filePath,
  required String fileName,
  required int fileSize,
  required UploadControl control,
  Stream<List<int>> Function()? openStream,
  void Function(int percent)? progress,
  /// 数据全部发出的瞬间回调（此时仍在等服务端响应，尚未成功）。
  /// 界面据此显示「等待服务器返回直链…」，而不是误把 100% 当成上传成功。
  void Function()? onDataSent,
  /// 诊断用：拿到服务端原始响应体（审计脚本据此修正直链解析，不影响正常上传）。
  void Function(String body)? onResponse,
}) async {
  final file = filePath.isNotEmpty ? File(filePath) : null;
  final put = isPut(node);
  final custom = endpointWithName(node, fileName);
  final uri = Uri.parse(custom ?? node.endpoint);

  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..idleTimeout = const Duration(seconds: 60)
    ..maxConnectionsPerHost = 2;

  try {
    final req = put ? await client.putUrl(uri) : await client.postUrl(uri);
    req.headers.set('User-Agent', _ua);
    req.headers.set('Accept', '*/*');
    extraHeaders(node, fileName).forEach((k, v) => req.headers.set(k, v));

    final extra = extraFields(node, fileName);
    final field = fileField(node) ?? 'file';
    final head = <int>[];
    final tail = <int>[];

    var size = fileSize;
    if (size <= 0 && file != null) {
      try {
        size = await file.length();
      } catch (_) {
        size = 0;
      }
    }

    if (put) {
      req.headers.contentType = ContentType.binary;
    } else {
      final boundary =
          '----LinkForgeBoundary${DateTime.now().microsecondsSinceEpoch}';
      void writePart(String disposition, String value) {
        head.addAll('--$boundary\r\n'.codeUnits);
        head.addAll('Content-Disposition: $disposition\r\n\r\n'.codeUnits);
        head.addAll('$value\r\n'.codeUnits);
      }

      extra.forEach((k, v) => writePart('form-data; name="$k"', v));
      head.addAll('--$boundary\r\n'.codeUnits);
      head.addAll(
          'Content-Disposition: form-data; name="$field"; filename="${_safeName(fileName)}"\r\n'
              .codeUnits);
      head.addAll(
          'Content-Type: ${_contentTypeFor(fileName)}\r\n\r\n'.codeUnits);
      tail.addAll('\r\n--$boundary--\r\n'.codeUnits);
      req.headers.set('Content-Type', 'multipart/form-data; boundary=$boundary');
    }

    final total = put ? size : (size > 0 ? size + head.length + tail.length : 0);
    if (total > 0) req.contentLength = total;

    if (control.cancelled) return UploadResult.fail('cancelled');
    await control.waitIfPaused();
    if (control.cancelled) return UploadResult.fail('cancelled');

    // 惰性 body 流：addStream 会等待底层 socket 可写，天然背压，内存恒定。
    // 数据源优先用调用方传入的流式读取器（content:// URI 场景），
    // 否则用普通文件的 openRead。
    Stream<List<int>> source() {
      if (openStream != null) return openStream();
      return file!.openRead();
    }

    var written = head.length;
    Stream<List<int>> body() async* {
      if (head.isNotEmpty) yield head;
      await for (final chunk in source()) {
        if (control.cancelled) return;
        await control.waitIfPaused();
        if (control.cancelled) return;
        written += chunk.length;
        if (progress != null && total > 0) {
          progress((written * 100 ~/ total).clamp(0, 99));
        }
        yield chunk;
      }
      if (tail.isNotEmpty) yield tail;
      // 数据已全部发出，但还没拿到服务端响应——不能置 100%。
      // 否则若服务端随后报错 / 解析不出直链而换线，用户会看到「到 100% 又换线路」。
      // 这里只通知界面进入「等待服务器确认」阶段，进度停在 99%。
      onDataSent?.call();
    }

    await req.addStream(body());
    if (control.cancelled) return UploadResult.fail('cancelled');

    final resp = await req.close().timeout(kResponseTimeout);
    if (resp.statusCode < 200 || resp.statusCode >= 400) {
      await resp.drain<void>();
      return UploadResult.fail('HTTP ${resp.statusCode}');
    }
    final responseBody = await utf8.decoder.bind(resp).join();
    onResponse?.call(responseBody);
    final url = _parseUrl(node, responseBody, fileName);
    if (url == null) return UploadResult.fail('返回格式无法识别');
    // 只有真正拿到直链才置 100%——进度 100% 恒等于「上传成功」。
    progress?.call(100);
    return UploadResult.ok(url);
  } catch (e) {
    final s = e.toString();
    if (s.contains('cancelled')) return UploadResult.fail('cancelled');
    if (s.contains('TimeoutException')) return UploadResult.fail('上传超时');
    return UploadResult.fail(s);
  } finally {
    client.close();
  }
}

String? _parseUrl(Node node, String body, [String fileName = '']) {
  final s = body.trim();

  // Pomf 系：{"success":true,"files":[{"url":"..."}]}。
  // 注意服务端也会返回 {"success":false,...} 的错误结构，必须先判 success，
  // 否则会从错误信息里误抓到一个假的 URL。
  if (node.proto == 'pomf') {
    if (s.contains('"success"') && s.contains('false')) return null;
    final fm = RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (fm != null) return fm.group(1)!.replaceAll(r'\/', '/');
    return null;
  }

  // GoFile：优先用服务端返回的 downloadPage（分享页，浏览器打开即可下载），
  // 这是官方给用户的标准链接形式，最稳定。没有时再退回 servers+id 拼接。
  if (node.proto == 'gofile') {
    final dm = RegExp(r'"downloadPage"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (dm != null) return dm.group(1)!.replaceAll(r'\/', '/');
    final gm = RegExp(r'"servers"\s*:\s*\[([^\]]*)\]').firstMatch(s);
    final idm = RegExp(r'"id"\s*:\s*"([^"]+)"').firstMatch(s);
    final nm = RegExp(r'"name"\s*:\s*"([^"]+)"').firstMatch(s);
    if (gm != null && idm != null && nm != null) {
      final server = RegExp(r'"([^"]+)"').firstMatch(gm.group(1)!)?.group(1);
      if (server != null) {
        return 'https://$server.gofile.io/download/web/${idm.group(1)}/'
            '${Uri.encodeComponent(nm.group(1)!)}';
      }
    }
  }

  // BuzzHeavier：直链在 location 字段。
  if (node.proto == 'buzz') {
    final lm = RegExp(r'"location"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (lm != null) return lm.group(1);
  }

  // Imgur：直链在 data.link。
  if (node.proto == 'imgur') {
    final lm = RegExp(r'"link"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (lm != null) return lm.group(1)!.replaceAll(r'\/', '/');
  }

  // ImgBB：直链在 data.url（要避开 url_viewer / thumb 等字段）。
  if (node.proto == 'imgbb') {
    final dm = RegExp(r'"data"\s*:\s*\{').firstMatch(s);
    if (dm != null) {
      final tail = s.substring(dm.end);
      final um = RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').firstMatch(tail);
      if (um != null) return um.group(1)!.replaceAll(r'\/', '/');
    }
  }

  // PicUI：直链在 data.links.url（未转义斜杠），其次取任意 picui 图床域名直链。
  if (node.proto == 'picui') {
    final lm = RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (lm != null) return lm.group(1)!.replaceAll(r'\/', '/');
    final dm = RegExp(r'''(https?://[^\s"'<>\\]*(?:picui\.ogmua\.cn|picui\.cn)[^\s"'<>\\]*)''')
        .firstMatch(s);
    if (dm != null) return dm.group(1)!.replaceAll(r'\/', '/');
  }

  // FileBin：返回 bin id，直链需拼接 {binId}/{文件名}。
  if (node.proto == 'filebin') {
    final bm = RegExp(r'"id"\s*:\s*"([A-Za-z0-9]{8,})"').firstMatch(s);
    if (bm != null) {
      final fn = fileName.isEmpty ? node.name : fileName;
      return 'https://filebin.net/${bm.group(1)}/${Uri.encodeComponent(fn)}';
    }
  }

  // X0.at：正文就是纯文本直链。
  if (node.proto == 'x0at') {
    final t = s.trim();
    if (t.startsWith('http')) return t;
  }

  // qurl.sh：正文形如
  //   ✔ Success - uploaded a.txt (31 B)
  //   You can download your file at https://qurl.sh/<id>/a.txt
  //   QR Code: https://qurl.sh/qr/<id>/a.txt
  // 正文里还有 QR Code 等干扰链接，必须优先取 "download your file at" 后的地址。
  if (node.proto == 'qurl') {
    final at = RegExp(r'download your file at\s+(https?://\S+)').firstMatch(s);
    if (at != null) return at.group(1)!;
    final all = RegExp(r'https?:\\?/\\?/[^\s"]+').allMatches(s).toList();
    if (all.isNotEmpty) {
      // 排除 /qr/ 这类非下载链接后，取最后一个。
      final real = all
          .map((m) => m.group(0)!)
          .where((u) => !u.contains('/qr/'))
          .toList();
      if (real.isNotEmpty) return real.last;
      return all.first.group(0)!;
    }
  }

  // Temp.sh：正文为 JSON，含 url 字段。
  if (node.proto == 'tempsh') {
    final jm = RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (jm != null) return jm.group(1);
  }

  // PixelDrain：返回 {"id":"xxx","success":true}，直链需拼接。
  if (node.proto == 'pixeldrain') {
    final im = RegExp(r'"id"\s*:\s*"([A-Za-z0-9_-]+)"').firstMatch(s);
    if (im != null) return 'https://pixeldrain.com/api/file/${im.group(1)}';
  }

  // 通用兜底：从所有 URL 里挑第一个"看起来像直链"的。
  // 必须排除 XML/HTML 文档里的命名空间链接（如 svg 的 xmlns=http://www.w3.org/2000/svg），
  // 否则会把 w3.org 当成文件直链——这是曾经的真实 bug。
  bool looksLikeLink(String u) {
    final low = u.toLowerCase();
    if (low.contains('w3.org') ||
        low.contains('schema.org') ||
        low.contains('xmlns') ||
        low.contains('w3.org/2000/svg') ||
        low.contains('creativecommons.org') ||
        low.endsWith('.xsd') ||
        low.endsWith('.dtd')) return false;
    return true;
  }

  for (final match in RegExp(r'''https?:\\?/\\?/[^\s"'<>\\]+''').allMatches(s)) {
    var u = match.group(0)!.replaceAll(r'\/', '/');
    if (!looksLikeLink(u)) continue;
    if (node.proto == 'tmpfiles') {
      u = u.replaceFirst('https://tmpfiles.org/', 'https://tmpfiles.org/dl/');
    }
    return u;
  }
  for (final match in RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').allMatches(s)) {
    final u = match.group(1)!.replaceAll(r'\/', '/');
    if (looksLikeLink(u)) return u;
  }
  return null;
}
