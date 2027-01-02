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
    await SpUtil.putBool(spClassicPageTransition, false); // 容器展开模式
    appearanceMode.value = modeCyber;
  });

  PageRoute<void> buildRoute(
    String kind, {
    required String label,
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
        onGenerateRoute: (settings) =>
            buildRoute(kind, label: settings.name == '/' ? 'first' : 'second'),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final kind in <String>['wallpaper', 'theme']) {
    testWidgets('容器展开($kind) 首页左缘跟手拖动仍不能 pop 首路由', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);

      await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(navKey.currentState!.canPop(), isFalse);
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets('容器展开($kind) 二级页左缘拖动跟手：未松手窗口收缩但路由还在；小幅慢拖松手回弹到全屏', (
      tester,
    ) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      final PageRoute<void> route2 = buildRoute(kind, label: 'second');
      navKey.currentState!.push(route2);
      await tester.pumpAndSettle();
      expect(route2.animation!.value, 1.0);

      final TestGesture g = await tester.startGesture(const Offset(5, 300));
      // 分段慢速拖动约 80dp，保持速度低于 pop 阈值
      for (int i = 0; i < 10; i++) {
        await g.moveBy(const Offset(8, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final double draggedValue = route2.animation!.value;
      expect(draggedValue, lessThan(1.0), reason: '拖动时路由进度必须跟手下降');
      expect(draggedValue, greaterThan(0.5));
      expect(find.text('second'), findsOneWidget, reason: '跟手拖动中尚未松手，不能提前 pop');
      expect(navKey.currentState!.userGestureInProgress, isTrue);

      await g.up();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        navKey.currentState!.userGestureInProgress,
        isTrue,
        reason: '回弹动画播放期间用户手势会话应延续，避免过渡曲线切换跳变',
      );

      await tester.pumpAndSettle();
      expect(route2.animation!.value, 1.0, reason: '回弹完成后必须回到 1（全屏展开）');
      expect(navKey.currentState!.userGestureInProgress, isFalse);
      expect(navKey.currentState!.canPop(), isTrue, reason: '回弹不等于 pop，二级页仍留在栈顶');
      expect(find.text('second'), findsOneWidget);

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
    });

    testWidgets('容器展开($kind) 二级页左缘拖动过半松手正常跟手收回上一页', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      final PageRoute<void> route2 = buildRoute(kind, label: 'second');
      navKey.currentState!.push(route2);
      await tester.pumpAndSettle();

      await tester.dragFrom(const Offset(5, 300), const Offset(560, 0));
      await tester.pumpAndSettle();

      expect(find.text('second'), findsNothing);
      expect(find.text('first'), findsOneWidget);
      expect(navKey.currentState!.canPop(), isFalse);
      expect(navKey.currentState!.userGestureInProgress, isFalse);
    });

    testWidgets('容器展开($kind) PopScope 拦截页面不响应左缘跟手返回', (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      await pumpHost(tester, kind, navKey);
      final PageRoute<void> blocked = buildRoute(
        kind,
        label: 'blocked',
        popBlocked: true,
      );
      navKey.currentState!.push(blocked);
      await tester.pumpAndSettle();

      await tester.dragFrom(const Offset(5, 300), const Offset(560, 0));
      await tester.pumpAndSettle();

      expect(find.text('blocked'), findsOneWidget);
      expect(navKey.currentState!.canPop(), isTrue);

      navKey.currentState!.pop(); // 清理
      await tester.pumpAndSettle();
    });
  }
}
