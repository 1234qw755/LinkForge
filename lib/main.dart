import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:provider/provider.dart';

import 'data/credentials.dart';
import 'data/i18n.dart';
import 'data/prefs.dart';
import 'services/app_state.dart';
import 'services/upload_notification.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/error_display.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // release 模式下把 build 异常显示在屏幕上（默认空白页），便于定位真机崩溃。
  ErrorWidget.builder = (details) => buildErrorPage(details);

  // 启动阶段的任何异常都不应导致白屏：用兜底偏好值继续启动。
  bool english = false;
  String theme = 'system';
  String nodeFilter = 'all';
  String linkFormat = 'native';
  try {
    await Prefs.init();
    english = Prefs.language == 'en';
    theme = Prefs.theme;
    nodeFilter = Prefs.nodeFilter;
    linkFormat = Prefs.linkFormat;
    loadCredentials(Prefs.credentials);
  } catch (_) {
    // 偏好读取失败时用默认值，保证 App 仍然能进入界面。
  }

  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } catch (_) {
    // 个别设备不支持方向设置时忽略。
  }

  // 初始化上传前台服务通知（失败也不影响启动）。
  await UploadNotification.instance.init();

  I18n.english = english;
  final state = AppState();
  state.loadPrefs(
    english: english,
    theme: theme,
    nodeFilter: nodeFilter,
    linkFormat: linkFormat,
  );

  runApp(MyApp(state: state));
}

class MyApp extends StatelessWidget {
  final AppState state;
  const MyApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: state,
      child: Consumer<AppState>(
        builder: (context, appState, _) {
          final dark = appState.theme == 'dark' ||
              (appState.theme == 'system' &&
                  MediaQuery.of(context).platformBrightness == Brightness.dark);
          return M3EMaterialApp(
            title: 'LinkForge',
            debugShowCheckedModeBanner: false,
            // M3EMaterialApp 在 localizationsDelegates 为 null 时不会自动补齐，
            // 必须显式提供，否则 AppBar / Tooltip / 进度条等组件因缺少
            // MaterialLocalizations 在首帧抛异常（表现为一进去就闪退、白屏）。
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [
              Locale('zh', 'CN'),
              Locale('en', 'US'),
            ],
            data: buildM3ETheme(dark: dark),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
