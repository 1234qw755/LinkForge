import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/net.dart';

/// 本地回环 HTTP 服务：用于验证上传是否真的能把文件发出去并拿到直链。
class _EchoServer {
  late HttpServer server;
  int receivedBytes = 0;
  bool sawContentLength = false;
  int contentLengthHeader = -1;
  String? body;

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final lenHeader = req.headers.value('content-length');
      sawContentLength = lenHeader != null;
      contentLengthHeader = int.tryParse(lenHeader ?? '') ?? -1;

      final buf = <int>[];
      await for (final chunk in req) {
        buf.addAll(chunk);
      }
      receivedBytes = buf.length;
      body = String.fromCharCodes(buf);

      // 返回一个带直链的 JSON，模拟图床的响应。
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('application', 'json', charset: 'utf-8')
        ..write('{"url":"https://example.com/uploaded.bin"}');
      await req.response.close();
    });
  }

  String get base => 'http://127.0.0.1:${server.port}';
  Future<void> stop() => server.close(force: true);
}

void main() {
  // 注意：这里刻意不调用 TestWidgetsFlutterBinding.ensureInitialized()。
  // 该 binding 会拦截所有 HttpClient 请求并统一返回 400，导致本地回环
  // 服务端测试无法真实通信。纯 Dart 测试环境不受此限制。

  late Directory tmp;
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('linkforge_test');
  });
  tearDown(() async {
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  test('上传会真实发出文件并拿到直链（不再卡 0%）', () async {
    final server = _EchoServer();
    await server.start();

    // 构造一个 64KB 的文件，确保有多次 chunk 写入。
    final file = File('${tmp.path}/sample.bin');
    final payload = List<int>.generate(64 * 1024, (i) => i % 256);
    await file.writeAsBytes(payload);

    final node = Node(
      'local',
      'Local',
      'text',
      '${server.base}/upload',
      '${server.base}/',
      'test',
    );

    final control = UploadControl();
    final seen = <int>[];
    final result = await upload(
      node: node,
      filePath: file.path,
      fileName: 'sample.bin',
      fileSize: await file.length(),
      control: control,
      progress: seen.add,
    );

    expect(result.url, 'https://example.com/uploaded.bin',
        reason: '上传必须成功返回直链，而不是卡在 0%');

    // 服务端确实收到了完整的文件内容。
    expect(server.receivedBytes, greaterThan(payload.length),
        reason: '服务端应收到 multipart 头 + 文件体 + 尾');
    expect(server.body, contains('sample.bin'));

    // 进度必须真的推进过，而不是始终为 0。
    expect(seen, isNotEmpty, reason: '必须回调进度');
    expect(seen.last, 100, reason: '成功后进度应为 100%');
    expect(seen.any((p) => p > 0), isTrue, reason: '进度应出现非 0 的中间值');

    await server.stop();
  });

  test('上传设置了正确的 Content-Length（避免服务端挂起）', () async {
    final server = _EchoServer();
    await server.start();

    final file = File('${tmp.path}/a.bin');
    final payload = List<int>.generate(4096, (i) => i % 256);
    await file.writeAsBytes(payload);

    final node = Node(
      'local',
      'Local',
      'text',
      '${server.base}/upload',
      '${server.base}/',
      'test',
    );

    await upload(
      node: node,
      filePath: file.path,
      fileName: 'a.bin',
      fileSize: await file.length(),
      control: UploadControl(),
    );

    expect(server.sawContentLength, isTrue,
        reason: '必须带 Content-Length，否则服务端按 chunked 解析会一直等待');
    expect(server.contentLengthHeader, server.receivedBytes,
        reason: 'Content-Length 必须与实际发送字节数一致');

    await server.stop();
  });

  test('文件大小未知时自动读取真实大小', () async {
    final server = _EchoServer();
    await server.start();

    final file = File('${tmp.path}/b.bin');
    await file.writeAsBytes(List<int>.generate(2048, (i) => i % 256));

    final node = Node(
      'local',
      'Local',
      'text',
      '${server.base}/upload',
      '${server.base}/',
      'test',
    );

    // 传入 size = 0，模拟以前硬编码 0 的情况。
    final result = await upload(
      node: node,
      filePath: file.path,
      fileName: 'b.bin',
      fileSize: 0,
      control: UploadControl(),
    );

    expect(result.url, isNotNull);
    expect(server.sawContentLength, isTrue,
        reason: 'size=0 时应回退读取文件真实大小');

    await server.stop();
  });

  test('服务端返回错误时给出失败原因而不是卡住', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      await req.drain<void>();
      req.response.statusCode = HttpStatus.internalServerError;
      await req.response.close();
    });

    final file = File('${tmp.path}/c.bin');
    await file.writeAsBytes(List<int>.filled(512, 7));

    final node = Node(
      'local',
      'Local',
      'text',
      'http://127.0.0.1:${server.port}/upload',
      'http://127.0.0.1:${server.port}/',
      'test',
    );

    final result = await upload(
      node: node,
      filePath: file.path,
      fileName: 'c.bin',
      fileSize: 512,
      control: UploadControl(),
    );

    expect(result.url, isNull);
    expect(result.error, contains('500'), reason: '应报告具体 HTTP 状态码');

    await server.close(force: true);
  });

  test('取消后立即返回 cancelled', () async {
    final server = _EchoServer();
    await server.start();

    final file = File('${tmp.path}/d.bin');
    await file.writeAsBytes(List<int>.filled(1024, 1));

    final control = UploadControl()..cancel();

    final node = Node(
      'local',
      'Local',
      'text',
      '${server.base}/upload',
      '${server.base}/',
      'test',
    );

    final result = await upload(
      node: node,
      filePath: file.path,
      fileName: 'd.bin',
      fileSize: 1024,
      control: control,
    );

    expect(result.url, isNull);
    expect(result.error, 'cancelled');

    await server.stop();
  });

  group('直链解析（兼容 JSON 转义斜杠）', () {
    test('pomf 返回的 https:\\/\\/ 能正确还原为直链', () async {
      // 真实响应体：Pomf 系会把斜杠转义成 \/，之前正则写死 https?:// 导致解析失败。
      final body = '{\n'
          '    "success": true,\n'
          '    "files": [\n'
          '        {\n'
          '            "hash": "5e47ef81",\n'
          '            "name": "audit.txt",\n'
          '            "url": "https:\\/\\/pomf2.lain.la\\/f\\/letzjnaf.txt",\n'
          '            "size": 31\n'
          '        }\n'
          '    ]\n'
          '}';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        await req.drain<void>();
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType =
              ContentType('application', 'json', charset: 'utf-8')
          ..write(body);
        await req.response.close();
      });

      final file = File('${tmp.path}/e.txt');
      await file.writeAsString('hello');

      final node = Node(
        'pomf-test',
        'Pomf',
        'pomf',
        'http://127.0.0.1:${server.port}/upload.php',
        'http://127.0.0.1:${server.port}/',
        'Pomf',
      );

      final result = await upload(
        node: node,
        filePath: file.path,
        fileName: 'audit.txt',
        fileSize: 5,
        control: UploadControl(),
      );

      expect(result.url, 'https://pomf2.lain.la/f/letzjnaf.txt');

      await server.close(force: true);
    });

    test('pomf 返回 success:false 时不误抓假链接', () async {
      final body = '{"success":false,"errorcode":400,"description":"No input file(s)"}';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        await req.drain<void>();
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType =
              ContentType('application', 'json', charset: 'utf-8')
          ..write(body);
        await req.response.close();
      });

      final file = File('${tmp.path}/f.txt');
      await file.writeAsString('hello');

      final node = Node(
        'pomf-fail',
        'Pomf',
        'pomf',
        'http://127.0.0.1:${server.port}/upload.php',
        'http://127.0.0.1:${server.port}/',
        'Pomf',
      );

      final result = await upload(
        node: node,
        filePath: file.path,
        fileName: 'audit.txt',
        fileSize: 5,
        control: UploadControl(),
      );

      expect(result.url, isNull, reason: '错误响应不能被当成成功');
      // 错误信息现在会带上服务端返回的具体说明，便于用户判断原因。
      expect(result.error, contains('返回格式无法识别'));
      expect(result.error, contains('No input file(s)'));

      await server.close(force: true);
    });

    test('qurl.sh 的纯文本响应能取到最后的直链', () async {
      final body = '✔ Success - uploaded audit.txt (31 B)\n'
          '  Expires in 7 days or after 100 downloads, whichever comes first\n\n'
          'You can download your file at https://qurl.sh/a2e0f726fbfd409d/audit.txt\n'
          'QR Code: https://qurl.sh/qr/a2e0f726fbfd409d/audit.txt\n';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        await req.drain<void>();
        req.response
          ..statusCode = HttpStatus.ok
          ..write(body);
        await req.response.close();
      });

      final file = File('${tmp.path}/g.txt');
      await file.writeAsString('hello');

      final node = Node(
        'qurl-test',
        'qurl',
        'qurl',
        'http://127.0.0.1:${server.port}/',
        'http://127.0.0.1:${server.port}/',
        '7天',
      );

      final result = await upload(
        node: node,
        filePath: file.path,
        fileName: 'audit.txt',
        fileSize: 5,
        control: UploadControl(),
      );

      expect(result.url, 'https://qurl.sh/a2e0f726fbfd409d/audit.txt');

      await server.close(force: true);
    });
  });
}
