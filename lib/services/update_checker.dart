import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/prefs.dart';

const String kApiUrl =
    'https://api.github.com/repos/1234qw755/LinkForge/releases/latest';
const String kDownloadUrl =
    'https://github.com/1234qw755/LinkForge/releases/latest';

/// 常规检查冷却：30 分钟内不再自动检查。
const int kCooldownMs = 30 * 60 * 1000;

/// 最小间隔：15 分钟内不允许再次检查（含手动触发）。
const int kMinIntervalMs = 15 * 60 * 1000;

class UpdateInfo {
  final String version;
  final String notes;
  /// Release 里 APK 资产的直链（browser_download_url），有则可直接下载安装。
  final String? apkUrl;
  UpdateInfo(this.version, this.notes, [this.apkUrl]);
}

/// 结果：null 表示已是最新；false 表示冷却中（不请求网络）；UpdateInfo 表示有新版本
Future<Object?> checkUpdate({bool force = false}) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final last = Prefs.lastUpdateCheck;

  // 15 分钟内不允许再次检查（含 force）。
  if (last > 0 && now - last < kMinIntervalMs) {
    return false;
  }
  // 非强制检查时遵守 30 分钟冷却。
  if (!force && last > 0 && now - last < kCooldownMs) {
    return false;
  }
  await Prefs.setLastUpdateCheck(now);

  try {
    final resp = await http.get(
      Uri.parse(kApiUrl),
      headers: {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'LinkForge-App',
      },
    ).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return null;
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final tag = (data['tag_name'] ?? '').toString();
    final latest = _normalize(tag);
    final current = _normalize('v5.0');
    if (_compare(latest, current) <= 0) return null; // 已是最新
    final notes = (data['body'] ?? '暂无更新说明').toString();
    return UpdateInfo(tag.isNotEmpty ? tag : latest, notes, _findApkUrl(data));
  } catch (_) {
    return null; // 网络异常按「已是最新」处理，不打扰用户
  }
}

/// 从 release 资产里找 APK 直链，优先 .apk 结尾的资产。
String? _findApkUrl(Map<String, dynamic> data) {
  final assets = data['assets'];
  if (assets is! List) return null;
  String? fallback;
  for (final a in assets) {
    if (a is! Map) continue;
    final name = (a['name'] ?? '').toString();
    final url = (a['browser_download_url'] ?? '').toString();
    if (url.isEmpty) continue;
    if (name.toLowerCase().endsWith('.apk')) return url;
    fallback ??= url;
  }
  return fallback;
}

String _normalize(String v) {
  final s = v.replaceFirst(RegExp(r'^v'), '').trim();
  return s.isEmpty ? '0.0.0' : s;
}

int _compare(String a, String b) {
  final pa = a.split(RegExp(r'[.\-+]')).map(_num).toList();
  final pb = b.split(RegExp(r'[.\-+]')).map(_num).toList();
  final len = pa.length > pb.length ? pa.length : pb.length;
  for (int i = 0; i < len; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x > y ? 1 : -1;
  }
  return 0;
}

int _num(String s) => int.tryParse(s) ?? 0;
