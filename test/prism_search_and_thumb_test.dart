import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:prism_ui/color_scheme.dart' as prism_cs;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance_migration.dart' show modeWallpaper;
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/glass_segmented_tab.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/search_cell.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  test('顶部分段滑块对比度纯函数：选中文字与滑块对比 ≥ 10，滑块与黑轨道对比 ≥ 10', () {
    const cyan = Color(0xFF00E5F5);
    final textColor = segmentThumbContrastText(cyan);
    expect(segmentColorContrastRatio(cyan, textColor), greaterThan(10));
    expect(segmentColorContrastRatio(cyan, Colors.black), greaterThan(10));
    // 深色滑块底色自动选白字
    expect(segmentThumbContrastText(const Color(0xFF101418)), Colors.white);
  });

  for (final mode in [modeWallpaper, 1]) {
    testWidgets('GlassSegmentedTab 模式 $mode 滑块无描边且壁纸滑块实色高对比', (tester) async {
      final tc = TabController(
        length: 4,
        initialIndex: 0,
        vsync: const TestVSync(),
      );
      addTearDown(tc.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            themeProvider.overrideWith(
              (ref) => ThemeViewModel()..changeThemeInstant(mode),
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => ThemeColorsScope(
                colors: context.themeColors,
                child: Scaffold(
                  body: GlassSegmentedTab(
                    tabs: const ['全部', '运行中', '空闲中', '已禁用'],
                    tabController: tc,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);

      final thumb = tester.widget<Container>(
        find.byKey(const ValueKey('glass_tab_thumb')),
      );
      final deco = thumb.decoration as BoxDecoration;
      expect(deco.border, isNull, reason: '所有模式滑块统一无描边');
      expect(deco.gradient, isNull, reason: '滑块为实色填充，不渐变衰减');
      expect(deco.boxShadow, isEmpty, reason: '纯色滑块无固定投影');
      if (mode == modeWallpaper) {
        expect(
          deco.color,
          const Color(0x2EAEAEB2),
          reason: '壁纸滑块改为与深色模式一致的纯色滑块',
        );
      } else {
        expect(deco.color, const Color(0x2EAEAEB2));
      }
    });
  }

  testWidgets('壁纸轨道为深青黑液态透镜色 #0C1917；非壁纸轨道在毛玻璃开关开启时也不透明', (tester) async {
    await SpUtil.putBool(spBlurEffect, true);
    for (final int mode in [modeWallpaper, 0, 3]) {
      final tc = TabController(
        length: 4,
        initialIndex: 0,
        vsync: const TestVSync(),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey<int>(mode),
          overrides: [
            themeProvider.overrideWith(
              (ref) => ThemeViewModel()..changeThemeInstant(mode),
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => ThemeColorsScope(
                colors: context.themeColors,
                child: Scaffold(
                  body: GlassSegmentedTab(
                    tabs: const ['全部', '运行中', '空闲中', '已禁用'],
                    tabController: tc,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);

      final capsule = tester.widget<Container>(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).borderRadius ==
                  BorderRadius.circular(22) &&
              (w.decoration as BoxDecoration).color != null,
        ),
      );
      final deco = capsule.decoration as BoxDecoration;
      if (mode == modeWallpaper) {
        expect(deco.color, const Color(0xFF0C1917), reason: '壁纸轨道为用户指定深青黑透镜色');
        expect(deco.color, isNot(Colors.black));
      } else {
        expect(deco.color!.a, 1.0, reason: '非壁纸轨道恒不透明，不再因去模糊残留 alpha 0.45 透字');
      }
      // 检查外层没有再垫纯黑 ColoredBox
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('glass_tab_thumb')),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == Colors.black,
          ),
        ),
        findsNothing,
      );
      tc.dispose();
    }
  });

  testWidgets('PrismLiquidDock：壁纸保持原生 pill，非壁纸沿用原生模糊/雾感参数（仅浅色去灰 hairline）', (
    tester,
  ) async {
    final cases = [(true, true), (false, true), (false, false)];
    for (final (bool wp, bool dark) in cases) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey<String>('${wp}_$dark'),
          child: MaterialApp(
            home: Scaffold(
              body: PrismLiquidBackdropHost(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: PrismLiquidDock(
                    selectedIndex: 0,
                    selectedColor: const Color(0xFF00E5F5),
                    unselectedColor: Colors.white,
                    onSelected: (_) {},
                    wallpaper: wp,
                    dark: dark,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final dock = tester.widget<prism.NavigationDock>(
        find.byType(prism.NavigationDock),
      );
      if (wp) {
        expect(dock.barStyle, isNull, reason: '壁纸模式保持 prism 原生 pill');
      } else {
        final cs =
            prism_cs.ColorScheme.fromSeed(
              seedColor: const Color(0xFF00E5F5),
              brightness: dark ? Brightness.dark : Brightness.light,
              style: prism.ColorStyle.vivid,
            ).copyWith(
              primary: const Color(0xFF00E5F5),
              onSurfaceVariant: Colors.white,
            );
        final pill = prism.LiquidGlassStyle.pill(cs);
        expect(dock.barStyle, isNotNull);
        // 模糊/雾感/色调/折射/高光与原生 pill 完全一致（blur=0, haze=0.72, hazeBlur=15.6）
        expect(dock.barStyle!.blur, pill.blur, reason: '非壁纸底栏模糊值与原生 pill 一致');
        expect(dock.barStyle!.haze, pill.haze);
        expect(dock.barStyle!.hazeBlur, pill.hazeBlur);
        expect(dock.barStyle!.rim, pill.rim);
        expect(dock.barStyle!.refraction, pill.refraction);
        if (dark) {
          expect(dock.barStyle!.tint, pill.tint);
          expect(dock.barStyle, equals(pill), reason: '深色非壁纸 100% 原生 pill');
          expect(dock.barShadows, isNull);
        } else {
          expect(dock.barStyle!.hairline, 0, reason: '浅色去掉灰色细描边');
          expect(dock.barStyle!.hairlineSide, 0);
          expect(
            dock.barStyle!.tint,
            pill.tint,
            reason: '浅色 tint 浓度与原生 pill 一致（0.576 清透，避免 0.76 厚膜像纯色板）',
          );
          expect(dock.barShadows, isNotNull, reason: '浅色底栏有原生外阴影与卡片拉开对比');
          expect(dock.barShadows, isNotEmpty);
        }
      }
    }
  });

  testWidgets(
    'SearchCell 壁纸毛玻璃卡模式换 prism 卡片壳（无 BackdropFilter），清除功能正常；纯色卡模式保持原样',
    (tester) async {
      await SpUtil.putBool(spCardGlassEnabled, true);
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      Widget host(int mode) => ProviderScope(
        overrides: [
          themeProvider.overrideWith(
            (ref) => ThemeViewModel()..changeThemeInstant(mode),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            home: ThemeColorsScope(
              colors: ref.watch(themeProvider).themeColor,
              child: Scaffold(
                body: PrismLiquidBackdropHost(
                  child: Center(child: SearchCell(controller: controller)),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(host(modeWallpaper));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);

      expect(find.byType(PrismLiquidCardShell), findsOneWidget);
      expect(find.byType(prism.LiquidGlass), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SearchCell),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      // 高度仍为 44
      final SizedBox sized = tester.widget<SizedBox>(
        find
            .ancestor(
              of: find.byType(PrismLiquidCardShell),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(sized.height, 44);

      // 输入文字后清除按钮出现且点击清空
      controller.text = 'abc';
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byType(GestureDetector).last);
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.text, '');

      // 切到纯色卡模式：回纯色搜索框，无 prism 壳
      await SpUtil.putBool(spCardGlassEnabled, false);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(host(modeWallpaper));
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      expect(find.byType(PrismLiquidCardShell), findsNothing);

      // 非壁纸外观也不进 prism 壳
      await tester.pumpWidget(host(1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(PrismLiquidCardShell), findsNothing);
    },
  );
}
