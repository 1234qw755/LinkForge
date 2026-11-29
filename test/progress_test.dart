import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/app_state.dart';
import 'package:linkforge/services/net.dart';
import 'package:linkforge/services/upload_runner.dart';

/// 第一个请求返回 500（模拟失败节点），第二个请求返回直链（模拟备用节点）。
class _FlakyServer {
  late HttpServer server;
  int hits = 0;
  final int failFirstN;

  _FlakyServer(this.failFirstN);

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      hits++;
      await req.drain<void>();
      if (hits <= failFirstN) {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } else {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType('application', 'json')
          ..write('{"url":"https://example.com/ok.bin"}');
        await req.response.close();
      }
    });
  }

  String get base => 'http://127.0.0.1:${server.port}';
  Future<void> stop() => server.close(force: true);
}

void main() {
  late Directory tmp;
  late File file;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('prog_test');
    file = File('${tmp.path}/x.bin');
    await file.writeAsBytes(List<int>.filled(8192, 3));
  });

  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  test('底层 upload：服务端报错时进度绝不到 100%', () async {
    final srv = _FlakyServer(1); // 第一次必失败
    await srv.start();
    final node = Node('flaky', 'Flaky', 'text', '${srv.base}/up', '${srv.base}/', 't');

    final seen = <int>[];
    final r = await upload(
      node: node,
      filePath: file.path,
      fileName: 'x.bin',
      fileSize: await file.length(),
      control: UploadControl(),
      progress: seen.add,
    );

    expect(r.url, isNull, reason: 'HTTP 500 应判失败');
    expect(seen, isNot(contains(100)), reason: '失败时进度绝不能出现 100%');
    await srv.stop();
  });

  test('底层 upload：真正拿到直链后才回调 100%', () async {
    final srv = _FlakyServer(0); // 全部成功
    await srv.start();
    final node = Node('ok', 'OK', 'text', '${srv.base}/up', '${srv.base}/', 't');

    final seen = <int>[];
    final r = await upload(
      node: node,
      filePath: file.path,
      fileName: 'x.bin',
      fileSize: await file.length(),
      control: UploadControl(),
      progress: seen.add,
    );

    expect(r.url, isNotNull);
    expect(seen.last, 100, reason: '成功后最后一步才到 100%');
    await srv.stop();
  });

  test('换线时提示失败原因，不会在失败节点上显示 100%', () async {
    // 节点 A 永远失败，节点 B 成功。用两个独立 server 控制。
    final bad = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    bad.listen((req) async {
      await req.drain<void>();
      req.response.statusCode = HttpStatus.internalServerError;
      await req.response.close();
    });
    final good = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    good.listen((req) async {
      await req.drain<void>();
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('application', 'json')
        ..write('{"url":"https://example.com/good.bin"}');
      await req.response.close();
    });

    final nodeA = Node('bad', '坏节点', 'text', 'http://127.0.0.1:${bad.port}/up', 'http://127.0.0.1:${bad.port}/', 't');
    final nodeB = Node('good', '好节点', 'text', 'http://127.0.0.1:${good.port}/up', 'http://127.0.0.1:${good.port}/', 't');

    final state = AppState();
    // 记录 stage 历史
    final stages = <String>[];
    state.addListener(() => stages.add(state.stage));

    state.begin(['x.bin'], 1);
    await runUpload(
      state: state,
      files: [PickedFile(file.path, 'x.bin', await file.length())],
      nodeOrder: [nodeA, nodeB],
    );

    expect(state.success, 1, reason: '备用节点应成功');
    expect(state.pct, 100, reason: '最终成功进度为 100%');
    expect(stages.any((s) => s.contains('换用备用节点')), isTrue,
        reason: '换线时必须明确提示用户');
    expect(stages.any((s) => s.contains('等待服务器返回直链')), isTrue,
        reason: '数据发完等响应时要有明确提示，而不是让人误以为 100% 卡住');

    await bad.close(force: true);
    await good.close(force: true);
  });
}
