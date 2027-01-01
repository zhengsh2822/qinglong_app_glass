import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/base/ui/container_page_route.dart';
import 'package:qinglong_app/base/ui/container_reveal.dart';
import 'package:qinglong_app/base/ui/container_transform_route.dart';
import 'package:qinglong_app/base/ui/route_page_backdrop.dart';
import 'package:qinglong_app/base/ui/wallpaper_page_route.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 二级页的整页背景按「当前外观」取：在二级页上切换外观时路由不换类，
/// 背景要自己跟着变（否则壁纸模式下页面底色透明，下层页面会透出来）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 主题版页面底色（不透明） / 壁纸模式页面底色（透明）
  const Color darkBg = Color(0xFF000000);
  const Color clearBg = Color(0x00000000);

  // SpUtil 是单例：setMockInitialValues 换掉的是平台存储，单例手里还攥着旧的实例，
  // 所以先清空、再通过同一个实例写进去
  Future<void> setPrefs(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    for (final MapEntry<String, Object> e in values.entries) {
      final Object v = e.value;
      if (v is bool) {
        await SpUtil.putBool(e.key, v);
      } else if (v is double) {
        await SpUtil.putDouble(e.key, v);
      }
    }
  }

  /// 模拟主框架：主题页面底色跟着外观走（壁纸模式透明，其它外观不透明）
  Widget app(GlobalKey<NavigatorState> navigator, {required bool wallpaper}) {
    return MaterialApp(
      navigatorKey: navigator,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: wallpaper ? clearBg : darkBg,
      ),
      home: const Scaffold(
        key: Key('lower'),
        body: Center(child: Text('下层页面')),
      ),
    );
  }

  Widget page(BuildContext _) => const Scaffold(
    key: Key('upper'),
    body: Center(child: Text('二级页')),
  );

  /// 外观序号 + 主框架主题一起切过去（模拟 ThemeViewModel 切换外观）
  Future<void> switchTo(
    WidgetTester tester,
    GlobalKey<NavigatorState> navigator, {
    required bool wallpaper,
  }) async {
    appearanceMode.value = wallpaper ? modeWallpaper : modeCyber;
    await tester.pumpWidget(app(navigator, wallpaper: wallpaper));
    await tester.pumpAndSettle();
  }

  Finder wallpaperLayerUnder(Type host) => find.descendant(
    of: find.byType(host),
    matching: find.byType(WallpaperBackground),
  );

  /// 背景层里「主题页面底色」那一块（壁纸层内部也有半透明的 ColoredBox，按颜色区分）
  Finder solidBackdrop(Color colour) => find.descendant(
    of: find.byType(RoutePageBackdrop),
    matching: find.byWidgetPredicate(
      (Widget w) => w is ColoredBox && w.color == colour,
    ),
  );

  group('经典右侧滑入（整页背景 = RoutePageBackdrop）', () {
    for (final (String name, PageRoute<void> Function() route) in [
      ('主题版路由', () => ContainerPageRoute<void>(builder: page)),
      ('壁纸版路由', () => WallpaperPageRoute<void>(builder: page)),
    ]) {
      testWidgets('$name：其它外观推入，切到壁纸模式后垫上壁纸层', (tester) async {
        await setPrefs({spClassicPageTransition: true});
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        appearanceMode.value = modeCyber;
        await tester.pumpWidget(app(navigator, wallpaper: false));
        unawaited(navigator.currentState!.push(route()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('upper')), findsOneWidget);
        expect(wallpaperLayerUnder(RoutePageBackdrop), findsNothing);
        expect(solidBackdrop(darkBg), findsOneWidget);

        await switchTo(tester, navigator, wallpaper: true);

        expect(wallpaperLayerUnder(RoutePageBackdrop), findsOneWidget);
        expect(solidBackdrop(darkBg), findsNothing);
      });

      testWidgets('$name：壁纸模式推入，关掉壁纸模式后换成主题页面底色', (tester) async {
        await setPrefs({spClassicPageTransition: true});
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        appearanceMode.value = modeWallpaper;
        await tester.pumpWidget(app(navigator, wallpaper: true));
        unawaited(navigator.currentState!.push(route()));
        await tester.pumpAndSettle();

        expect(wallpaperLayerUnder(RoutePageBackdrop), findsOneWidget);

        await switchTo(tester, navigator, wallpaper: false);

        expect(wallpaperLayerUnder(RoutePageBackdrop), findsNothing);
        expect(solidBackdrop(darkBg), findsOneWidget);
      });
    }
  });

  group('容器展开（整页背景在 ContainerReveal 里）', () {
    for (final (String name, PageRoute<void> Function() route) in [
      ('主题版路由', () => ContainerPageRoute<void>(builder: page)),
      ('壁纸版路由', () => WallpaperPageRoute<void>(builder: page)),
    ]) {
      testWidgets('$name：其它外观推入，切到壁纸模式后容器里垫上壁纸层', (tester) async {
        await setPrefs({spClassicPageTransition: false});
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        appearanceMode.value = modeCyber;
        await tester.pumpWidget(app(navigator, wallpaper: false));
        unawaited(navigator.currentState!.push(route()));
        await tester.pumpAndSettle();

        expect(find.byType(ContainerReveal), findsOneWidget);
        expect(wallpaperLayerUnder(ContainerReveal), findsNothing);

        await switchTo(tester, navigator, wallpaper: true);

        expect(wallpaperLayerUnder(ContainerReveal), findsOneWidget);
        expect(
          tester
              .widget<ContainerReveal>(find.byType(ContainerReveal))
              .pageBackground,
          clearBg,
        );
      });

      testWidgets('$name：壁纸模式推入，关掉壁纸模式后容器里不再垫壁纸层', (tester) async {
        await setPrefs({spClassicPageTransition: false});
        final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
        appearanceMode.value = modeWallpaper;
        await tester.pumpWidget(app(navigator, wallpaper: true));
        unawaited(navigator.currentState!.push(route()));
        await tester.pumpAndSettle();

        expect(wallpaperLayerUnder(ContainerReveal), findsOneWidget);

        await switchTo(tester, navigator, wallpaper: false);

        expect(wallpaperLayerUnder(ContainerReveal), findsNothing);
        expect(
          tester
              .widget<ContainerReveal>(find.byType(ContainerReveal))
              .pageBackground,
          darkBg,
        );
      });
    }
  });

  group('容器材质（描边 / 结霜）按当前外观取', () {
    Future<({Color stroke, double frostSigma})> material(
      WidgetTester tester, {
      required Color pageBackground,
      Color? sourceBorderColor,
      double sourceBlurSigma = 0,
    }) async {
      late ({Color stroke, double frostSigma}) result;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: pageBackground,
          ),
          home: Builder(
            builder: (BuildContext context) {
              result = routeContainerMaterial(
                context,
                sourceBorderColor: sourceBorderColor,
                sourceBlurSigma: sourceBlurSigma,
              );
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    testWidgets('赛博：青色描边、结霜 10', (tester) async {
      await setPrefs({});
      appearanceMode.value = modeCyber;
      final m = await material(tester, pageBackground: darkBg);
      expect(m.stroke, CyberColors.cyan.withValues(alpha: 0.2));
      expect(m.frostSigma, 10);
    });

    testWidgets('浅色：白色描边、结霜 10', (tester) async {
      await setPrefs({});
      appearanceMode.value = modeLight;
      final m = await material(tester, pageBackground: const Color(0xFFF7F7F7));
      expect(m.stroke, Colors.white);
      expect(m.frostSigma, 10);
    });

    testWidgets('壁纸模式：不描边、结霜固定默认 4（忽略旧模糊滑块 SP）', (tester) async {
      await setPrefs({spCardBlurSigma: 14.0});
      appearanceMode.value = modeWallpaper;
      final m = await material(tester, pageBackground: clearBg);
      expect(m.stroke, Colors.transparent);
      expect(m.frostSigma, 4.0);
    });

    testWidgets('壁纸模式：路由自己给了模糊值就用它的', (tester) async {
      await setPrefs({spCardBlurSigma: 14.0});
      appearanceMode.value = modeWallpaper;
      final m = await material(
        tester,
        pageBackground: clearBg,
        sourceBlurSigma: 8,
      );
      expect(m.frostSigma, 8);
    });
  });

  group('账号页容器（followAppearance）', () {
    ContainerTransformRoute accountRoute({required bool follow}) {
      return ContainerTransformRoute(
        sourceRect: const Rect.fromLTWH(40, 300, 400, 120),
        followAppearance: follow,
        pageBuilder: (BuildContext context, Animation<double> _) =>
            const Scaffold(
              key: Key('upper'),
              body: Center(child: Text('账号页')),
            ),
      );
    }

    ContainerReveal reveal(WidgetTester tester) =>
        tester.widget<ContainerReveal>(find.byType(ContainerReveal));

    testWidgets('其它外观推入，切到壁纸模式：垫上壁纸层，底色换成壁纸版的收回底色', (tester) async {
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      appearanceMode.value = modeCyber;
      await tester.pumpWidget(app(navigator, wallpaper: false));
      unawaited(navigator.currentState!.push(accountRoute(follow: true)));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('upper')), findsOneWidget);
      expect(wallpaperLayerUnder(ContainerReveal), findsNothing);
      expect(reveal(tester).pageBackground, darkBg);

      await switchTo(tester, navigator, wallpaper: true);

      expect(wallpaperLayerUnder(ContainerReveal), findsOneWidget);
      expect(reveal(tester).pageBackground, const Color(0xFF080A0D));
    });

    testWidgets('壁纸模式推入，关掉壁纸模式：不再垫壁纸层，底色换回主题页面底色', (tester) async {
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      appearanceMode.value = modeWallpaper;
      await tester.pumpWidget(app(navigator, wallpaper: true));
      unawaited(navigator.currentState!.push(accountRoute(follow: true)));
      await tester.pumpAndSettle();

      expect(wallpaperLayerUnder(ContainerReveal), findsOneWidget);

      await switchTo(tester, navigator, wallpaper: false);

      expect(wallpaperLayerUnder(ContainerReveal), findsNothing);
      expect(reveal(tester).pageBackground, darkBg);
    });

    testWidgets('没开 followAppearance 的路由保持推入时给的背景', (tester) async {
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      appearanceMode.value = modeCyber;
      await tester.pumpWidget(app(navigator, wallpaper: false));
      unawaited(navigator.currentState!.push(accountRoute(follow: false)));
      await tester.pumpAndSettle();

      await switchTo(tester, navigator, wallpaper: true);

      expect(wallpaperLayerUnder(ContainerReveal), findsNothing);
      expect(reveal(tester).pageBackground, const Color(0xFF080808));
    });
  });
}
