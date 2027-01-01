import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance_migration.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  testWidgets('OptimizedFrostedGlass sigma=0 保留 RepaintBoundary 并用原生超椭圆裁剪而非 ClipPath', (tester) async {
    await SpUtil.putBool(spCardGlassEnabled, false);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: OptimizedFrostedGlass(
              sigma: 0,
              borderRadius: BorderRadius.circular(18),
              child: const SizedBox(width: 120, height: 60, child: Text('solid')),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(
      find.descendant(
        of: find.byType(OptimizedFrostedGlass),
        matching: find.byType(RepaintBoundary),
      ),
      findsOneWidget,
    );
    expect(find.byType(ClipRSuperellipse), findsOneWidget);
    expect(find.byType(ClipPath), findsNothing);
  });

  testWidgets('SwipeGlassCard 壁纸纯色卡（开关关闭）消除重复路径裁剪且左右滑手势正常', (tester) async {
    await SpUtil.putBool(spCardGlassEnabled, false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeProvider.overrideWith(
            (ref) => ThemeViewModel()..changeThemeInstant(modeWallpaper),
          ),
        ],
        child: MaterialApp(
          home: ThemeColorsScope(
            colors: WallpaperThemeColors(),
            child: Scaffold(
              body: ListView(
                children: [
                  SwipeGlassCard(
                    slidableKey: const ValueKey('t1'),
                    endActions: [
                      SwipeActionSpec(
                        label: '编辑',
                        icon: Icons.edit,
                        color: const Color(0xFF00F0FF),
                        onTap: () {},
                      ),
                    ],
                    child: const SizedBox(
                      height: 80,
                      child: Center(child: Text('任务卡片')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(OptimizedFrostedGlass), findsOneWidget);
    expect(find.byType(CyberSlidable), findsOneWidget);
    // 卡片子树内零通用路径 ClipPath（外框已是原生 ClipRSuperellipse，滑动层也不再重复包 ClipPath）
    expect(
      find.descendant(
        of: find.byType(SwipeGlassCard),
        matching: find.byType(ClipPath),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(SwipeGlassCard),
        matching: find.byType(ClipRSuperellipse),
      ),
      findsWidgets,
    );

    // 左滑手势仍正常露出 ActionPane
    await tester.drag(find.byType(Slidable), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.byType(ActionPane), findsOneWidget);
  });

  testWidgets('WallpaperBackground 默认把静态背景层包入 RepaintBoundary 复用缓存', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: WallpaperBackground())),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(WallpaperBackground),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
  });
}
