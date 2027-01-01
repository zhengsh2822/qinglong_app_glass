import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber;
import 'package:qinglong_app/base/ui/container_page_route.dart';
import 'package:qinglong_app/base/ui/wallpaper_page_route.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putBool(spClassicPageTransition, true);
    appearanceMode.value = modeCyber; // 非壁纸底，避免测试里拉起真实壁纸服务
  });

  Route<dynamic> buildClassicRoute(
    String kind,
    String label, {
    bool popBlocked = false,
  }) {
    Widget builder(BuildContext _) => PopScope(
      canPop: !popBlocked,
      child: Scaffold(body: Center(child: Text(label))),
    );
    if (kind == 'wallpaper') {
      return WallpaperPageRoute<void>(builder: builder);
    }
    return ContainerPageRoute<void>(builder: builder);
  }

  Future<void> pumpHost(
    WidgetTester tester,
    String kind,
    GlobalKey<NavigatorState> navKey,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        theme: ThemeData.dark(),
        initialRoute: '/',
        onGenerateRoute: (settings) {
          if (settings.name == '/') {
            return buildClassicRoute(kind, 'first');
          }
          return buildClassicRoute(
            kind,
            settings.name == '/blocked' ? 'blocked' : 'second',
            popBlocked: settings.name == '/blocked',
          );
        },
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final kind in <String>['wallpaper', 'theme']) {
    testWidgets('经典转场($kind) 首页左缘右滑不能 pop 首路由（不会剩纯背景）', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      expect(find.text('first'), findsOneWidget);
      expect(navKey.currentState!.canPop(), isFalse);

      // 从左侧 20dp 内起手向右拖超过半屏，首路由也不应被拖走 / pop
      await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(navKey.currentState!.canPop(), isFalse);
      expect(find.text('first'), findsOneWidget, reason: '首路由（首页）必须留在栈内');
    });

    testWidgets('经典转场($kind) 二级页左缘右滑正常返回上一页', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      navKey.currentState!.pushNamed('/second');
      await tester.pumpAndSettle();
      expect(find.text('second'), findsOneWidget);
      expect(navKey.currentState!.canPop(), isTrue);

      await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(find.text('second'), findsNothing);
      expect(find.text('first'), findsOneWidget);
      expect(navKey.currentState!.canPop(), isFalse);
    });

    testWidgets('经典转场($kind) PopScope 拦截的页面左缘手势不生效', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      navKey.currentState!.pushNamed('/blocked');
      await tester.pumpAndSettle();
      expect(find.text('blocked'), findsOneWidget);

      await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(find.text('blocked'), findsOneWidget, reason: 'PopScope(canPop:false) 不应被手势绕过');
      expect(navKey.currentState!.canPop(), isTrue);
    });
  }
}
