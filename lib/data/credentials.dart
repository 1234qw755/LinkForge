import 'package:flutter/foundation.dart';

/// 需注册节点的本地凭证（API Key / Token）。
///
/// 单独放在 data 层，避免 nodes.dart 与 app_state.dart 互相 import 形成循环依赖。
/// 上传时 nodes.dart 的 extraHeaders / extraFields 会读取这里的值，
/// 让用户配置的 key 真正生效，而不是只显示一串说明文字。
final ValueNotifier<Map<String, String>> nodeCredentials =
    ValueNotifier<Map<String, String>>({});

/// 读取某个提供方（smms / freeimage / imgur / imgbb）的凭证。
String credential(String key) => nodeCredentials.value[key] ?? '';

/// 写入 / 清除某个提供方的凭证。空串表示清除。
void setCredential(String key, String value) {
  final m = Map<String, String>.from(nodeCredentials.value);
  final v = value.trim();
  if (v.isEmpty) {
    m.remove(key);
  } else {
    m[key] = v;
  }
  nodeCredentials.value = m;
}

/// 批量载入（App 启动时从本地偏好恢复）。
void loadCredentials(Map<String, String> map) {
  nodeCredentials.value = Map<String, String>.from(map);
}
