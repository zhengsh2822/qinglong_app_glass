import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance_migration.dart' show modeWallpaper;
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void _noop() {}

Widget _host({required int mode, required Widget child}) {
  return ProviderScope(
    overrides: [
      themeProvider.overrideWith(
        (ref) => ThemeViewModel()..changeThemeInstant(mode),
      ),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        return MaterialApp(
          home: ThemeColorsScope(
            colors: ref.watch(themeProvider).themeColor,
            child: Scaffold(
              body: PrismLiquidBackdropHost(child: Center(child: child)),
            ),
          ),
        );
      },
    ),
  );
}

Future<void> _setCardGlass(WidgetTester tester, bool enabled) async {
  await SpUtil.putBool(spCardGlassEnabled, enabled);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putBool(spCardGlassEnabled, true);
  });

  testWidgets(
    'SwipeGlassCard 壁纸毛玻璃卡：换 prism 清透棱镜壳，无 OptimizedFrostedGlass，滑动层保留',
    (tester) async {
      await tester.pumpWidget(
        _host(
          mode: modeWallpaper,
          child: SwipeGlassCard(
            isPinned: true,
            highlightPinned: true,
            endActions: const [
              SwipeActionSpec(
                label: '编辑',
                icon: Icons.edit,
                color: Colors.cyan,
                onTap: _noop,
              ),
            ],
            child: const SizedBox(
              width: 260,
              height: 90,
              child: Text('任务卡片内容'),
            ),
          ),
        ),
      );
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);

      expect(find.byType(PrismLiquidCardShell), findsOneWidget);
      expect(find.byType(prism.LiquidGlass), findsOneWidget);
      expect(find.byType(OptimizedFrostedGlass), findsNothing);
      expect(find.byType(CyberSlidable), findsOneWidget);
      expect(find.text('任务卡片内容'), findsOneWidget);

      final glass = tester.widget<prism.LiquidGlass>(
        find.byType(prism.LiquidGlass),
      );
      expect(glass.steadyFrost, isFalse);
      expect(glass.style.blur, 2.50);
      expect(glass.style.haze, 0.0);
      expect(glass.style.hazeBlur, 0.0);
      expect(glass.style.rim, 0.60);
      expect(glass.style.rimSaturation, 0.50);
      expect(glass.style.rimAdded, 0.40);
      expect(glass.style.rimWidth, 1.80);
      expect(glass.style.rimFocus, 1.00);
      expect(glass.style.rimTail, 0.17);
      expect(glass.style.tint.a, 0.50);
      expect(glass.style.saturation, 2.51);
      expect(glass.style.brightness, 1.15);
      expect(glass.style.contrast, -0.40);
      expect(glass.style.refraction, 50.25);
      expect(glass.style.bevel, 20.00);
      expect(glass.style.hairline, 0.00);
      expect(glass.style.hairlineSide, 0.75);
      expect(glass.style.dispersion, 0.00);
    },
  );

  testWidgets('SwipeGlassCard 壁纸纯色卡（sigma<=0）：保持原纯色与描边路径，不进 prism 壳', (
    tester,
  ) async {
    await _setCardGlass(tester, false);
    await tester.pumpWidget(
      _host(
        mode: modeWallpaper,
        child: SwipeGlassCard(
          child: const SizedBox(width: 260, height: 90, child: Text('纯色卡内容')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(PrismLiquidCardShell), findsNothing);
    expect(find.byType(OptimizedFrostedGlass), findsOneWidget);
  });

  testWidgets('SwipeGlassCard 非壁纸外观：不进 prism 卡片壳', (tester) async {
    await _setCardGlass(tester, true);
    await tester.pumpWidget(
      _host(
        mode: modeCyber,
        child: SwipeGlassCard(
          child: const SizedBox(width: 260, height: 90, child: Text('赛博卡片内容')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(PrismLiquidCardShell), findsNothing);
  });

  testWidgets('GlassCard 只在壁纸毛玻璃（非 forceOpaqueSolid 且 sigma>0）走 prism 壳', (
    tester,
  ) async {
    Future<void> resetTree() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    // 1. 壁纸 + sigma>0 → prism 壳且 padding 保留
    await _setCardGlass(tester, true);
    await tester.pumpWidget(
      _host(
        mode: modeWallpaper,
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          child: const Text('GlassCard内容'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(PrismLiquidCardShell), findsOneWidget);
    expect(
      tester
          .widget<PrismLiquidCardShell>(find.byType(PrismLiquidCardShell))
          .padding,
      const EdgeInsets.all(14),
    );

    // 2. 壁纸 + forceOpaqueSolid → 不走 prism 壳
    await resetTree();
    await tester.pumpWidget(
      _host(
        mode: modeWallpaper,
        child: GlassCard(forceOpaqueSolid: true, child: const Text('强制实色')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(PrismLiquidCardShell), findsNothing);
    expect(find.byType(OptimizedFrostedGlass), findsOneWidget);

    // 3. 非壁纸 → 不走 prism 壳
    await resetTree();
    await tester.pumpWidget(
      _host(
        mode: modeCyber,
        child: GlassCard(child: const Text('赛博GlassCard')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(PrismLiquidCardShell), findsNothing);
    expect(find.byType(OptimizedFrostedGlass), findsOneWidget);
  });

  testWidgets('PrismLiquidCardShell 不污染卡片内部 IconTheme', (tester) async {
    await tester.pumpWidget(
      _host(
        mode: modeWallpaper,
        child: IconTheme(
          data: const IconThemeData(color: Color(0xFF123456), size: 31),
          child: PrismLiquidCardShell(child: const Icon(Icons.star)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final ctx = tester.element(find.byType(Icon));
    final theme = IconTheme.of(ctx);
    expect(theme.color, const Color(0xFF123456));
    expect(theme.size, 31);
    expect(tester.takeException(), isNull);
  });
}
