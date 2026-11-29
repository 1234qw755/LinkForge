import 'package:flutter/material.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/i18n.dart';
import '../data/prefs.dart';
import '../services/app_state.dart';
import '../services/update_checker.dart';
import '../theme/app_theme.dart';
import '../widgets/icons.dart';
import '../widgets/section_card.dart';

const String kRepoUrl = 'https://github.com/1234qw755/LinkForge';
const String kVersion = '5.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: VIcon('back',
                color: dark ? Colors.white : AppColors.onSurface,
                size: 24,
                stroke: 2.2),
            tooltip: I18n.back,
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            I18n.settings,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: dark ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            // 1. 外观
            SectionCard(
              title: I18n.appearance,
              dark: dark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SettingLabel(I18n.themeMode, dark: dark),
                  const SizedBox(height: 10),
                  _Segmented<String>(
                    values: const ['light', 'dark', 'system'],
                    labels: [I18n.light, I18n.dark, I18n.followSystem],
                    selected: state.theme,
                    dark: dark,
                    onChanged: (v) {
                      state.setTheme(v);
                      Prefs.setTheme(v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. 语言
            SectionCard(
              title: I18n.language,
              subtitle: 'LANGUAGE',
              dark: dark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SettingLabel(I18n.appLanguage, dark: dark),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: M3EButton(
                          onPressed: () {
                            state.setLanguage(false);
                            I18n.english = false;
                            Prefs.setLanguage('zh');
                          },
                          label: Text(I18n.chinese),
                          style: state.english
                              ? M3EButtonStyle.outlined
                              : M3EButtonStyle.filled,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: M3EButton(
                          onPressed: () {
                            state.setLanguage(true);
                            I18n.english = true;
                            Prefs.setLanguage('en');
                          },
                          label: Text(I18n.englishLabel),
                          style: state.english
                              ? M3EButtonStyle.filled
                              : M3EButtonStyle.outlined,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3. 链路选项
            SectionCard(
              title: I18n.linkOptions,
              dark: dark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SettingLabel(I18n.nodeFilter, dark: dark),
                  const SizedBox(height: 10),
                  _Segmented<String>(
                    values: const ['all', 'cn'],
                    labels: [I18n.allNodes, I18n.domesticOnly],
                    selected: state.nodeFilter,
                    dark: dark,
                    onChanged: (v) {
                      state.setNodeFilter(v);
                      Prefs.setNodeFilter(v);
                    },
                  ),
                  const SizedBox(height: 18),
                  SettingLabel(I18n.linkFormat, dark: dark),
                  const SizedBox(height: 10),
                  _Segmented<String>(
                    values: const ['native', 'short'],
                    labels: [I18n.nativeLink, I18n.shortLink],
                    selected: state.linkFormat,
                    dark: dark,
                    onChanged: (v) {
                      state.setLinkFormat(v);
                      Prefs.setLinkFormat(v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 4. 本地数据
            SectionCard(
              title: I18n.localData,
              dark: dark,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: VIcon('delete',
                      color: dark ? AppColors.darkPrimary : AppColors.primary,
                      size: 22),
                  title: Text(
                    I18n.clearCache,
                    style: TextStyle(color: dark ? Colors.white : AppColors.onSurface),
                  ),
                  onTap: () => _confirmClearCache(context, dark),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 5. 关于
            SectionCard(
              title: I18n.about,
              dark: dark,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: VIcon('info',
                      color: dark ? AppColors.darkPrimary : AppColors.primary,
                      size: 22),
                  title: Text(
                    I18n.aboutLinkForge,
                    style: TextStyle(color: dark ? Colors.white : AppColors.onSurface),
                  ),
                  onTap: () => _showAbout(context, dark),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 6. 版本
            SectionCard(
              title: I18n.version,
              dark: dark,
              child: SizedBox(
                width: double.infinity,
                child: M3EButton.filled(
                  onPressed: () => _checkUpdate(context),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VIcon('refresh',
                          color: dark ? const Color(0xFF381E72) : Colors.white,
                          size: 18),
                      const SizedBox(width: 8),
                      Text(I18n.checkUpdate),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClearCache(BuildContext context, bool dark) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => M3EDialog(
        title: I18n.clearCache,
        content: Text(I18n.clearCacheHint),
        actions: [
          M3EButton(onPressed: () => Navigator.of(context).pop(), label: Text(I18n.cancel), style: M3EButtonStyle.text),
          M3EButton.filled(
            onPressed: () {
              Prefs.clearProbeCache();
              probeResults.value = {};
              Navigator.of(context).pop();
              M3ESnackbar.show(context, message: I18n.cacheCleared);
            },
            label: Text(I18n.confirm),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context, bool dark) {
    showDialog<void>(
      context: context,
      builder: (_) => M3EDialog(
        title: I18n.aboutLinkForge,
        icon: VIcon('info',
            color: dark ? AppColors.darkPrimary : AppColors.primary,
            size: 32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LinkForge v$kVersion'),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(kRepoUrl), mode: LaunchMode.externalApplication),
              child: Text(
                '${I18n.githubRepo}: $kRepoUrl',
                style: const TextStyle(color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              I18n.t(
                '免责声明：本软件仅提供上传通道，文件由第三方节点存储。严禁上传违法违规内容，使用者自行承担全部法律责任。',
                'Disclaimer: This app only provides an upload channel; files are stored by third-party nodes. Do not upload illegal content; users bear all legal responsibility.',
              ),
              style: const TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
        ),
        actions: [
          M3EButton.filled(onPressed: () => Navigator.of(context).pop(), label: Text(I18n.confirm)),
        ],
      ),
    );
  }

  Future<void> _checkUpdate(BuildContext context) async {
    final result = await checkUpdate();
    if (!context.mounted) return;
    final state = context.read<AppState>();
    final dark = state.theme == 'dark' ||
        (state.theme == 'system' &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);
    if (result == false) {
      M3ESnackbar.show(context, message: I18n.updateCooldown);
      return;
    }
    if (result == null) {
      // 已是最新：轻提示弹窗
      showDialog<void>(
        context: context,
        builder: (_) => M3EDialog(
          title: I18n.latestVersion,
          content: Text('${I18n.version} $kVersion'),
          actions: [
            M3EButton.filled(onPressed: () => Navigator.of(context).pop(), label: Text(I18n.confirm)),
          ],
        ),
      );
      return;
    }
    final info = result as UpdateInfo;
    showDialog<void>(
      context: context,
      builder: (_) => M3EDialog(
        title: I18n.needUpdate,
        icon: VIcon('refresh',
            color: AppColors.primary,
            size: 32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${I18n.latestVersionLabel}: ${info.version}'),
            const SizedBox(height: 12),
            Text(I18n.updateContent,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(info.notes, style: const TextStyle(fontSize: 12, height: 1.5)),
          ],
        ),
        actions: [
          // 左侧白底按钮：手动更新 → 跳转网页
          M3EButton(
            onPressed: () {
              launchUrl(Uri.parse(kDownloadUrl), mode: LaunchMode.externalApplication);
              Navigator.of(context).pop();
            },
            label: Text(I18n.manualUpdate),
            style: M3EButtonStyle.filled,
            decoration: M3EButtonDecoration.styleFrom(
              backgroundColor: dark ? AppColors.cardDark : Colors.white,
              foregroundColor: dark ? Colors.white : AppColors.onSurface,
            ),
          ),
          const SizedBox(width: 10),
          // 最右侧深色按钮：立即下载
          M3EButton.filled(
            onPressed: () {
              final apk = info.apkUrl;
              launchUrl(
                Uri.parse(apk != null && apk.isNotEmpty ? apk : kDownloadUrl),
                mode: LaunchMode.externalApplication,
              );
              Navigator.of(context).pop();
            },
            label: Text(I18n.downloadNow),
          ),
        ],
      ),
    );
  }
}

/// 分段选择控件
class _Segmented<T> extends StatelessWidget {
  final List<T> values;
  final List<String> labels;
  final T selected;
  final bool dark;
  final ValueChanged<T> onChanged;
  const _Segmented({
    required this.values,
    required this.labels,
    required this.selected,
    required this.dark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return M3ESegmentedButton<T>(
      segments: [
        for (int i = 0; i < values.length; i++)
          M3ESegment<T>(value: values[i], label: labels[i]),
      ],
      selected: <T>{selected},
      onSelectionChanged: (set) {
        if (set.isNotEmpty) onChanged(set.first);
      },
      showSelectedIcon: false,
    );
  }
}
