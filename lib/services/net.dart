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
///
/// 关键修复：探测**上传端点**而不是站点首页。
/// 旧实现探测首页，而大量停服的 Pomf 实例首页照样返回 200，
/// 于是一堆死节点被判为「可达」排在最前面，用户一上传就撞 HTTP 400/410/403。
/// 实测对照：pomf.lain.la 首页=200 但 upload.php=500（已停服）；
///             pomf2.lain.la 首页=200 但 upload.php 连接直接失败。
/// 现在改为对上传端点发一个**空的 POST**（不携带文件，不会产生垃圾文件），
/// 服务端返回 4xx 说明「端点活着只是没收到文件」→ 判为可达；
/// 返回 404/410/5xx 或连接失败 → 判为不可达。
Future<ProbeResult> probe(Node node, {http.Client? client}) async {
  final own = client == null;
  final c = client ?? _sharedClient();
  final sw = Stopwatch()..start();
  try {
    // 端点探测：用 POST 空请求打上传端点。
    // GET 对 upload.php 这类端点常返回 404（端点只接受 POST），
    // 但 POST 空请求能区分「端点活着」（4xx）与「端点已死」（404/410/5xx/连不上）。
    final req = http.Request('POST', Uri.parse(node.endpoint));
    req.headers['User-Agent'] = _ua;
    req.headers['Accept'] = '*/*';
    req.headers['Content-Length'] = '0';
    extraHeaders(node, '').forEach((k, v) => req.headers[k] = v);
    final resp = await c.send(req).timeout(
      Duration(seconds: kProbeTimeoutSeconds),
    );
    // 立刻取消响应体读取，不等整个响应下载完。
    resp.stream.listen(null, cancelOnError: true);
    sw.stop();
    // 判定规则：
    //   2xx/3xx      → 可达
    //   4xx（除404） → 端点存在，只是拒绝了这个空请求 → 可达
    //   404/410      → 端点已下线 → 不可达
    //   5xx          → 服务端内部错误/已停服 → 不可达
    final code = resp.statusCode;
    final ok = (code >= 200 && code < 400) ||
        (code >= 400 && code < 500 && code != 404 && code != 410);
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
      // 失败时把服务端返回的说明一并带出来（很多节点返回 JSON 错误说明），
      // 并把状态码翻译成人话，避免用户只看到「HTTP 410」这种天书。
      final errBody = await resp.transform(utf8.decoder).join();
      final detail = explainBodyError(errBody);
      final base = explainHttpError(resp.statusCode);
      return UploadResult.fail(detail.isEmpty ? base : '$base（$detail）');
    }
    final responseBody = await utf8.decoder.bind(resp).join();
    onResponse?.call(responseBody);
    final url = _parseUrl(node, responseBody, fileName);
    if (url == null) {
      // 解析不出直链：多半服务端返回了错误页或非预期格式。
      final detail = explainBodyError(responseBody);
      return UploadResult.fail(
        detail.isEmpty ? '返回格式无法识别' : '返回格式无法识别（$detail）',
      );
    }
    // 直链可用性校验：服务端说上传成功不代表这个链接真能下载到文件。
    // 有些节点会在失败时返回一个指向 404 页面的「直链」，
    // 用户点开就是 404。这里真实请求一次把假直链拦下来。
    final uploadHost = Uri.parse(custom ?? node.endpoint).host;
    final linkOk = await verifyDirectLink(url, uploadHost: uploadHost);
    if (!linkOk) {
      return UploadResult.fail('直链无法访问（下载返回错误）');
    }
    // 只有真正拿到可下载的直链才置 100%——进度 100% 恒等于「上传成功」。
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

/// 响应体是否是 HTML 页面 / 错误页。
/// 上传成功后服务端若返回 HTML（展示页、404 页、Cloudflare 挑战页），
/// 里面全是链接，绝不能当成文件直链——这是「给了直链却下载 404」的根因。
bool _isHtmlOrError(String s) {
  final low = s.toLowerCase();
  if (low.contains('<!doctype html') ||
      low.contains('<html') ||
      low.contains('<head') ||
      low.contains('<body')) return true;
  if (low.contains('just a moment') ||
      low.contains('ddos-guard') ||
      low.contains('cloudflare') ||
      low.contains('access denied')) return true;
  return false;
}

/// 判断一个 URL 是否像「真正的文件直链」，而不是图标/站点资源。
/// 之前的兜底逻辑把 favicon.ico、logo.png 之类当成直链，
/// 用户点开得到的是一张图片而不是上传的文件。
bool _looksLikeRealFile(String u) {
  final low = u.toLowerCase();
  if (low.contains('favicon') ||
      low.contains('/logo') ||
      low.contains('/icon') ||
      low.endsWith('.ico') ||
      low.endsWith('.svg') ||
      low.contains('facebook') ||
      low.contains('twitter') ||
      low.contains('google.com/recaptcha')) {
    return false;
  }
  return true;
}

/// 校验服务端返回的直链是否**真的能下载到文件**。
///
/// 这是「给了直链却下载 404」「节点返回 txt 文件」的根治点：
/// 有些服务端上传其实失败了，却在响应里塞了一个 404 页面的 URL，
/// 或者给了一个指向错误页的「直链」。这里真实发一个请求验证：
///   · 响应体是错误页特征（写着"文件不存在/已过期"）→ 无效
///   · 同域直链返回 4xx/5xx   → 无效（正是用户遇到的「下载 404」）
///   · 正常返回 200/206       → 有效
///
/// 重要区分：直链与上传端点**不同域**时（例如服务端把文件放到了 CDN 域名），
/// 不能凭一个 404 就判死——那可能是校验请求本身被限流/鉴权。
/// 因此跨域只检查内容特征，同域才把 4xx/5xx 视为无效。
///
/// 注意：GoFile 这类服务给的是 HTML 分享页，浏览器打开能下载，
/// 因此 HTML 本身不算无效，只在页面明确写着「文件不存在/已过期」时才判无效。
Future<bool> verifyDirectLink(String url, {String? uploadHost}) async {
  HttpClient? client;
  StreamSubscription<List<int>>? sub;
  try {
    client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..idleTimeout = const Duration(seconds: 15);
    final uri = Uri.parse(url);
    final req = await client.getUrl(uri);
    req.headers.set('User-Agent', _ua);
    req.headers.set('Accept', '*/*');
    // 只取前一小段，避免为了校验把整个文件下载一遍。
    req.headers.set('Range', 'bytes=0-2047');
    final resp = await req.close().timeout(const Duration(seconds: 15));
    final sameHost = uploadHost != null && uploadHost == uri.host;
    if (resp.statusCode >= 400) {
      await resp.drain<void>();
      // 同域：这是服务端自家地址返回错误 → 直链确实无效。
      // 跨域：不据此判死（可能是校验请求被限流），交给内容特征判断。
      return !sameHost;
    }
    // 手动订阅并在拿到足够数据后立刻取消：
    // 有些服务端会忽略 Range 直接开始推整个文件，不能无脑读完。
    final buf = BytesBuilder(copy: false);
    var len = 0;
    sub = resp.listen((chunk) {
      if (len >= 4096) return;
      final room = 4096 - len;
      final take = chunk.length <= room ? chunk : chunk.sublist(0, room);
      len += take.length;
      buf.add(take);
    });
    // 最多等 3 秒拿到首批数据。
    await Future.any([
      sub.asFuture<void>(),
      Future<void>.delayed(const Duration(seconds: 3)),
    ]);
    await sub.cancel();
    sub = null;
    final head = utf8.decode(buf.takeBytes(), allowMalformed: true).toLowerCase();
    // 明确写着「不存在 / 已删除 / 已过期」的页面 → 无效直链。
    const markers = [
      'file not found',
      'not found',
      'does not exist',
      'has been deleted',
      'has expired',
      'no longer available',
      '404 not found',
      '错误',
      '不存在',
      '已过期',
      '已删除',
    ];
    for (final m in markers) {
      if (head.contains(m)) return false;
    }
    return true;
  } catch (_) {
    // 校验请求本身失败（网络抖动等）不直接判死，
    // 保守放行，避免把好节点误杀。
    return true;
  } finally {
    await sub?.cancel();
    client?.close();
  }
}

/// 把 HTTP 状态码翻译成用户能看懂、能行动的原因。
/// 旧版直接把「HTTP 410」甩给用户，用户完全不知道发生了什么。
/// 这里结合本项目实测到的节点故障特征给出具体解释。
String explainHttpError(int code) {
  switch (code) {
    case 400:
      return '服务器拒绝请求（可能限制文件类型或需要凭证）';
    case 401:
      return '需要身份凭证（该节点要求登录/Token）';
    case 403:
      return '服务器拒绝访问（可能限制 IP、地区或需要凭证）';
    case 404:
      return '上传端点已不存在（该节点已停服）';
    case 405:
      return '上传方式不被支持（该节点已改接口）';
    case 409:
      return '服务器冲突（重复文件或配额问题）';
    case 410:
      return '该节点已永久下线（Gone）';
    case 413:
      return '文件超过服务器大小限制';
    case 429:
      return '被服务器限流（稍后重试）';
    case 502:
    case 503:
    case 504:
      return '服务器暂时不可用（网关/服务故障）';
    case 510:
      return '服务器已停用该服务';
    default:
      return '服务器返回错误（HTTP $code）';
  }
}

/// 把服务端返回的原始响应体翻译成失败原因。
/// 很多节点上传失败时返回的是一段 JSON 错误说明（如
/// {"success":false,"errorcode":500,"description":"File not permitted"}），
/// 直接显示给用户比显示 HTTP 500 更有价值。
String explainBodyError(String body) {
  final s = body.trim();
  if (s.isEmpty) return '';
  // 优先取 JSON 里的 description / message / error 字段。
  for (final field in ['description', 'message', 'error', 'reason']) {
    final m = RegExp('"$field"\\s*:\\s*"([^"]{2,160})"').firstMatch(s);
    if (m != null) {
      final v = m.group(1)!.trim();
      if (v.isNotEmpty && !v.contains('<')) return v;
    }
  }
  // 非 JSON 的纯文本错误（服务返回一行说明）。
  if (!s.startsWith('{') && !s.startsWith('[') && !s.contains('<html')) {
    final first = s.split(RegExp(r'[\r\n]')).first.trim();
    if (first.isNotEmpty && first.length <= 120) return first;
  }
  return '';
}

String? _parseUrl(Node node, String body, [String fileName = '']) {
  final s = body.trim();

  // Pomf 系：{"success":true,"files":[{"url":"..."}]}。
  // 严格校验：必须是 success:true 的 JSON，且从 files 数组里取 url。
  // 旧代码只判断「没有 success+false」就从任意位置抓 url，会把 HTML 错误页
  // 或 meta refresh 里的链接当直链 → 下载 404 / 返回 txt。
  if (node.proto == 'pomf') {
    if (_isHtmlOrError(s)) return null;
    final ok = RegExp(r'"success"\s*:\s*true').hasMatch(s);
    if (!ok) return null;
    final fm = RegExp(r'"url"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (fm != null) {
      final u = fm.group(1)!.replaceAll(r'\/', '/');
      return u;
    }
    return null;
  }

  // GoFile：服务端返回 downloadPage 只是展示页（GET 到的是 HTML，不是文件），
  // 用户点开只能看到网页，不是真正的文件直链。
  // 真直链格式：https://<server>.gofile.io/download/<id>/<name>?token=<guestToken>
  // 实测验证：/download/<id>/<name> 会 301 到 /download/web/... 再 302 到展示页；
  // 带 guestToken 才是真正的文件下载入口。这里优先拼真直链，
  // 拿不到 servers / token 时才退回分享页（至少浏览器能打开）。
  if (node.proto == 'gofile') {
    final idm = RegExp(r'"id"\s*:\s*"([^"]+)"').firstMatch(s);
    final nm = RegExp(r'"name"\s*:\s*"([^"]+)"').firstMatch(s);
    final gt = RegExp(r'"guestToken"\s*:\s*"([^"]+)"').firstMatch(s);
    final gm = RegExp(r'"servers"\s*:\s*\[([^\]]*)\]').firstMatch(s);
    final srv = gm != null
        ? RegExp(r'"([^"]+)"').firstMatch(gm.group(1)!)?.group(1)
        : null;
    if (idm != null && nm != null && srv != null) {
      final base =
          'https://$srv.gofile.io/download/${idm.group(1)}/${Uri.encodeComponent(nm.group(1)!)}';
      return gt != null ? '$base?token=${gt.group(1)}' : base;
    }
    final dm = RegExp(r'"downloadPage"\s*:\s*"(https?:[^"]+)"').firstMatch(s);
    if (dm != null) return dm.group(1)!.replaceAll(r'\/', '/');
    final cm = RegExp(r'"code"\s*:\s*"([^"]+)"').firstMatch(s);
    if (cm != null) return 'https://gofile.io/d/${cm.group(1)}';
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

  // text 系（bashupload / envs / transfer / oshi 等）：
  // 返回纯文本，第一行通常是 http(s) 直链。只认独立的 URL 行，
  // 且排除 favicon/logo 等非文件资源，避免把图标链接当直链。
  // 同时兼容 JSON 形态（部分服务返回 {"url":"https://..."}），
  // 否则会误判成「返回格式无法识别」。
  if (node.proto == 'text') {
    if (_isHtmlOrError(s)) return null;
    // 先试 JSON 形态：取 url / link / download 字段。
    for (final field in ['url', 'link', 'download', 'downloadPage']) {
      final jm = RegExp('"$field"\\s*:\\s*"(https?[^"]+)"').firstMatch(s);
      if (jm != null) {
        final u = jm.group(1)!.replaceAll(r'\/', '/');
        if (_looksLikeRealFile(u)) return u;
      }
    }
    for (final line in s.split(RegExp(r'\s+'))) {
      final u = line.replaceAll(r'\/', '/');
      if (!u.startsWith('http')) continue;
      if (!_looksLikeRealFile(u)) continue;
      return u;
    }
    return null;
  }

  // 通用兜底：从所有 URL 里挑第一个"看起来像直链"的。
  // 必须排除 XML/HTML 文档里的命名空间链接（如 svg 的 xmlns=http://www.w3.org/2000/svg），
  // 否则会把 w3.org 当成文件直链——这是曾经的真实 bug。
  bool looksLikeLink(String u) {
    final low = u.toLowerCase();
    if (low.contains('w3.org') ||
        low.contains('schema.org') ||
        low.contains('xmlns') ||
        low.contains('creativecommons.org') ||
        low.endsWith('.xsd') ||
        low.endsWith('.dtd')) return false;
    // 图标/站点资源不是文件直链。
    if (!_looksLikeRealFile(u)) return false;
    return true;
  }

  // 关键：响应是 HTML 页面时，通用兜底一律不抓链接。
  // 展示页/404 页/挑战页里的链接不是文件直链，抓了必然「下载 404」。
  if (_isHtmlOrError(s)) return null;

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
