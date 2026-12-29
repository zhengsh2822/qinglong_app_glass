import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber;
import 'package:qinglong_app/base/ui/account_page_transition.dart';
import 'package:qinglong_app/base/ui/container_reveal.dart';
import 'package:qinglong_app/base/ui/route_page_backdrop.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 账号流程统一转场入口（pushAccountFlowRoute / pushAccountPageFromTitle）：
/// 经典开关开启走右侧滑入（appPageRoute 经典分支）、源区域不隐藏；
/// 经典开关关闭走共享容器展开、动画结束后回调恢复源区域。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> setPrefs(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    for (final MapEntry<String, Object> e in values.entries) {
      final Object v = e.value;
      if (v is bool) {
        await SpUtil.putBool(e.key, v);
      } else if (v is int) {
        await SpUtil.putInt(e.key, v);
      }
    }
  }

  Widget app(GlobalKey<NavigatorState> navigator) {
    return MaterialApp(
      navigatorKey: navigator,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF000000),
      ),
      home: Scaffold(
        body: Center(
          child: Container(
            key: const Key('source-box'),
            width: 120,
            height: 48,
            color: const Color(0xFF222222),
            child: const Text('源区域'),
          ),
        ),
      ),
    );
  }

  Widget dummyPageBuilder(BuildContext context, Animation<double>? animation) {
    return Scaffold(
      key: const Key('account-page'),
      body: Text(animation == null ? 'null-anim' : 'with-anim'),
    );
  }

  tearDown(() {
    appearanceMode.value = modeCyber;
  });

  group('pushAccountFlowRoute 跟随经典页面转场开关', () {
    for (final (String label, bool isWallpaper) in [
      ('非壁纸外观', false),
      ('壁纸外观', true),
    ]) {
      testWidgets('$label：经典开启时走右侧滑入、不传容器动画、不隐藏源区域', (tester) async {
        await setPrefs(<String, Object>{spClassicPageTransition: true});
        appearanceMode.value = isWallpaper ? modeWallpaper : modeCyber;
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(app(navigator));

        int startCount = 0;
        int endCount = 0;
        unawaited(
          pushAccountFlowRoute(
            context: navigator.currentContext!,
            sourceRect: const Rect.fromLTWH(40, 60, 120, 48),
            sourceChild: const Text('幽灵源'),
            pageBuilder: dummyPageBuilder,
            onContainerStart: () => startCount++,
            onContainerEnd: () => endCount++,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('null-anim'), findsOneWidget);
        expect(find.text('with-anim'), findsNothing);
        expect(find.byType(ContainerReveal), findsNothing);
        expect(
          find.ancestor(
            of: find.byKey(const Key('account-page')),
            matching: find.byType(SlideTransition),
          ),
          findsOneWidget,
        );
        // 经典推入后整页垫了 RoutePageBackdrop 背景层
        expect(find.byType(RoutePageBackdrop), findsOneWidget);
        // 源卡片回调不触发隐藏，源区域仍保持挂载可见（未被 Offstage 隐藏）
        expect(startCount, 0);
        expect(endCount, 0);
        expect(
          find.byKey(const Key('source-box'), skipOffstage: false),
          findsOneWidget,
        );
      });

      testWidgets('$label：经典关闭时走共享容器展开、传路由动画、回调管理源区域显隐', (tester) async {
        await setPrefs(<String, Object>{spClassicPageTransition: false});
        appearanceMode.value = isWallpaper ? modeWallpaper : modeCyber;
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(app(navigator));

        int startCount = 0;
        int endCount = 0;
        unawaited(
          pushAccountFlowRoute(
            context: navigator.currentContext!,
            sourceRect: const Rect.fromLTWH(40, 60, 120, 48),
            sourceChild: const Text('幽灵源'),
            pageBuilder: dummyPageBuilder,
            onContainerStart: () => startCount++,
            onContainerEnd: () => endCount++,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('with-anim'), findsOneWidget);
        expect(find.byType(ContainerReveal), findsOneWidget);
        expect(find.byType(RoutePageBackdrop), findsNothing);
        expect(startCount, 1);
        expect(endCount, 0);

        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        expect(endCount, 1);
      });
    }

    testWidgets('经典开启且布局未完成 sourceRect 为 null：仍走经典滑入而不是零时长硬切', (tester) async {
      await setPrefs(<String, Object>{spClassicPageTransition: true});
      appearanceMode.value = modeCyber;
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(app(navigator));

      int startCount = 0;
      unawaited(
        pushAccountFlowRoute(
          context: navigator.currentContext!,
          pageBuilder: dummyPageBuilder,
          onContainerStart: () => startCount++,
        ),
      );
      // 只推进一小段：如果是零时长硬切这里已经到位，正常经典滑入则仍在途中
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      expect(
        find.ancestor(
          of: find.byKey(const Key('account-page'), skipOffstage: false),
          matching: find.byType(SlideTransition),
        ),
        findsOneWidget,
      );
      expect(find.byType(ContainerReveal), findsNothing);
      expect(startCount, 0);

      await tester.pumpAndSettle();
      expect(find.text('null-anim'), findsOneWidget);
    });

    testWidgets('经典关闭且 sourceRect 为 null：走通用容器回退而非零时长硬切', (tester) async {
      await setPrefs(<String, Object>{spClassicPageTransition: false});
      appearanceMode.value = modeCyber;
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(app(navigator));

      unawaited(
        pushAccountFlowRoute(
          context: navigator.currentContext!,
          pageBuilder: dummyPageBuilder,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      expect(find.byType(ContainerReveal, skipOffstage: false), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('null-anim'), findsOneWidget);
    });
  });
}
