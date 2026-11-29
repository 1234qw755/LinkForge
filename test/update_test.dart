import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:linkforge/data/prefs.dart';
import 'package:linkforge/services/update_checker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  test('冷却期常量为 30 分钟', () {
    expect(kCooldownMs, 30 * 60 * 1000);
  });

  test('最小间隔常量为 15 分钟', () {
    expect(kMinIntervalMs, 15 * 60 * 1000);
  });

  test('15 分钟内检查（含强制）直接返回冷却中，不发网络请求', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await Prefs.setLastUpdateCheck(now - 5 * 60 * 1000); // 5 分钟前

    final result = await checkUpdate();
    expect(result, isFalse, reason: '5 分钟前检查过，应处于冷却中');

    final forced = await checkUpdate(force: true);
    expect(forced, isFalse, reason: '15 分钟内强制检查同样应被拦截');
  });

  test('15~30 分钟之间：非强制被冷却拦截', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await Prefs.setLastUpdateCheck(now - 20 * 60 * 1000); // 20 分钟前

    final result = await checkUpdate();
    expect(result, isFalse, reason: '20 分钟前检查过，未满 30 分钟冷却期');
  });

  test('超过 30 分钟后允许检查', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await Prefs.setLastUpdateCheck(now - 40 * 60 * 1000); // 40 分钟前

    // 这里会真正发起网络请求；无论成功与否都不应返回 false（冷却中）。
    final result = await checkUpdate();
    expect(result, isNot(false), reason: '超过冷却期不应被拦截');
  });

  test('从未检查过时允许检查', () async {
    final result = await checkUpdate();
    expect(result, isNot(false));
  });
}
