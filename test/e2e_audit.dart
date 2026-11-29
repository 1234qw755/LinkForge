import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/net.dart';

/// 真实端到端审计：探测 → 上传 → 拿直链 → 下载 → 校验内容。
/// 刻意不调用 TestWidgetsFlutterBinding.ensureInitialized()，
/// 否则 binding 会拦截所有 HttpClient 请求统一返回 400。

const String _marker = 'LinkForge-AUDIT-20261127-X7K2P9';
const String _ua =
    'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

class AuditRow {
  final String key;
  final String id;
  final String name;
  final String proto;
  final String endpoint;
  final String region;
  final String? time;
  bool probeOk = false;
  int probeMs = -1;
  bool uploadOk = false;
  String? url;
  String error = '';
  bool downloadOk = false;
  int downloadBytes = 0;
  bool contentMatch = false;

  AuditRow({
    required this.key,
    required this.id,
    required this.name,
    required this.proto,
    required this.endpoint,
    required this.region,
    this.time,
  });

  bool get pass => uploadOk && downloadOk;

  Map<String, dynamic> toJson() => {
        'key': key,
        'id': id,
        'name': name,
        'proto': proto,
        'endpoint': endpoint,
        'region': region,
        'time': time,
        'probeOk': probeOk,
        'probeMs': probeMs,
        'uploadOk': uploadOk,
        'url': url,
        'error': error,
        'downloadOk': downloadOk,
        'downloadBytes': downloadBytes,
        'contentMatch': contentMatch,
        'pass': pass,
      };
}

void main() {
  test('真实端到端审计', () async {
    final tmp = await Directory.systemTemp.createTemp('lf_audit');
    final file = File('${tmp.path}/audit.txt');
    await file.writeAsString(_marker);
    // 图床类协议只收图片，用 1x1 PNG 测试，避免把"格式不支持"误判为节点不可用。
    final imgFile = File('${tmp.path}/audit.png');
    await imgFile.writeAsBytes(const <int>[
      137,80,78,71,13,10,26,10,0,0,0,13,73,72,68,82,0,0,0,64,0,0,0,64,8,2,0,0,0,37,11,230,137,0,0,0,99,73,68,65,84,120,156,237,207,65,13,192,32,0,192,64,64,43,154,208,132,172,137,224,113,89,210,83,208,206,125,238,248,179,165,3,94,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,53,160,125,18,135,2,66,1,108,152,75,0,0,0,0,73,69,78,68,174,66,96,130,
    ]);
    bool isImageHost(String proto) => const {
          'freeimage', 'imgbb', 'imgur', 'smms', 'picui',
        }.contains(proto);

    // 去重：按 proto+endpoint+time，得到真正不同的上传端点。
    // 需注册节点（keyId != null）跳过——没有凭证本就不可用。
    final unique = <String, Node>{};
    for (final n in publicNodes) {
      if (n.keyId != null) continue;
      final key = '${n.proto}|${n.endpoint}|${n.time ?? ''}';
      unique.putIfAbsent(key, () => n);
    }

    final rows = unique.entries.map((e) {
      final n = e.value;
      return AuditRow(
        key: e.key,
        id: n.id,
        name: n.name,
        proto: n.proto,
        endpoint: n.endpoint,
        region: n.region,
        time: n.time,
      );
    }).toList();

    print('审计端点总数: ${rows.length}');

    // 并发审计，限制并发数避免互相拖慢。
    const concurrency = 3;
    var index = 0;
    Future<void> worker() async {
      while (true) {
        final i = index++;
        if (i >= rows.length) return;
        final row = rows[i];
        try {
          final useFile = isImageHost(row.proto) ? imgFile : file;
          await _auditOne(row, useFile, isImageHost(row.proto));
        } catch (e) {
          row.error = e.toString();
        }
        final tag = row.pass ? 'PASS' : 'FAIL';
        print('[$tag] ${row.region} ${row.proto} ${row.endpoint} '
            'probe=${row.probeMs}ms up=${row.uploadOk} dl=${row.downloadOk} '
            'bytes=${row.downloadBytes} match=${row.contentMatch} '
            'err=${row.error}');
      }
    }

    await Future.wait([
      for (int i = 0; i < concurrency && i < rows.length; i++) worker(),
    ]);

    final out = File('/workspace/audit_result.json');
    await out.writeAsString(jsonEncode({
      'generated': DateTime.now().toIso8601String(),
      'marker': _marker,
      'total': rows.length,
      'passed': rows.where((r) => r.pass).length,
      'rows': rows.map((r) => r.toJson()).toList(),
    }));

    final passed = rows.where((r) => r.pass).toList();
    print('=== 审计完成：${passed.length}/${rows.length} 通过 ===');
    for (final r in passed) {
      print('PASS ${r.region} ${r.proto} ${r.endpoint} ${r.url}');
    }
    await tmp.delete(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 40)));
}

Future<void> _auditOne(AuditRow row, File file, bool isImage) async {
  final node = Node(row.id, row.name, row.proto, row.endpoint,
      _probeUrlFor(row.endpoint), row.time ?? '', row.time, row.region);
  final fileName = isImage ? 'audit.png' : 'audit.txt';
  final size = await file.length();

  // 探测放到最后做：probe 用共享客户端 GET 首页后未 drain 响应体，
  // 若与上传同主机（如 picui.cn）会污染连接复用、导致上传误判失败。
  // 上传+下载才是收录的决定性标准，故先做上传下载。

  // 上传 + 下载校验，最多重试 2 次（真实使用中失败会换线重试）。
  // 任一整套成功即判定该端点可用，消除网络偶发抖动带来的误杀。
  for (int attempt = 0; attempt < 2; attempt++) {
    UploadResult? result;
    try {
      result = await upload(
        node: node,
        filePath: file.path,
        fileName: fileName,
        fileSize: size,
        control: UploadControl(),
      ).timeout(const Duration(seconds: 30));
    } catch (e) {
      row.error = 'upload-exception: $e';
    }
    if (result == null || result.url == null) {
      row.error = result?.error ?? row.error;
      continue;
    }
    row.uploadOk = true;
    row.url = result.url;
    try {
      final resp = await http
          .get(Uri.parse(result.url!), headers: {
            'User-Agent': _ua,
            'Referer': _probeUrlFor(row.endpoint),
          })
          .timeout(const Duration(seconds: 20));
      row.downloadBytes = resp.body.length;
      if (resp.statusCode >= 200 && resp.statusCode < 400 && resp.body.isNotEmpty) {
        row.downloadOk = true;
        row.contentMatch = resp.body.contains(_marker);
        row.error = '';
        return; // 成功
      }
      row.error = 'download-HTTP-${resp.statusCode}';
    } catch (e) {
      row.error = 'download-exception: $e';
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }

  // 探测仅作参考（不影响收录判定），放最后避免污染上传连接。
  try {
    final pr = await probe(node).timeout(const Duration(seconds: 8));
    row.probeOk = pr.ok;
    row.probeMs = pr.latency;
  } catch (_) {
    row.probeOk = false;
    row.probeMs = -1;
  }
}

/// 用上传端点的主机作为探测地址（很多节点 probe 字段就是首页）。
String _probeUrlFor(String endpoint) {
  try {
    final u = Uri.parse(endpoint);
    return '${u.scheme}://${u.host}/';
  } catch (_) {
    return endpoint;
  }
}
