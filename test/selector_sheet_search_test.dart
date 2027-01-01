import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/base/ui/glow_sheet.dart';
import 'package:qinglong_app/base/ui/selector_sheet.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    appearanceMode.value = modeCyber;
    await SpUtil.putInt(spThemeStyle, modeCyber);
  });

  group('filterSelectorOptions 纯函数', () {
    test('同时匹配 label 与 subtitle，忽略大小写与多余空白，支持 650+ 模型列表', () {
      final List<SelectorOption<String>> options = <SelectorOption<String>>[
        for (int i = 0; i < 648; i++)
          SelectorOption<String>(
            value: 'vendor/model-$i',
            label: 'vendor/model-$i',
            subtitle: i.isEven ? 'mume' : 'other',
          ),
        const SelectorOption<String>(
          value: 'deepseek-chat',
          label: 'deepseek-chat',
          subtitle: 'DeepSeek 官方',
        ),
        const SelectorOption<String>(
          value: 'claude-3.7-sonnet',
          label: 'claude-3.7-sonnet',
          subtitle: 'Anthropic',
        ),
      ];

      expect(options, hasLength(650));
      expect(filterSelectorOptions(options, ''), hasLength(650));
      expect(filterSelectorOptions(options, '   '), hasLength(650));

      final byLabel = filterSelectorOptions(options, '  CLAUDE-3  ');
      expect(byLabel.map((e) => e.value), <String>['claude-3.7-sonnet']);

      final bySubtitle = filterSelectorOptions(options, 'deepseek');
      expect(bySubtitle.map((e) => e.value), <String>['deepseek-chat']);

      final noHit = filterSelectorOptions(options, 'zz_no_model');
      expect(noHit, isEmpty);
    });
  });

  group('showSelectorSheet 搜索选框', () {
    String? Function()? lastChosenReader;

    const ValueKey<String> searchKey = ValueKey<String>(
      'selector-sheet-search',
    );

    Future<void> setMode(int mode) async {
      await SpUtil.putInt(spThemeStyle, mode);
      appearanceMode.value = mode;
    }

    Future<void> pumpApp(
      WidgetTester tester, {
      required bool enableSearch,
      required List<SelectorOption<String>> options,
      String searchHint = '搜索',
      ValueChanged<String>? onSelectedExternal,
    }) async {
      String? chosen;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) => Center(
                  child: ElevatedButton(
                    onPressed: () => showSelectorSheet<String>(
                      context: context,
                      title: '选择模型（${options.length}）',
                      options: options,
                      selectedValue: null,
                      enableSearch: enableSearch,
                      searchHint: searchHint,
                      onSelected: (String v) {
                        chosen = v;
                        onSelectedExternal?.call(v);
                      },
                    ),
                    child: const Text('打开选择器'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开选择器'));
      for (int i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
      // 把闭包结果挂到 tester 便于断言（见下方包装）
      lastChosenReader = () => chosen;
    }

    Future<void> closeIfOpen(WidgetTester tester) async {
      if (find.text('打开选择器').evaluate().isEmpty) {
        final Finder closeBtn = find.byIcon(
          CupertinoIcons.xmark_circle_fill,
          skipOffstage: false,
        );
        if (closeBtn.evaluate().isNotEmpty) {
          await tester.tap(closeBtn.first);
          for (int i = 0; i < 90; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
      }
      tester.view.resetViewInsets();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }

    testWidgets('enableSearch 默认 false 时短列表不渲染搜索框，保持原交互', (tester) async {
      const List<SelectorOption<String>> shortOptions =
          <SelectorOption<String>>[
            SelectorOption<String>(value: 'a', label: '协议 A'),
            SelectorOption<String>(value: 'b', label: '协议 B'),
          ];
      await pumpApp(tester, enableSearch: false, options: shortOptions);
      expect(find.byKey(searchKey, skipOffstage: false), findsNothing);
      expect(find.text('协议 A'), findsOneWidget);
      expect(find.text('协议 B'), findsOneWidget);
      await closeIfOpen(tester);
    });

    testWidgets('650 模型：搜索框默认不抢焦点、列表懒加载、按 label/subtitle 过滤、计数、空态、清除与选中回填', (
      tester,
    ) async {
      final List<SelectorOption<String>> models = <SelectorOption<String>>[
        for (int i = 0; i < 648; i++)
          SelectorOption<String>(
            value: 'vendor/m-$i',
            label: 'vendor/m-$i',
            subtitle: 'other',
          ),
        const SelectorOption<String>(
          value: 'deepseek-v3-pro',
          label: 'deepseek-v3-pro',
          subtitle: 'Mume 聚合',
        ),
        const SelectorOption<String>(
          value: 'claude-3.7-sonnet',
          label: 'claude-3.7-sonnet',
          subtitle: 'Anthropic',
        ),
      ];
      await pumpApp(
        tester,
        enableSearch: true,
        options: models,
        searchHint: '搜索模型名称 / 归属',
      );

      final Finder searchField = find.byKey(searchKey, skipOffstage: false);
      expect(searchField, findsOneWidget);
      expect(find.text('选择模型（650）'), findsOneWidget);
      expect(find.text('搜索模型名称 / 归属'), findsOneWidget);

      // 默认不自动弹键盘抢焦点
      expect(tester.testTextInput.hasAnyClients, isFalse);

      // 650 项是 ListView.builder 懒加载，不会一次性 inflate 全部行
      final int builtRows = find
          .byWidgetPredicate(
            (Widget w) => w is Text && (w.data ?? '').startsWith('vendor/m-'),
            skipOffstage: false,
          )
          .evaluate()
          .length;
      expect(builtRows, greaterThan(0));
      expect(builtRows, lessThan(80), reason: '650 项不应一次性全部实例化，实际 $builtRows');

      // 1) 按 label 过滤 + 计数提示
      await tester.enterText(searchField, 'claude');
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('claude-3.7-sonnet'), findsOneWidget);
      expect(find.text('deepseek-v3-pro'), findsNothing);
      expect(find.text('共 650 项，匹配 1 项'), findsOneWidget);

      // 2) 忽略大小写与多余空格
      await tester.enterText(searchField, '  CLAUDE-3  ');
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('claude-3.7-sonnet'), findsOneWidget);

      // 3) 按副标题（归属方）匹配
      await tester.enterText(searchField, 'mume');
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('deepseek-v3-pro'), findsOneWidget);
      expect(find.text('claude-3.7-sonnet'), findsNothing);

      // 4) 空结果态与清除按钮
      await tester.enterText(searchField, 'zzz_not_found');
      await tester.pump(const Duration(milliseconds: 50));
      final Finder emptyText = find.text('未找到匹配结果');
      expect(emptyText, findsOneWidget);
      expect(
        tester.widget<Text>(emptyText).style?.color,
        isNotNull,
        reason: '空态提示必须有显式主题色，避免深色弹窗看不清',
      );
      await tester.tap(
        find.byKey(
          const ValueKey<String>('selector-sheet-search-clear'),
          skipOffstage: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(emptyText, findsNothing);
      expect(find.textContaining('匹配 '), findsNothing);
      expect(tester.widget<TextField>(searchField).controller?.text, '');

      // 5) 搜索后选中回填并正常关闭弹窗
      await tester.enterText(searchField, 'deepseek');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('deepseek-v3-pro'));
      for (int i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(lastChosenReader?.call(), 'deepseek-v3-pro');
      expect(find.text('打开选择器'), findsOneWidget);
      await closeIfOpen(tester);
    });

    testWidgets('键盘弹起时弹窗避让到键盘上方、列表高度收紧且无溢出，输入框不丢焦点', (tester) async {
      final List<SelectorOption<String>> models = <SelectorOption<String>>[
        for (int i = 0; i < 620; i++)
          SelectorOption<String>(value: 'model-$i', label: 'model-$i'),
      ];
      await pumpApp(tester, enableSearch: true, options: models);

      final Finder searchField = find.byKey(searchKey, skipOffstage: false);
      await tester.tap(searchField);
      await tester.pump();
      await tester.enterText(searchField, 'model-61');
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.testTextInput.hasAnyClients, isTrue);

      final double beforeBottom = tester
          .getBottomLeft(find.byType(GlowSheetContainer))
          .dy;

      // 模拟键盘弹起（底部 inset 260 逻辑像素）
      final double dpr = tester.view.devicePixelRatio;
      tester.view.viewInsets = FakeViewPadding(bottom: 260 * dpr);
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(
        tester.takeException(),
        isNull,
        reason: '键盘顶起后不应出现 RenderFlex overflow',
      );
      final double screenH =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final double sheetBottom = tester
          .getBottomLeft(find.byType(GlowSheetContainer))
          .dy;
      expect(
        sheetBottom,
        lessThanOrEqualTo(screenH - 260 + 1.0),
        reason:
            '弹窗底边应在键盘顶边之上（弹窗前 $beforeBottom → 弹窗后 $sheetBottom，屏高 $screenH）',
      );
      expect(
        beforeBottom - sheetBottom,
        greaterThan(200),
        reason: '弹窗应被真实键盘高度顶起（弹窗前 $beforeBottom → 弹窗后 $sheetBottom）',
      );
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(
        tester.widget<TextField>(searchField).controller?.text,
        'model-61',
        reason: '键盘动画期间 TextField 状态不应被销毁重置',
      );
      await closeIfOpen(tester);
    });

    testWidgets('浅色与壁纸外观下搜索选框配色令牌正常、可正常选择关闭', (tester) async {
      const List<SelectorOption<String>> items = <SelectorOption<String>>[
        SelectorOption<String>(value: 'glm-4', label: 'glm-4', subtitle: '智谱'),
        SelectorOption<String>(value: 'mimo', label: 'mimo', subtitle: '小米'),
      ];
      for (final int mode in <int>[modeLight, modeWallpaper]) {
        await setMode(mode);
        await pumpApp(tester, enableSearch: true, options: items);
        expect(find.byKey(searchKey, skipOffstage: false), findsOneWidget);
        await tester.enterText(
          find.byKey(searchKey, skipOffstage: false),
          '小米',
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('mimo'), findsOneWidget);
        await tester.tap(find.text('mimo'));
        for (int i = 0; i < 90; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(lastChosenReader?.call(), 'mimo');
        await closeIfOpen(tester);
      }
      await setMode(modeCyber);
    });
  });
}
