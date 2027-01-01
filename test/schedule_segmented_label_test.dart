import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/glass_segmented_tab.dart';
import 'package:qinglong_app/module/dashboard/schedule_labels.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  test('标签常量使用半角括号，避免全角右括号尾部留白造成视觉左偏', () {
    expect(kScheduleLabelPanel, '内置调度');
    expect(kScheduleLabelSystem, '系统调度(crond)');
    expect(kScheduleLabelSystem.contains('（'), isFalse);
    expect(kScheduleLabelSystem.contains('）'), isFalse);
  });

  // 用 Note12 Turbo 的真实逻辑屏宽 1080 / 2.75 ≈ 392.73 验证分段滑块与文案排版盒对齐、不溢出
  for (final (String name, int mode) in <(String, int)>[
    ('浅色', modeLight),
    ('赛博', modeCyber),
    ('壁纸', modeWallpaper),
  ]) {
    testWidgets('今日定时调度分段（$name）：两档切换后文案盒与选中滑块居中、宽度包容', (tester) async {
      await tester.binding.setSurfaceSize(const Size(392.727, 700));
      await SpUtil.putInt(spThemeStyle, mode);
      appearanceMode.value = mode;
      addTearDown(() => appearanceMode.value = modeLight);
      final tc = TabController(length: 2, vsync: tester);
      addTearDown(tc.dispose);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeProvider.overrideWith(
              (ref) => ThemeViewModel()..changeTheme(mode),
            ),
          ],
          child: MaterialApp(
            home: ThemeColorsScope(
              colors: mode == modeWallpaper
                  ? WallpaperThemeColors()
                  : (mode == modeCyber ? CyberThemeColors() : LightThemeColors()),
              child: Scaffold(
                body: Center(
                  child: Padding(
                    // 模拟仪表盘卡片内部：屏宽 - 卡片边距(15*2) - 卡片内边距(15*2) ≈ 332.7 再扣分段组件左右 padding(15*2)
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                    child: SizedBox(
                      width: 332.7,
                      child: GlassSegmentedTab(
                        tabs: const [kScheduleLabelPanel, kScheduleLabelSystem],
                        tabController: tc,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (int i = 0; i < 2; i++) {
        tc.animateTo(i);
        await tester.pumpAndSettle();

        final Rect thumbRect =
            tester.getRect(find.byKey(const ValueKey('glass_tab_thumb')));
        final String label = i == 0 ? kScheduleLabelPanel : kScheduleLabelSystem;
        final Finder textFinder = find.text(label);
        expect(textFinder, findsOneWidget);
        final Rect textRect = tester.getRect(textFinder);

        // 排版盒中心与滑块中心重合（不受边框 inset 常量影响，误差 < 1px）
        expect((thumbRect.center.dx - textRect.center.dx).abs(), lessThan(1.0),
            reason: 'Tab[$i] 滑块中心应等于文案排版盒中心');
        // 文案宽度落在选中滑块内部，两侧均留有空间
        expect(thumbRect.width, greaterThan(textRect.width + 8),
            reason: 'Tab[$i] 文案不应顶到或超出滑块宽度');
      }
    });
  }
}
