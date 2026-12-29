import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/agent/agent_config.dart';
import 'package:qinglong_app/agent/agent_session_store.dart';
import 'package:qinglong_app/agent/agent_page.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String backendLabel = 'App 内置';
  final String sessionKey = AgentSessionStore.keyFor(backendLabel, 0, host: '');

  Finder entryTextFinder(String needle) => find.byWidgetPredicate(
    (Widget w) =>
        w is CopyableSelectableText && (w.data ?? '').contains(needle),
    skipOffstage: false,
  );

  Future<void> initEnv(int mode) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, mode);
    await SpUtil.putString('agent_backend_v1', 'builtin');
    await SpUtil.putString('agent_scopes_v1', 'crons:read');
    appearanceMode.value = mode;
    AgentConfigStore.clearSecretCache();

    final List<Map<String, dynamic>> entries = <Map<String, dynamic>>[
      for (int i = 0; i < 10; i++)
        <String, dynamic>{
          'fromUser': i.isOdd,
          'text': '第$i条测试消息：用于验证输入框悬浮遮挡与列表穿透行为，保证有足够文本高度。',
          'isError': false,
          'candidates': <dynamic>[],
        },
    ];
    await AgentSessionStore.appendEntries(sessionKey, entries, atIndex: 0);
  }

  Future<void> pumpAgent(WidgetTester tester, int mode) async {
    await initEnv(mode);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: mode == modeLight ? ThemeData.light() : ThemeData.dark(),
          home: const AgentPage(),
        ),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tearDownPage(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  }

  Finder composerFinder() =>
      find.byKey(const ValueKey<String>('agent-composer'), skipOffstage: false);

  group('AI 助手悬浮输入框背景与列表穿透', () {
    testWidgets('壁纸深色模式：背景 alpha=1 纯色无渐变层，列表底边进入输入框内部且首屏最新消息不被遮', (
      tester,
    ) async {
      await pumpAgent(tester, modeWallpaper);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);

      final Container box = tester.widget<Container>(composerFinder());
      final ShapeDecoration deco = box.decoration! as ShapeDecoration;
      expect(deco.color, isNotNull);
      expect(deco.color!.a, 1.0, reason: '输入框背景必须为完全不透明实色');
      expect(deco.color, CyberColors.cardBg);
      expect(box.foregroundDecoration, isNull, reason: '不应再有顶部渐变层造成色差');

      final Rect composerRect = tester.getRect(composerFinder());
      final Rect listRect = tester.getRect(find.byType(ListView));
      expect(listRect.bottom, greaterThan(composerRect.top + 20));
      // 列表视口底边高于底部圆角曲线区（不在胶囊圆角外漏出卡片竖边）
      expect(listRect.bottom, lessThan(composerRect.bottom - 15));

      final Finder latest = entryTextFinder('第9条测试消息');
      expect(latest, findsOneWidget);
      // 最新一条会话气泡整张卡片（Container）的视觉下边框必须完整露在输入框上方
      final Finder bubbleContainer = find
          .ancestor(of: latest, matching: find.byType(Container))
          .first;
      final Rect cardOuter = tester.getRect(bubbleContainer);
      final double cardVisualBottom =
          cardOuter.bottom - 5; // 去掉 Container 的 5px bottom margin
      expect(
        cardVisualBottom,
        lessThanOrEqualTo(composerRect.top - 8),
        reason: '停底部时最新会话卡片整体必须完整露在输入框上方并留有间隙',
      );

      final TextField tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.minLines, 1);
      expect(tf.maxLines, 4);
      expect(tf.textInputAction, TextInputAction.send);
      expect(tf.decoration?.hintText, '说点什么，如：今天运行哪些任务？');
      expect(tf.decoration?.filled, false);

      await tearDownPage(tester);
    });

    testWidgets('向上翻看历史时消息会进入输入框背后区域（被实色遮住而非挡在外面）', (tester) async {
      await pumpAgent(tester, modeCyber);
      final Rect composerRect = tester.getRect(composerFinder());
      final Rect listRect = tester.getRect(find.byType(ListView));
      // 列表视口底边在输入框内部（输入框下沿之上），不在输入框上方提前截断
      expect(listRect.bottom, lessThan(composerRect.bottom));
      expect(listRect.bottom, greaterThan(composerRect.top));

      final ScrollableState scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final ScrollPosition pos = scrollable.position;
      expect(pos.maxScrollExtent, greaterThan(0));

      bool anyBubbleUnderComposer() {
        final Iterable<Element> els = find
            .byType(CopyableSelectableText, skipOffstage: false)
            .evaluate();
        for (final Element el in els) {
          final RenderBox box = el.renderObject! as RenderBox;
          if (!box.attached) continue;
          final Rect r = box.localToGlobal(Offset.zero) & box.size;
          if (r.top < composerRect.bottom && r.bottom > composerRect.top) {
            return true;
          }
        }
        return false;
      }

      bool sawOverlap = false;
      for (int step = 0; step <= 12; step++) {
        pos.jumpTo(pos.maxScrollExtent * (step / 12.0));
        await tester.pump(const Duration(milliseconds: 32));
        if (anyBubbleUnderComposer()) {
          sawOverlap = true;
          break;
        }
      }
      expect(sawOverlap, isTrue, reason: '滚动过程中必须有消息气泡渲染在输入框背后覆盖区域');
      await tearDownPage(tester);
    });

    testWidgets('浅色主题：输入框背景为纯白不透明实色', (tester) async {
      await pumpAgent(tester, modeLight);
      final Container box = tester.widget<Container>(composerFinder());
      final ShapeDecoration deco = box.decoration! as ShapeDecoration;
      expect(deco.color, Colors.white);
      expect(deco.color!.a, 1.0);
      expect(box.foregroundDecoration, isNull);
      await tearDownPage(tester);
    });

    testWidgets('输入文字交互正常', (tester) async {
      await pumpAgent(tester, modeCyber);
      await tester.enterText(find.byType(TextField), '你好，帮我查一下任务');
      expect(find.text('你好，帮我查一下任务'), findsOneWidget);
      await tearDownPage(tester);
    });
  });
}
