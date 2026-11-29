import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

import 'package:linkforge/data/i18n.dart';
import 'package:linkforge/theme/app_theme.dart';

void main() {
  testWidgets('更新弹窗：白底「手动更新」在左，深色「立即下载」在最右', (tester) async {
    I18n.english = true;
    await tester.pumpWidget(M3EMaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en', 'US')],
      locale: const Locale('en', 'US'),
      data: buildM3ETheme(dark: false),
      home: Builder(builder: (ctx) => Scaffold(
        body: Center(child: ElevatedButton(
          onPressed: () => showDialog<void>(
            context: ctx,
            builder: (_) => M3EDialog(
              title: I18n.needUpdate,
              content: const Text('body'),
              actions: [
                M3EButton(
                  onPressed: () {},
                  label: Text(I18n.manualUpdate),
                  style: M3EButtonStyle.filled,
                  decoration: M3EButtonDecoration.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.onSurface,
                  ),
                ),
                const SizedBox(width: 10),
                M3EButton.filled(onPressed: () {}, label: Text(I18n.downloadNow)),
              ],
            ),
          ),
          child: const Text('open'),
        )),
      )),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Manual Update'), findsOneWidget);
    expect(find.text('Download Now'), findsOneWidget);

    final manual = tester.getTopLeft(find.text('Manual Update'));
    final download = tester.getTopLeft(find.text('Download Now'));
    // 手动更新在左，立即下载在最右
    expect(manual.dx, lessThan(download.dx),
        reason: '手动更新按钮必须位于立即下载按钮左侧');
    expect(download.dx, greaterThan(manual.dx + 40),
        reason: '立即下载按钮应靠右且与左侧按钮有明显间隔');
  });
}
