import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:provider/provider.dart';

import 'package:linkforge/services/app_state.dart';
import 'package:linkforge/screens/home_screen.dart';
import 'package:linkforge/screens/settings_screen.dart';
import 'package:linkforge/theme/app_theme.dart';

Widget buildHarness(AppState state, Widget home, {bool dark = false}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: Consumer<AppState>(
      builder: (context, s, _) => M3EMaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        data: buildM3ETheme(dark: dark),
        home: home,
      ),
    ),
  );
}

void main() {
  for (final dark in [false, true]) {
    final label = dark ? '深色' : '浅色';
    final theme = dark ? 'dark' : 'light';

    testWidgets('首页首帧渲染-$label', (tester) async {
      final state = AppState()
        ..loadPrefs(english: false, theme: theme, nodeFilter: 'all', linkFormat: 'native');
      await tester.pumpWidget(buildHarness(state, const HomeScreen(), dark: dark));
      await tester.pumpAndSettle();
      expect(find.text('LinkForge'), findsWidgets);
    });

    testWidgets('首页英文首帧渲染-$label', (tester) async {
      final state = AppState()
        ..loadPrefs(english: true, theme: theme, nodeFilter: 'all', linkFormat: 'native');
      await tester.pumpWidget(buildHarness(state, const HomeScreen(), dark: dark));
      await tester.pumpAndSettle();
    });

    testWidgets('设置页首帧渲染-$label', (tester) async {
      final state = AppState()
        ..loadPrefs(english: false, theme: theme, nodeFilter: 'all', linkFormat: 'native');
      await tester.pumpWidget(buildHarness(state, const SettingsScreen(), dark: dark));
      await tester.pumpAndSettle();
    });
  }
}
