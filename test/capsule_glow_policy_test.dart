import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/services/wallpaper_service.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';

Widget _host({required int mode, required ThemeColors colors, required Widget child}) {
  return ProviderScope(
    overrides: [
      themeProvider.overrideWith((ref) => ThemeViewModel()..changeThemeInstant(mode)),
    ],
    child: MaterialApp(
      home: ThemeColorsScope(
        colors: colors,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

List<BoxShadow> _cardShadows(WidgetTester tester) {
  final deco = tester.widget<Container>(find.byType(Container).first).decoration!;
  if (deco is ShapeDecoration) return deco.shadows ?? const [];
  if (deco is BoxDecoration) return deco.boxShadow ?? const [];
  return const [];
}

void main() {
  testWidgets('V2 赛博：普通与置顶、圆形与超椭圆均为 2 层集中柔光且无 blur>=10 外阴影', (tester) async {
    for (final style in [AppCornerStyle.circular, AppCornerStyle.continuous]) {
      for (final pinned in [false, true]) {
        await tester.pumpWidget(_host(
          mode: modeCyber,
          colors: CyberThemeColors(),
          child: CapsuleGlowCard(
            cornerStyle: style,
            isPinned: pinned,
            child: const SizedBox(width: 200, height: 80),
          ),
        ));
        final shadows = _cardShadows(tester);
        expect(shadows.length, 2, reason: 'V2 只保留顶部亮边与一层集中柔光');
        expect(shadows[0].blurRadius, 2.0);
        expect(shadows[0].spreadRadius, 0.0);
        expect(shadows[0].offset, const Offset(0, -0.6));
        expect(shadows[0].color, CyberColors.cyan.withValues(alpha: 0.30 * 0.5));
        expect(shadows[1].blurRadius, closeTo((5 * 0.5 + 2) * (pinned ? 1.25 : 1.0), 1e-6));
        expect(shadows[1].spreadRadius, closeTo(0.6, 1e-6));
        expect(shadows[1].offset, const Offset(0, 0.5));
        expect(shadows[1].color, CyberColors.cyan.withValues(alpha: 0.16 * 0.5));
        expect(shadows.any((s) => s.blurRadius >= 10), isFalse, reason: '不再保留 blur 14 弱外光');
      }
    }
  });

  testWidgets('V2 浅色：2 层阴影（白高光 + 轻外阴影），无 blur>=10 重外阴影', (tester) async {
    await tester.pumpWidget(_host(
      mode: modeLight,
      colors: LightThemeColors(),
      child: const CapsuleGlowCard(child: SizedBox(width: 200, height: 80)),
    ));
    final shadows = _cardShadows(tester);
    expect(shadows.length, 2);
    expect(shadows[0].blurRadius, 2.0);
    expect(shadows[1].blurRadius, closeTo(6.0, 1e-6));
  });

  test('壁纸自动换纯门控：仅开启+池非空+前台才运行', () {
    expect(shouldRunWallpaperAutoSwitch(enabled: true, poolNotEmpty: true, appForeground: true), isTrue);
    expect(shouldRunWallpaperAutoSwitch(enabled: false, poolNotEmpty: true, appForeground: true), isFalse);
    expect(shouldRunWallpaperAutoSwitch(enabled: true, poolNotEmpty: false, appForeground: true), isFalse);
    expect(shouldRunWallpaperAutoSwitch(enabled: true, poolNotEmpty: true, appForeground: false), isFalse);
  });
}
