import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:linkforge/data/nodes.dart';
import 'package:linkforge/services/net.dart';

/// 诊断脚本：dump 每个端点上传后的原始响应体，用于修正直链解析逻辑。
const String _ua =
    'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

void main() {
  test('dump 上传响应体', () async {
    final tmp = await Directory.systemTemp.createTemp('lf_diag');
    final file = File('${tmp.path}/audit.txt');
    await file.writeAsString('LinkForge-AUDIT-20261127-X7K2P9');

    final unique = <String, Node>{};
    for (final n in publicNodes) {
      if (n.keyId != null) continue;
      final key = '${n.proto}|${n.endpoint}|${n.time ?? ''}';
      unique.putIfAbsent(key, () => n);
    }

    // 只诊断 probe 可达但上传/解析失败的端点。
    final targets = unique.values.where((n) {
      final h = Uri.parse(n.endpoint).host;
      // 排除已知网络不可达的域名
      const dead = {
        'catbox.moe', 'litterbox.catbox.moe', 'tmpfiles.org', 'uguu.se',
        'pixeldrain.com', 'oshi.at', 'img.waifu.pics', '0x0.st',
        'pomf2.lain.la', 'pomf3.lain.la', 'pomf4.lain.la', 'fileditch.com',
        'envs.sh', 'transfer.sh',
      };
      return !dead.contains(h);
    }).toList();

    final out = <Map<String, dynamic>>[];
    for (final n in targets) {
      final size = await file.length();
      String? response;
      try {
        final r = await upload(
          node: n,
          filePath: file.path,
          fileName: 'audit.txt',
          fileSize: size,
          control: UploadControl(),
          onResponse: (body) => response = body,
        ).timeout(const Duration(seconds: 30));
        out.add({
          'id': n.id,
          'proto': n.proto,
          'endpoint': n.endpoint,
          'url': r.url,
          'error': r.error,
          'response': response == null
              ? null
              : (response!.length > 3000
                  ? response!.substring(0, 3000)
                  : response),
        });
      } catch (e) {
        out.add({
          'id': n.id,
          'proto': n.proto,
          'endpoint': n.endpoint,
          'error': e.toString(),
          'response': response == null
              ? null
              : (response!.length > 3000
                  ? response!.substring(0, 3000)
                  : response),
        });
      }
    }

    await File('/workspace/diagnose_result.json')
        .writeAsString(jsonEncode(out));
    for (final r in out) {
      print('=== ${r['id']} | ${r['proto']} | ${r['endpoint']} ===');
      print('  url: ${r['url']}  err: ${r['error']}');
      print('  response: ${r['response']}');
    }
    await tmp.delete(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
