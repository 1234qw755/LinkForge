import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:provider/provider.dart';

import '../data/i18n.dart';
import '../data/nodes.dart';
import '../services/app_state.dart';
import '../services/net.dart';
import '../services/upload_runner.dart';
import '../theme/app_theme.dart';
import '../widgets/icons.dart';

/// 上传大窗口：嵌入式对话框（非系统弹窗），单实例。
void showUploadSheet(BuildContext context) {
  // 单实例：已打开则忽略
  if (Navigator.of(context, rootNavigator: true).canPop() &&
      _sheetOpen) return;
  _sheetOpen = true;
  // 拿到 AppState 引用：窗口关闭时若上传已结束，清零「完成 n/n」与进度条，
  // 下次打开窗口是干净的；上传中关窗（后台继续）则保留进度。
  final state = Provider.of<AppState>(context, listen: false);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => const UploadSheet(),
  ).whenComplete(() {
    _sheetOpen = false;
    state.resetIfFinished();
  });
}

bool _sheetOpen = false;

class UploadSheet extends StatefulWidget {
  const UploadSheet({super.key});

  @override
  State<UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState extends State<UploadSheet> {
  List<PickedFile> picked = [];
  String selectedNodeId = ''; // 空字符串=自动优选；否则为用户选中的节点 id
  List<Node> nodeOrder = [];
  int probedCount = 0;
  bool probing = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    nodeOrder = buildNodeOrder(state);
    if (state.uploading || (state.done && !state.urls.isEmpty)) {
      // 上传中/已完成：恢复已选文件占位，进度由 state 驱动
      selectedNodeId = '';
    }
    _probe();
  }

  /// 测速：并发探测节点延迟。
  ///
  /// 之前的问题：一次性对全部节点 Future.wait，每个节点各建一个 http.Client，
  /// 移动端同时发起上百个 DNS+TLS 握手互相排队，导致整体要等一分钟。
  /// 现在改为：复用单个客户端 + 限制并发 12 + 每完成一个就增量刷新界面。
  Future<void> _probe() async {
    setState(() {
      probing = true;
      probedCount = 0;
    });
    final map = <String, int>{...probeResults.value};

    await probeAll(
      nodeOrder,
      onProgress: (r) {
        map[r.node.id] = r.ok ? r.latency : -1;
        if (!mounted) return;
        setState(() {
          probedCount++;
          // 增量更新探测缓存，界面上的延迟/排序实时刷新。
          probeResults.value = Map<String, int>.from(map);
          nodeOrder = buildNodeOrder(context.read<AppState>());
        });
      },
    );

    if (!mounted) return;
    setState(() {
      probing = false;
      nodeOrder = buildNodeOrder(context.read<AppState>());
    });
  }

  Future<void> _pick() async {
    final files = await pickFiles();
    if (files.isNotEmpty && mounted) setState(() => picked = files);
  }

