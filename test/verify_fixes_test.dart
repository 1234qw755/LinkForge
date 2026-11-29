// 用本地 HttpServer 模拟各种真实故障场景，验证三个修复是否生效。
// 覆盖：
//   A. 停服站：首页 200，但 upload.php 返回 500  → 测速必须判为不可达
//   B. 端点 404 / 410                        → 必须判为不可达
//   C. 正常端点：空 POST 返回 400            → 必须判为可达
//   D. 假直链：上传返回 200，但直链指向 404 页 → 必须被拦截，不算成功
//   E. 真实直链：能下载到内容                 → 必须通过
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/net.dart';

var pass = 0;
var fail = 0;

void check(String name, bool ok, [String detail = '']) {
  if (ok) {
    pass++;
    print('  ✔ $name');
  } else {
    fail++;
    print('  ✘ $name  $detail');
  }
}

void main() {
  test('修复验证', () async {
  // ── 场景服务器 ──────────────────────────────────────────────
  final dead = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  dead.listen((req) async {
    final path = req.uri.path;
    if (path == '/') {
      req.response.statusCode = 200; // 首页活着 —— 旧逻辑会误判「可达」
      req.response.write('<html><body>Archive Team Pomf mirror</body></html>');
    } else if (path == '/upload.php') {
      req.response.statusCode = 500; // 上传端点已停服
      req.response.write('{"success":false,"errorcode":500,'
          '"description":"File not permitted or server error."}');
    } else {
      req.response.statusCode = 404;
    }
    await req.response.close();
  });

  final gone = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  gone.listen((req) async {
    req.response.statusCode = req.uri.path == '/' ? 200 : 410;
    req.response.write(req.uri.path == '/' ? 'home ok' : 'gone');
    await req.response.close();
  });

  final alive = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  alive.listen((req) async {
    req.response.statusCode = 400; // 端点活着，只是没收到文件
    req.response.write('{"success":false,"message":"No file uploaded"}');
    await req.response.close();
  });

  // 上传成功但直链是假的：指向一个返回 404 的地址
  final fakeLink = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  fakeLink.listen((req) async {
    if (req.uri.path == '/upload.php') {
      req.response.statusCode = 200;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'success': true,
        'files': [
          {'url': 'http://127.0.0.1:${fakeLink.port}/dead-file'}
        ]
      }));
    } else {
      req.response.statusCode = 404;
      req.response.write('<html><body>File not found</body></html>');
    }
    await req.response.close();
  });

  // 上传成功且直链真实可下载
  final realLink = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  realLink.listen((req) async {
    if (req.uri.path == '/upload.php') {
      req.response.statusCode = 200;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'success': true,
        'files': [
          {'url': 'http://127.0.0.1:${realLink.port}/good-file'}
        ]
      }));
    } else {
      req.response.statusCode = 200;
      req.response.write('REAL-FILE-CONTENT');
    }
    await req.response.close();
  });

  Node mk(String id, String host, int port, String path) => Node(
        id,
        id,
        'pomf',
        'http://$host:$port$path',
        'http://$host:$port/',
        'Pomf',
      );

  // ── A/B/C：测速判定 ────────────────────────────────────────
  print('\n[测速] 探测上传端点而非首页');
  final pDead = await probe(mk('dead', dead.address.address, dead.port, '/upload.php'));
  check('停服站（首页200/端点500）判为不可达', !pDead.ok,
      '实际 ok=${pDead.ok}');

  final pGone = await probe(mk('gone', gone.address.address, gone.port, '/upload.php'));
  check('410 Gone 判为不可达', !pGone.ok, '实际 ok=${pGone.ok}');

  final pAlive = await probe(mk('alive', alive.address.address, alive.port, '/upload.php'));
  check('活端点（空POST返回400）判为可达', pAlive.ok, '实际 ok=${pAlive.ok}');

  // ── D/E：直链校验 ──────────────────────────────────────────
  print('\n[直链] 校验返回的链接真能下载');
  final okFake = await verifyDirectLink(
      'http://127.0.0.1:${fakeLink.port}/dead-file',
      uploadHost: '127.0.0.1');
  check('指向404页的假直链被判无效', !okFake, '实际 $okFake');

  final okReal = await verifyDirectLink(
      'http://127.0.0.1:${realLink.port}/good-file');
  check('真实可下载直链判为有效', okReal, '实际 $okReal');

  // ── 错误码翻译 ─────────────────────────────────────────────
  print('\n[错误] HTTP 状态码翻译成人话');
  check('410 有中文解释', explainHttpError(410).contains('下线'),
      explainHttpError(410));
  check('403 有中文解释', explainHttpError(403).contains('拒绝'),
      explainHttpError(403));
  check('413 有中文解释', explainHttpError(413).contains('大小'),
      explainHttpError(413));
  check('510 有中文解释', explainHttpError(510).contains('停用'),
      explainHttpError(510));

  print('\n[错误] 解析服务端返回的 JSON 错误说明');
  final d1 = explainBodyError(
      '{"success":false,"errorcode":500,"description":"File not permitted"}');
  check('能取出 description', d1 == 'File not permitted', '实际 "$d1"');
  final d2 = explainBodyError('{"message":"No file uploaded"}');
  check('能取出 message', d2 == 'No file uploaded', '实际 "$d2"');
  check('HTML 不被当错误说明', explainBodyError('<html><body>x</body></html>') == '',
      '实际 "${explainBodyError('<html><body>x</body></html>')}"');

  await dead.close();
  await gone.close();
  await alive.close();
  await fakeLink.close();
  await realLink.close();

  print('\n===== 通过 $pass / 失败 $fail =====');
  });
}
