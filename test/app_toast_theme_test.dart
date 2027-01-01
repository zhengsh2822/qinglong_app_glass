import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_toast.dart';
import 'package:qinglong_app/base/ui/glow_sheet.dart';
import 'package:qinglong_app/base/ui/agent_toast.dart';
import 'package:qinglong_app/main.dart' as app_main;
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initAppearance(int mode) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, mode);
    appearanceMode.value = mode;
  }

  tearDown(() {
    AppToast.hide();
  });

  testWidgets('AppToast 用底部弹窗同款 GlowSheetContainer 卡片外壳，文字跟随主题，位置在底部 84 不居中', (tester) async {
    for (final int mode in <int>[modeLight, modeCyber]) {
      await initAppearance(mode);
      app_main.navigatorState = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            navigatorKey: app_main.navigatorState,
            home: const Scaffold(body: Text('host')),
          ),
        ),
      );
      await tester.pump();

      final element = tester.element(find.text('host'));
      final container = ProviderScope.containerOf(element, listen: false);
      final theme = container.read(themeProvider);

      '高光卡片提示测试'.toast();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(AppToast.isShowing, isTrue);
      final Finder cardFinder = find.byKey(const Key('app-toast-capsule'));
      expect(cardFinder, findsOneWidget);
      expect(tester.widget(cardFinder), isA<GlowSheetContainer>());

      final Text msg = tester.widget<Text>(find.text('高光卡片提示测试'));
      expect(msg.style?.color, theme.themeColor.titleColor());

      // 位置断言：底部 bottom: 84，绝不在屏幕居中
      final Rect cardRect = tester.getRect(cardFinder);
      final Size screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        cardRect.bottom,
        closeTo(screen.height - AppToast.kAppToastBottom, 0.5),
      );
      expect(cardRect.center.dy, greaterThan(screen.height * 0.6));

      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 200));
      expect(AppToast.isShowing, isFalse);
      expect(find.text('高光卡片提示测试'), findsNothing);
    }
  });

  testWidgets('浅色外观下卡片背景为底部弹层浅色 #F7F7F7', (tester) async {
    await initAppearance(modeLight);
    app_main.navigatorState = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          navigatorKey: app_main.navigatorState,
          home: const Scaffold(body: Text('host')),
        ),
      ),
    );
    await tester.pump();
    '浅色卡片底色'.toast();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final Container box = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(const Key('app-toast-capsule')),
            matching: find.byType(Container),
          )
          .first,
    );
    final ShapeDecoration deco = box.decoration! as ShapeDecoration;
    expect(deco.color, const Color(0xFFF7F7F7));

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 200));
    expect(AppToast.isShowing, isFalse);
  });

  testWidgets('两套 toast 收口到同一单例：AgentToast 委托 AppToast，新提示替换旧提示不叠层', (tester) async {
    await initAppearance(modeCyber);
    final key = GlobalKey<NavigatorState>();
    app_main.navigatorState = key;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          navigatorKey: key,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AgentToast.show(context, '第一条 Agent 提示'),
                child: const Text('fire'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('fire'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(AgentToast.isShowing, isTrue);
    expect(find.text('第一条 Agent 提示'), findsOneWidget);

    '第二条普通 toast'.toast();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('app-toast-capsule')), findsOneWidget);
    expect(find.text('第一条 Agent 提示'), findsNothing);
    expect(find.text('第二条普通 toast'), findsOneWidget);

    AgentToast.hide();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 200));
    expect(AppToast.isShowing, isFalse);
  });

  testWidgets('无根 Navigator Overlay 时安全回退原生底部 Toast，不抛异常', (tester) async {
    await initAppearance(modeLight);
    app_main.navigatorState = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => '回退原生测试'.toast(),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(AppToast.isShowing, isFalse, reason: '无根 Overlay 时不应挂自绘卡片');
  });
}