  void _startUpload() {
    final state = context.read<AppState>();
    if (picked.isEmpty) return;
    // 测速未完成：用 M3E 提示拦截，不开始上传。
    // 避免「测速没跑完就传」，否则节点顺序未定、可能选到慢/失效节点。
    if (probing) {
      M3ESnackbar.show(context, message: I18n.waitProbe);
      return;
    }
    state.begin(picked.map((f) => f.name).toList(), picked.length);
    state.showBanner();
    // 锁定用户手动选中的节点：选了 A 就只传 A，成功/失败都显示 A，
    // 不再偷偷换到别的线路。自动优选（''）才遍历 nodeOrder 换线。
    Node? locked;
    if (selectedNodeId.isNotEmpty) {
      for (final n in nodeOrder) {
        if (n.id == selectedNodeId) {
          locked = n;
          break;
        }
      }
    }
    runUpload(state: state, files: picked, nodeOrder: nodeOrder, lockedNode: locked);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final dark = state.theme == 'dark' ||
        (state.theme == 'system' &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 620),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkBgTop : Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 标题 + 关闭
              Row(
                children: [
                  Text(
                    I18n.generateLink,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: dark ? Colors.white : AppColors.onSurface,
                    ),
                  ),
                  const Spacer(),
                  M3EIconButton(
                    icon: VIcon('close',
                        color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                        size: 18),
                    variant: M3EIconButtonVariant.standard,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 选区（虚线框）
              GestureDetector(
                onTap: picked.isEmpty ? _pick : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
                  decoration: BoxDecoration(
                    color: (dark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.outline.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      VIcon('folder',
                          color: dark ? AppColors.darkPrimary : AppColors.primary,
                          size: 48,
                          stroke: 2),
                      const SizedBox(height: 12),
                      Text(
                        picked.isEmpty
                            ? I18n.tapFiles
                            : picked.first.name + (picked.length > 1 ? I18n.t(' 等 ${picked.length} 个文件', ' + ${picked.length} files') : ''),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: dark ? Colors.white : AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        I18n.anyFormat,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: AppColors.outline),
                      ),
                    ],
                  ),
                ),
              ),
              if (picked.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => picked = []),
                    child: Text(I18n.cancel),
                  ),
                ),
              const SizedBox(height: 18),
              // 节点下拉
              Text(
                I18n.uploadNode,
                style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: dark ? AppColors.cardDark : const Color(0xFFF6F3FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DropdownButton<String>(
                  value: selectedNodeId,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  icon: VIcon('arrowDown',
                      color: dark ? Colors.white70 : AppColors.outline,
                      size: 18),
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(
                        state.uploading || state.paused
                            ? I18n.autoSelect
                            : I18n.autoSelectTesting,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    for (final node in nodeOrder)
                      DropdownMenuItem(
                        value: node.id,
                        child: Text(
                          '${_lineTag(node)} ${node.name} · ${_latency(node)}',
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: state.uploading
                      ? null
                      : (v) => setState(() => selectedNodeId = v ?? ''),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${nodeOrder.length}${I18n.nodesCountSuffix}',
                      style: const TextStyle(fontSize: 10, color: AppColors.outline),
                    ),
                  ),
                  // 测速进度：左=已测完个数，右=节点总数
                  Text(
                    probing
                        ? I18n.t('测速 $probedCount/${nodeOrder.length}',
                            'Testing $probedCount/${nodeOrder.length}')
                        : I18n.t('测速完成 ${nodeOrder.length}/${nodeOrder.length}',
                            'Tested ${nodeOrder.length}/${nodeOrder.length}'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: probing
                          ? (dark ? AppColors.darkPrimary : AppColors.primary)
                          : AppColors.outline,
                    ),
                  ),
                ],
              ),

              // 上传中/完成时的进度 + 结果
              if (state.uploading || state.done) ...[
                const SizedBox(height: 16),
                _ProgressSection(
                  state: state,
                  dark: dark,
                  onRetryAuto: () {
                    setState(() => selectedNodeId = '');
                    _startUpload();
                  },
                ),
              ],

              const SizedBox(height: 18),
              // 底部按钮：取消(白底红字) / 暂停 / 后台继续
              Row(
                children: [
                  if (state.uploading)
                    M3EButton(
                      onPressed: () => state.cancel(),
                      label: Text(I18n.cancel),
                      style: M3EButtonStyle.filled,
                      decoration: M3EButtonDecoration.styleFrom(
                        backgroundColor: dark ? const Color(0xFF3A2E34) : Colors.white,
                        foregroundColor: dark ? const Color(0xFFFFB4AB) : AppColors.error,
                      ),
                    ),
                  if (state.uploading) const SizedBox(width: 8),
                  if (state.uploading)
                    M3EButton(
                      onPressed: () => state.togglePause(),
                      label: Text(state.paused ? I18n.resume : I18n.pause),
                      style: M3EButtonStyle.tonal,
                    ),
                  const Spacer(),
                  if (state.uploading)
                    M3EButton(
                      onPressed: () => Navigator.of(context).pop(),
                      label: Text(I18n.backgroundContinue),
                      style: M3EButtonStyle.outlined,
                    )
                  else
                    M3EButton.filled(
                      onPressed: picked.isEmpty ? null : _startUpload,
                      label: Text(I18n.startUpload),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _latency(Node n) {
    final v = probeResults.value[n.id];
    if (v == null) return '…';
    if (v < 0) return I18n.unreachable;
    return '$v ms';
  }

  /// 线别标注：不可达优先；否则国内线 / 海外线。
  String _lineTag(Node n) {
    final v = probeResults.value[n.id];
    if (v != null && v < 0) return '[${I18n.unreachable}]';
    return n.region == 'cn' ? '[${I18n.domesticLine}]' : '[${I18n.overseasLine}]';
  }
}

/// 上传中/完成：波浪百分比进度条 + 结果链接
class _ProgressSection extends StatelessWidget {
  final AppState state;
  final bool dark;
  /// 用户手动指定的节点失败时，点了这个回调就切回自动优选重试。
  final VoidCallback? onRetryAuto;
  const _ProgressSection({
    required this.state,
    required this.dark,
    this.onRetryAuto,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                state.uploading
                    ? (state.paused ? I18n.paused : state.stage)
                    : (state.success > 0
                        ? '${I18n.done} ${state.success}/${state.total}'
                        : I18n.uploadFailed),
                style: TextStyle(
                  fontSize: 12,
                  color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              '${state.pct}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // 波浪形百分比进度条
        M3EProgressIndicator.linearWavy(
          value: (state.pct / 100).clamp(0.0, 1.0),
        ),
        if (!state.uploading && state.urls.isNotEmpty) ...[
          const SizedBox(height: 12),
          // 直链生成成功：浅紫色分栏，每条直链右侧带「复制」按钮
          _LinkResultCard(
            urls: state.urls,
            dark: dark,
            onCopy: (url) {
              Clipboard.setData(ClipboardData(text: url));
              M3ESnackbar.show(context, message: I18n.copied);
            },
          ),
        ],
        if (!state.uploading && state.urls.isEmpty && state.reasons.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            I18n.uploadFailed,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: dark ? const Color(0xFFFFB4AB) : AppColors.error,
            ),
          ),
          const SizedBox(height: 6),
          // 展示具体失败原因，避免用户只看到「0%」或没有提示。
          ...state.reasons.take(6).map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  r,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                  ),
                ),
              )),
          if (state.reasons.length > 6)
            Text(
              I18n.t('等 ${state.reasons.length} 个节点均失败',
                  '${state.reasons.length} nodes failed'),
              style: const TextStyle(fontSize: 10, color: AppColors.outline),
            ),
          // 用户手动指定的节点失败时，给一个明确出路：
          // 「改用自动优选重试」——自动模式会依次尝试其它可用节点。
          if (onRetryAuto != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRetryAuto,
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: Text(
                      I18n.retryAuto,
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

/// 直链生成结果分栏：浅紫背景 + 标题 + 每条直链右侧「复制」按钮。
class _LinkResultCard extends StatelessWidget {
  final List<String> urls;
  final bool dark;
  final void Function(String url) onCopy;
  const _LinkResultCard({
    required this.urls,
    required this.dark,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0xFF3A2E52) : const Color(0xFFF2EBFD);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            I18n.linkGenerated,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: dark ? AppColors.darkPrimary : AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          ...urls.map(
            (u) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      u,
                      style: TextStyle(
                        fontSize: 11,
                        color: dark ? Colors.white : AppColors.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  M3EButton(
                    onPressed: () => onCopy(u),
                    label: Text(I18n.copy),
                    style: M3EButtonStyle.tonal,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
