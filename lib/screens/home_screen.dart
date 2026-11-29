import 'package:flutter/material.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:provider/provider.dart';

import '../data/i18n.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/icons.dart';
import 'nodes_config_screen.dart';
import 'settings_screen.dart';
import 'upload_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openUpload(BuildContext context) {
    showUploadSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final dark = state.theme == 'dark' ||
        (state.theme == 'system' &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return AppBackground(
      dark: dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // 顶部悬浮进度条（后台继续后常驻）
              const TopBanner(),
              // 顶栏：品牌 + 右上角齿轮进设置
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 20, 8),
                child: Row(
                  children: [
                    VIcon('flash', color: dark ? AppColors.darkPrimary : AppColors.primary, size: 24),
                    const SizedBox(width: 9),
                    Text(
                      'LinkForge',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: dark ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                    const Spacer(),
                    M3EIconButton(
                      icon: VIcon('gear',
                          color: dark ? AppColors.darkPrimary : AppColors.primary,
                          size: 22),
                      variant: M3EIconButtonVariant.standard,
                      tooltip: I18n.settings,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 14),
                      // 胶囊标签
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: (dark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                              .withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VIcon('star',
                                color: dark ? AppColors.darkPrimary : AppColors.primary,
                                size: 14,
                                stroke: 1.8),
                            const SizedBox(width: 7),
                            Text(
                              I18n.allNetworks,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: dark ? AppColors.darkPrimary : AppColors.primary,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        I18n.heroTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: dark ? Colors.white : AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        I18n.heroSub,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Hero 卡片：纯文字主行动点 + 下方箭头装饰线（不加额外图标）
                      M3ECard(
                        onPressed: () => _openUpload(context),
                        color: dark ? const Color(0xFF3A2E52) : const Color(0xFFF2EBFD),
                        borderRadius: BorderRadius.circular(28),
                        padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
                        child: Column(
                          children: [
                            Text(
                              I18n.heroBtn,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: dark ? Colors.white : AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // 装饰线：短横线 + 右端向右小箭头，颜色比文字深一档
                            VIcon(
                              'arrowRightLine',
                              color: dark
                                  ? AppColors.darkPrimary
                                  : AppColors.primary,
                              size: 34,
                              stroke: 2.6,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              I18n.heroHint,
                              style: TextStyle(
                                fontSize: 12,
                                color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // 核心能力标题
                      Row(
                        children: [
                          Text(
                            I18n.coreFeatures,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: dark ? Colors.white : AppColors.onSurface,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            I18n.whyLinkForge,
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.2,
                              color: AppColors.outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _featureCard('cloud', I18n.t('大容量分发', 'Large-Scale Distribution'),
                          I18n.t('内置 100+ 个国内外免费分发节点，单文件与批量分发游刃有余，突破单一平台的容量与限速瓶颈。',
                              '100+ free nodes at home and abroad handle single files and batch distribution with ease.'),
                          AppColors.secondaryContainer, AppColors.primary, dark),
                      const SizedBox(height: 10),
                      _featureCard('trend', I18n.t('高速多并发', 'High-Speed Concurrency'),
                          I18n.t('后台静默并发探测节点延迟，自动锁定当前网络下的最优链路，上传下载双倍加速。',
                              'Silently probes node latency in parallel and locks onto the best route for your network.'),
                          const Color(0xFFFFD8E4), const Color(0xFF7D5260), dark),
                      const SizedBox(height: 10),
                      _featureCard('shield', I18n.t('链路防失效', 'Fail-Safe Routes'),
                          I18n.t('智能兜底回退机制，节点异常自动切换备用源；合规授权凭证本地透明存储，随时可撤销。',
                              'Smart fallback switches to backup sources when a node fails.'),
                          AppColors.primaryContainer, AppColors.primary, dark),
                      const SizedBox(height: 28),
                      // 底部：配置需注册节点入口
                      M3ECard(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const NodesConfigScreen()),
                        ),
                        color: dark ? AppColors.cardDark : const Color(0xFFF1EAF6),
                        borderRadius: BorderRadius.circular(20),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: dark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: VIcon('gear',
                                    color: dark ? AppColors.darkPrimary : AppColors.primary,
                                    size: 22),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    I18n.configNodes,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: dark ? Colors.white : AppColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    I18n.t('注册并填入 API Key，解锁更多节点',
                                        'Add API keys to unlock more nodes'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            VIcon('arrowRight',
                                color: dark ? AppColors.darkPrimary : AppColors.primary,
                                size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        I18n.t('LinkForge · 直链由第三方节点提供', 'LinkForge · Links provided by third-party nodes'),
                        style: const TextStyle(fontSize: 11, color: AppColors.outline),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureCard(String icon, String title, String desc, Color bg, Color fg, bool dark) {
    return M3ECard(
      color: dark ? AppColors.cardDark : const Color(0xFFF1EAF6),
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: dark ? AppColors.darkPrimaryContainer : bg,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: VIcon(icon,
                  color: dark ? AppColors.darkPrimary : fg, size: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: dark ? Colors.white : AppColors.onSurface)),
                const SizedBox(height: 4),
                Text(desc,
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: dark ? Colors.white70 : AppColors.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 顶部悬浮进度条：后台继续后常驻，波浪进度动画，点按重开上传窗口，叉叉取消
class TopBanner extends StatelessWidget {
  const TopBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.bannerVisible || state.bannerDismissed) return const SizedBox.shrink();
    final dark = state.theme == 'dark' ||
        (state.theme == 'system' &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 紧凑信息行：替换 ListTile，去掉其固有高度，缩小字距与间距
          SizedBox(
            height: 34,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (state.uploading || state.done) showUploadSheet(context);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: Text(
                        state.uploading
                            ? (state.paused ? I18n.paused : I18n.uploading) + ' ${state.name}'
                            : (state.success > 0
                                ? '${I18n.done} ${state.success}/${state.total}${I18n.tapToView}'
                                : I18n.uploadFailed),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0,
                          color: dark ? const Color(0xFFEADDFF) : AppColors.onPrimaryContainer,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                // 百分比紧贴文字，右侧留出叉叉
                Text(
                  '${state.pct}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: dark ? const Color(0xFFEADDFF) : AppColors.onPrimaryContainer,
                  ),
                ),
                SizedBox(
                  width: 34,
                  height: 34,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: VIcon('close',
                        color: dark ? const Color(0xFFEADDFF) : AppColors.onPrimaryContainer,
                        size: 15),
                    // 完成态点叉叉判定结束并关闭，上传中点叉叉取消
                    onPressed: () => state.closeBanner(),
                  ),
                ),
              ],
            ),
          ),
          // 波浪进度条：紧贴信息行、变细、下边距收窄
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: M3EProgressIndicator.linearWavy(
              value: (state.pct / 100).clamp(0.0, 1.0),
              linearSize: M3EProgressIndicatorSize.s,
              strokeWidth: 3,
              trackStrokeWidth: 3,
            ),
          ),
        ],
      ),
    );
  }
}
