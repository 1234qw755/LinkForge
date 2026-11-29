import 'package:flutter/foundation.dart';

import '../data/nodes.dart';
import 'net.dart';

/// 全局上传状态：驱动首页顶部悬浮条与上传窗口，两者共享同一份数据。
class AppState extends ChangeNotifier {
  bool english = false;
  String theme = 'system';
  String nodeFilter = 'all';
  String linkFormat = 'native';

  // 上传运行态
  bool uploading = false;
  bool done = false;
  bool paused = false;
  bool cancelled = false;
  bool bannerDismissed = false;
  bool bannerVisible = false;
  String name = '';
  String stage = '';
  int pct = 0;
  int total = 0;
  int success = 0;
  bool failedAll = false;
  String? node;
  final List<String> urls = [];
  final List<String> failed = [];
  /// 各节点的失败原因，用于在界面上说明「为什么失败」，避免只显示 0% 或无提示。
  final List<String> reasons = [];

  UploadControl? control;

  void loadPrefs({
    required bool english,
    required String theme,
    required String nodeFilter,
    required String linkFormat,
  }) {
    this.english = english;
    this.theme = theme;
    this.nodeFilter = nodeFilter;
    this.linkFormat = linkFormat;
    notifyListeners();
  }

  void setLanguage(bool v) {
    english = v;
    notifyListeners();
  }

  void setTheme(String v) {
    theme = v;
    notifyListeners();
  }

  void setNodeFilter(String v) {
    nodeFilter = v;
    notifyListeners();
  }

  void setLinkFormat(String v) {
    linkFormat = v;
    notifyListeners();
  }

  /// 开始一次新上传：初始化状态
  void begin(List<String> names, int count) {
    uploading = true;
    done = false;
    paused = false;
    cancelled = false;
    bannerDismissed = false;
    bannerVisible = false;
    pct = 0;
    total = count;
    success = 0;
    failedAll = false;
    name = names.isNotEmpty ? names.first : '文件';
    stage = name;
    urls.clear();
    failed.clear();
    reasons.clear();
    control = UploadControl();
    notifyListeners();
  }

  void progress({String? stageName, required int percent}) {
    if (stageName != null) stage = stageName;
    pct = percent;
    notifyListeners();
  }

  void togglePause() {
    if (!uploading || done) return;
    paused = !paused;
    if (paused) control?.pause();
    else control?.resume();
    stage = paused ? '已暂停' : name;
    notifyListeners();
  }

  void cancel() {
    if (!uploading || done) return;
    control?.cancel();
    cancelled = true;
    paused = false;
    uploading = false;
    done = true;
    bannerDismissed = true;
    bannerVisible = false;
    notifyListeners();
  }

  void finish({
    required int ok,
    required int count,
    required List<String> okUrls,
    required List<String> failNames,
    required List<String> failReasons,
    required String? usedNode,
  }) {
    uploading = false;
    done = true;
    success = ok;
    failedAll = ok == 0;
    pct = 100;
    urls
      ..clear()
      ..addAll(okUrls);
    failed
      ..clear()
      ..addAll(failNames);
    reasons
      ..clear()
      ..addAll(failReasons);
    node = usedNode;
    notifyListeners();
  }

  /// 顶部悬浮条叉叉：
  /// - 上传中： cancel() 终止上传（走上面的 cancel）
  /// - 上传完成：判定本次任务结束，仅关闭悬浮条，保留结果供窗口查看
  void closeBanner() {
    if (uploading && !done) {
      cancel();
      return;
    }
    bannerDismissed = true;
    bannerVisible = false;
    notifyListeners();
  }

  void dismissBanner() {
    bannerDismissed = true;
    bannerVisible = false;
    notifyListeners();
  }

  void showBanner() {
    bannerVisible = true;
    bannerDismissed = false;
    notifyListeners();
  }

  /// 关闭上传窗口时调用：把「完成 n/n」和进度全部清零并隐藏，
  /// 直到下一次真正开始上传才重建。上传中关窗是「后台继续」，不清零。
  void resetIfFinished() {
    if (uploading) return; // 上传中关窗 → 后台继续，保留进度
    uploading = false;
    done = false;
    paused = false;
    cancelled = false;
    bannerDismissed = false;
    bannerVisible = false;
    pct = 0;
    total = 0;
    success = 0;
    failedAll = false;
    name = '';
    stage = '';
    node = null;
    urls.clear();
    failed.clear();
    reasons.clear();
    control = null;
    notifyListeners();
  }
}

/// 选定要上传的文件
class PickedFile {
  final String path;
  final String name;
  final int size;

  /// 可选：path 不可用（Android 上大文件常返回 content:// URI，path 为 null）
  /// 时，用 file_picker 提供的流式读取器。返回一个可重复打开的新流，
  /// 以支持切换节点时重传。
  final Stream<List<int>> Function()? openStream;

  PickedFile(this.path, this.name, this.size, [this.openStream]);
}

/// 节点探测结果缓存（值：延迟毫秒，-1 表示不可达）
final ValueNotifier<Map<String, int>> probeResults = ValueNotifier<Map<String, int>>({});

/// 节点顺序三档排序（用户指定）：
///   第一档：国内线可达（region == 'cn' 且测速可达）→ 排最上面
///   第二档：海外线可达（region == 'global' 且测速可达）→ 排中间
///   第三档：不可达（测速 -1）→ 一律沉到最下面
/// 未探测节点（测速进行中，无记录）按区域临时归入国内/海外档之后、
/// 已探测不可达之前；测速完成后所有节点都有结果，三档自然稳定。
/// 每个可达档内再按延迟从低到高排列。
List<Node> sortedNodes(List<Node> all) {
  final results = probeResults.value;
  final list = List<Node>.from(all);

  // 数字越小越靠前。
  // 1 = 国内线可达；2 = 海外线可达；
  // 3 = 国内未探测；4 = 海外未探测；5 = 不可达（含未探测的兜底）。
  int rank(Node n) {
    final v = results[n.id];
    if (v != null && v < 0) return 5; // 明确不可达 → 最底
    if (v == null) return n.region == 'cn' ? 3 : 4; // 测速中：国内先于海外
    return n.region == 'cn' ? 1 : 2; // 可达：国内线 → 海外线
  }

  int latencyOf(Node n) {
    final v = results[n.id];
    if (v == null || v < 0) return 1 << 30;
    return v;
  }

  list.sort((a, b) {
    final ra = rank(a);
    final rb = rank(b);
    if (ra != rb) return ra.compareTo(rb);
    // 只有两档可达（1/2）内部按延迟升序；其余档保持原有相对顺序。
    if (ra > 2) return 0;
    return latencyOf(a).compareTo(latencyOf(b));
  });
  return list;
}
