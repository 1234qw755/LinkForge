import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/app_state.dart';
import 'package:linkforge/services/upload_runner.dart';

/// 一个记录被请求次数的本地回环图床服务。
class _CountingServer {
  late HttpServer server;
  int hits = 0;

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      hits++;
      await req.drain<void>();
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('application', 'json')
        ..write('{"url":"https://example.com/${hits}.bin"}');
      await req.response.close();
    });
  }

  String get base => 'http://127.0.0.1:${server.port}';
  Future<void> stop() => server.close(force: true);
}

void main() {
  late Directory tmp;
  late File file;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('lock_test');
    file = File('${tmp.path}/x.bin');
    await file.writeAsBytes(List<int>.filled(4096, 3));
  });

  tearDown(() async {
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  test('用户选中节点 B 时，只上传 B，不碰排在前面的节点 A', () async {
    final a = _CountingServer();
    final b = _CountingServer();
    await a.start();
    await b.start();

    final nodeA = Node('A', '节点A', 'text', '${a.base}/up', '${a.base}/', 't');
    final nodeB = Node('B', '节点B', 'text', '${b.base}/up', '${b.base}/', 't');

    final state = AppState();
    state.begin(['x.bin'], 1);
    await runUpload(
      state: state,
      files: [PickedFile(file.path, 'x.bin', await file.length())],
      nodeOrder: [nodeA, nodeB],
      lockedNode: nodeB, // 用户明确选了 B
    );

    expect(a.hits, 0, reason: '锁定 B 时绝不能请求自动优选排在前面的 A');
    expect(b.hits, 1, reason: '必须且只上传一次到用户选中的 B');
    expect(state.node, '节点B', reason: '界面显示的节点必须是用户选中的 B');
    expect(state.success, 1);

    await a.stop();
    await b.stop();
  });
}
