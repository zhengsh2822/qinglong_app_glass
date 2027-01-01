import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/content_entrance.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  tearDown(() {
    appearanceMode.value = modeCyber;
  });

  testWidgets('壁纸模式 ContentEntrance 首帧即 100% 不透明直出（无 Opacity/Transform saveLayer 隔离），非壁纸保留淡入', (tester) async {
    await SpUtil.putInt(spThemeStyle, modeWallpaper);
    appearanceMode.value = modeWallpaper;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ContentEntrance(
              child: PrismLiquidCardShell(
                borderRadius: BorderRadius.circular(18),
                child: const SizedBox(height: 40, width: 200, child: Text('棱镜卡')),
              ),
            ),
          ),
        ),
      ),
    );
    // 不推进任何帧时间：首帧就应立即完整渲染子树，且卡片外层不包 Opacity 隔离层
    expect(
      find.ancestor(of: find.byType(PrismLiquidCardShell), matching: find.byType(Opacity)),
      findsNothing,
    );
    expect(find.byType(PrismLiquidCardShell), findsOneWidget);

    // 推进 280ms 以上卡片外仍无 Opacity（不会先退化后跳变）
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.ancestor(of: find.byType(PrismLiquidCardShell), matching: find.byType(Opacity)),
      findsNothing,
    );
    expect(find.byType(PrismLiquidCardShell), findsOneWidget);

    // 另起一个非壁纸模式的新实例：仍有自己的柔和淡入动画（存在 Opacity，推进结束后移除）
    appearanceMode.value = modeLight;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContentEntrance(
            key: const ValueKey<String>('non_wp'),
            child: const SizedBox(height: 40, width: 200, child: Text('普通卡')),
          ),
        ),
      ),
    );
    expect(
      find.descendant(of: find.byType(ContentEntrance), matching: find.byType(Opacity)),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: find.byType(ContentEntrance), matching: find.byType(Opacity)), findsNothing);
  });

  testWidgets('卡片「待机」状态色：壁纸模式为浅中性灰 0xFFCCCCCC，深色模式沿用 idleGray 不变', (tester) async {
    late Color wallpaperIdle;
    late Color darkIdle;

    Widget scope(int mode, ValueChanged<Color> onRead) => ProviderScope(
          key: ValueKey<int>(mode),
          overrides: [
            themeProvider.overrideWith((ref) => ThemeViewModel()..changeThemeInstant(mode)),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                onRead(ref.watch(themeProvider).themeColor.idleStateColor());
                return const SizedBox.shrink();
              },
            ),
          ),
        );

    await tester.pumpWidget(scope(modeWallpaper, (c) => wallpaperIdle = c));
    await tester.pumpWidget(scope(modeCyber, (c) => darkIdle = c));

    expect(wallpaperIdle, const Color(0xFFCCCCCC));
    // 纯中性无紫调（R=G=B）
    expect(wallpaperIdle.r, wallpaperIdle.g);
    expect(wallpaperIdle.g, wallpaperIdle.b);
    expect(darkIdle, const Color(0xFF4A4A4A));
  });
}
