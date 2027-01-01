import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance.dart' show appearanceMode;
import 'package:qinglong_app/base/appearance_migration.dart' show modeWallpaper;
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/glass_input_focus_shell.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/prism_blur_backdrop.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/route_page_backdrop.dart';
import 'package:qinglong_app/base/ui/tag_chip.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    appearanceMode.value = modeWallpaper;
  });

  Widget host({required int mode, required Widget child}) => ProviderScope(
        overrides: [
          themeProvider.overrideWith((ref) => ThemeViewModel()..changeThemeInstant(mode)),
        ],
        child: MaterialApp(
          home: ThemeColorsScope(
            colors: CyberThemeColors(),
            child: Scaffold(
              body: PrismLiquidBackdropHost(child: child),
            ),
          ),
        ),
      );

  testWidgets('独立输入框（外层无 prism 玻璃面，自身只有一层 prism）自动保留 prism 样式，不限定页面', (tester) async {
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: Column(
          children: const [
            GlassInputFocusShell(focused: false, child: SizedBox(height: 20, child: Text('未聚焦'))),
            GlassInputFocusShell(focused: true, child: SizedBox(height: 20, child: Text('聚焦中'))),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    expect(find.byType(PrismLiquidCardShell), findsNWidgets(2));
    expect(find.byType(prism.LiquidGlass), findsNWidgets(2));
    expect(find.byType(BackdropFilter), findsNothing);

    final boxes = tester
        .widgetList<Container>(
          find.descendant(of: find.byType(GlassInputFocusShell), matching: find.byType(Container)),
        )
        .where((c) => c.decoration is ShapeDecoration)
        .toList();
    expect(boxes.length, 2);
    expect(((boxes[0].decoration as ShapeDecoration).shape as RoundedSuperellipseBorder).side.width, 0);
    expect(((boxes[1].decoration as ShapeDecoration).shape as RoundedSuperellipseBorder).side.width, 1.0);
  });

  testWidgets('prism 玻璃卡内部的输入框自动改纯色块（不叠两层 prism），usePrism 可显式覆盖', (tester) async {
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: PrismLiquidCardShell(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: const [
              GlassInputFocusShell(focused: false, child: SizedBox(height: 20, child: Text('卡内未聚焦'))),
              GlassInputFocusShell(focused: true, child: SizedBox(height: 20, child: Text('卡内聚焦'))),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    // 只有外层卡片这一块 prism 玻璃，内部输入框不再嵌套 prism
    expect(find.byType(PrismLiquidCardShell), findsOneWidget);
    expect(find.byType(prism.LiquidGlass), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);

    final innerBoxes = tester
        .widgetList<Container>(
          find.descendant(of: find.byType(GlassInputFocusShell), matching: find.byType(Container)),
        )
        .where((c) => c.decoration is ShapeDecoration)
        .toList();
    expect(innerBoxes.length, 2);
    final deco0 = innerBoxes[0].decoration as ShapeDecoration;
    final deco1 = innerBoxes[1].decoration as ShapeDecoration;
    expect(deco0.color, isNotNull);
    expect(deco0.color!.a, greaterThan(0));
    expect((deco0.shape as RoundedSuperellipseBorder).side.width, 0);
    expect((deco1.shape as RoundedSuperellipseBorder).side.width, 1.0);
  });

  testWidgets('纯文案页背景 PrismBlurBackdrop 单独用 prism 模糊、关闭玻璃框参数，RoutePageBackdrop 按 blurSigma 分流', (tester) async {
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: const Column(
          children: [
            Expanded(child: PrismBlurBackdrop(blurSigma: 6, tintColor: Color(0x80000000))),
            Expanded(child: RoutePageBackdrop(blurSigma: 6)),
            Expanded(child: RoutePageBackdrop()),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    // 1 个直接 PrismBlurBackdrop + 1 个 RoutePageBackdrop(blurSigma: 6)；RoutePageBackdrop() 无模糊
    expect(find.byType(PrismBlurBackdrop), findsNWidgets(2));
    expect(find.byType(prism.LiquidGlass), findsNWidgets(2));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(ImageFiltered), findsNothing);

    final glass = tester.widgetList<prism.LiquidGlass>(find.byType(prism.LiquidGlass)).first;
    expect(glass.style.blur, 6);
    expect(glass.style.tint.a, 0);
    expect(glass.style.rim, 0);
    expect(glass.style.rimAdded, 0);
    expect(glass.style.refraction, 0);
    expect(glass.style.hairline, 0);
    expect(glass.style.hairlineSide, 0);
    expect(glass.borderRadius, BorderRadius.zero);
  });

  testWidgets('OptimizedFrostedGlass 底座去模糊：sigma>0 也永不产生 BackdropFilter', (tester) async {
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: OptimizedFrostedGlass(
          sigma: 20,
          child: const SizedBox(width: 100, height: 60, child: Text('legacy')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('壁纸背景忽略模糊值（含 spBgBlurSigma 与 overrideBlurSigma），无 ImageFiltered/BackdropFilter', (tester) async {
    await SpUtil.putDouble(spBgBlurSigma, 20.0);
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: WallpaperBackground(overrideBlurSigma: 20),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('GlassContainer、OptionalBlur、TagChip 均不再包含旧模糊层', (tester) async {
    await tester.pumpWidget(
      host(
        mode: modeWallpaper,
        child: Column(
          children: const [
            GlassContainer(borderRadius: 12, backgroundColor: Colors.black54, child: SizedBox(height: 30)),
            OptionalBlur(sigma: 20, child: SizedBox(height: 30)),
            TagChip(label: '标签'),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(OptimizedFrostedGlass), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
