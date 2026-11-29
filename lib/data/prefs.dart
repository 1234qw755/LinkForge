import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 本地偏好存储：主题、语言、链路选项、更新冷却时间。
class Prefs {
  static SharedPreferences? _sp;

  static Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
  }

  static SharedPreferences get sp => _sp!;

  static String get theme => sp.getString('theme') ?? 'system';
  static setTheme(String v) => sp.setString('theme', v);

  static String get language => sp.getString('lang') ?? 'zh';
  static setLanguage(String v) => sp.setString('lang', v);

  static String get nodeFilter => sp.getString('node_filter') ?? 'all';
  static setNodeFilter(String v) => sp.setString('node_filter', v);

  static String get linkFormat => sp.getString('link_format') ?? 'native';
  static setLinkFormat(String v) => sp.setString('link_format', v);

  /// 上次检查更新的时间戳（毫秒），0 表示从未检查
  static int get lastUpdateCheck => sp.getInt('last_update_check') ?? 0;
  static setLastUpdateCheck(int ms) => sp.setInt('last_update_check', ms);

  /// 节点测速缓存（JSON 字符串），清除缓存时删除
  static String? get probeCache => sp.getString('probe_cache');
  static setProbeCache(String v) => sp.setString('probe_cache', v);
  static clearProbeCache() => sp.remove('probe_cache');

  /// 需注册节点的本地凭证（imgur / imgbb / smms / freeimage）。
  static Map<String, String> get credentials {
    final raw = sp.getString('node_credentials');
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  static setCredentials(Map<String, String> m) =>
      sp.setString('node_credentials', jsonEncode(m));
}
