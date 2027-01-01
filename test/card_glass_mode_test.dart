import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/module/others/blur_settings_page.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  testWidgets('卡片样式页：旧模糊滑块全部移除，卡片样式开关控制纯色卡调节显示', (tester) async {
    await SpUtil.putBool(spCardGlassEnabled, false); // 初始为纯色卡
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ThemeColorsScope(
            colors: CyberThemeColors(),
            child: const BlurSettingsPage(),
          ),
        ),
      ),
    );
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);

    // 旧「卡片模糊」滑块文案已不存在，「背景模糊」保留
    expect(find.text('卡片模糊'), findsNothing);
    expect(find.text('背景模糊'), findsNothing);
    expect(find.text('卡片样式'), findsWidgets);
    expect(find.byType(Slider), findsOneWidget, reason: '纯色卡模式下仅有纯色不透明度滑块，无模糊滑块');

    // 纯色卡模式下：纯色调节卡显示，Switch 关闭
    expect(find.text('卡片纯色'), findsOneWidget);
    Switch sw = tester.widget<Switch>(find.byKey(const ValueKey('card_glass_switch')));
    expect(sw.value, isFalse);

    // 切到毛玻璃卡：provider 立即更新、SP 持久化、纯色调节隐藏
    await tester.tap(find.byKey(const ValueKey('card_glass_switch')));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    sw = tester.widget<Switch>(find.byKey(const ValueKey('card_glass_switch')));
    expect(sw.value, isTrue);
    expect(container.read(cardGlassEnabledProvider), isTrue);
    expect(SpUtil.getBool(spCardGlassEnabled, defValue: false), isTrue);
    expect(find.text('卡片纯色'), findsNothing);
    expect(find.byType(Slider), findsNothing, reason: '毛玻璃卡模式下无任何滑块');
    expect(isCardSolidMode(), isFalse, reason: '搜索框等 isCardSolidMode 同步返回非纯色模式');

    // 切回纯色卡：isCardSolidMode 同步为 true
    await tester.tap(find.byKey(const ValueKey('card_glass_switch')));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('卡片纯色'), findsOneWidget);
    expect(isCardSolidMode(), isTrue);
  });

  test('卡片样式默认值与固定模糊常量契约', () {
    expect(isCardGlassModeEnabledSync(), isTrue);
    expect(isCardSolidMode(), isFalse);
    expect(kFixedGlassBlurSigma, 4.0);
  });
}
