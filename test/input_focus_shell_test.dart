import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber;
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/focus_node_binding.dart';
import 'package:qinglong_app/base/ui/glass_input_focus_shell.dart';
import 'package:qinglong_app/base/ui/glass_text_field.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/base/ui/selection_follow_text_field.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initSp(int themeMode) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      spThemeStyle: themeMode,
    });
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, themeMode);
    appearanceMode.value = themeMode;
  }

  tearDown(() {
    appearanceMode.value = modeCyber;
  });

  BorderSide sideOfShell(WidgetTester tester, Finder shellFinder) {
    final container = tester.widget<Container>(
      find.descendant(of: shellFinder, matching: find.byType(Container)).first,
    );
    final deco = container.decoration as ShapeDecoration;
    return (deco.shape as OutlinedBorder).side;
  }

  test('FocusNodeBinding 外部为 null 时稳定复用同一个内部节点', () {
    final FocusNodeBinding binding = FocusNodeBinding(() {});
    final FocusNode internal = binding.nodeFor(null);
    expect(identical(binding.nodeFor(null), internal), isTrue);

    final FocusNode external = FocusNode();
    expect(identical(binding.nodeFor(external), external), isTrue);
    // 外部再切回 null 仍回到原内部节点，不反复新建
    expect(identical(binding.nodeFor(null), internal), isTrue);

    binding.dispose();
    external.dispose();
  });

  group('壁纸模式输入框焦点外壳', () {
    testWidgets('SelectionFollowTextField（内部 focusNode）聚焦与名称同款高亮', (
      tester,
    ) async {
      await initSp(modeWallpaper);
      final TextEditingController nameCtrl = TextEditingController();
      final TextEditingController valueCtrl = TextEditingController();

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Column(
                children: [
                  GlassTextField(controller: nameCtrl, hintText: '名称'),
                  SelectionFollowTextField(
                    controller: valueCtrl,
                    decoration: const InputDecoration(hintText: '值'),
                    maxLines: 4,
                    minLines: 1,
                    showDebugBadge: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final Finder valueShell = find.descendant(
        of: find.byType(SelectionFollowTextField),
        matching: find.byType(GlassInputFocusShell),
      );
      final Finder nameShell = find.descendant(
        of: find.byType(GlassTextField),
        matching: find.byType(GlassInputFocusShell),
      );
      expect(valueShell, findsOneWidget);
      expect(nameShell, findsOneWidget);

      // 初始未聚焦：普通描边
      expect(sideOfShell(tester, valueShell).width, 0.0, reason: '新 UI 平时无描边');

      // 聚焦值框（内部 focusNode）：外框变为与名称一致的高亮
      final TextField valueTextField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(SelectionFollowTextField),
          matching: find.byType(TextField),
        ),
      );
      valueTextField.focusNode!.requestFocus();
      await tester.pump(const Duration(milliseconds: 100));

      final BorderSide focusedSide = sideOfShell(tester, valueShell);
      expect(focusedSide.width, 1.0);
      expect(focusedSide.color, isNot(CyberColors.borderGlow));

      // 切到名称聚焦：值恢复普通态，名称亮起，两者非聚焦态一致
      final TextField nameTextField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(GlassTextField),
          matching: find.byType(TextField),
        ),
      );
      nameTextField.focusNode!.requestFocus();
      await tester.pump(const Duration(milliseconds: 100));

      expect(sideOfShell(tester, valueShell).width, 0.0, reason: '切走焦点后恢复无描边');
      expect(sideOfShell(tester, nameShell).width, 1.0);
      expect(sideOfShell(tester, nameShell).color, focusedSide.color);

      nameTextField.focusNode!.unfocus();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpWidget(const SizedBox.shrink());
      nameCtrl.dispose();
      valueCtrl.dispose();
    });

    testWidgets('SelectionFollowTextField（外部 focusNode）换绑到内部节点后旧节点不再驱动描边', (
      tester,
    ) async {
      await initSp(modeWallpaper);
      final TextEditingController ctrl = TextEditingController();
      final FocusNode extNode = FocusNode();

      Widget host(FocusNode? node) => ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: SelectionFollowTextField(
              controller: ctrl,
              focusNode: node,
              maxLines: 4,
              minLines: 1,
              showDebugBadge: false,
            ),
          ),
        ),
      );

      await tester.pumpWidget(host(extNode));
      await tester.pump(const Duration(milliseconds: 50));

      final Finder valueShell = find.descendant(
        of: find.byType(SelectionFollowTextField),
        matching: find.byType(GlassInputFocusShell),
      );

      extNode.requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      expect(sideOfShell(tester, valueShell).width, 1.0);

      // 外部 focusNode 切为 null（改用内部节点）：旧外部节点再聚焦不应再改变描边
      await tester.pumpWidget(host(null));
      await tester.pump(const Duration(milliseconds: 100));
      extNode.unfocus();
      await tester.pump(const Duration(milliseconds: 50));
      extNode.requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      expect(sideOfShell(tester, valueShell).width, 0.0);

      final TextField inner = tester.widget<TextField>(find.byType(TextField));
      inner.focusNode!.requestFocus();
      await tester.pump(const Duration(milliseconds: 100));
      expect(sideOfShell(tester, valueShell).width, 1.0);

      inner.focusNode!.unfocus();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpWidget(const SizedBox.shrink());
      extNode.dispose();
      ctrl.dispose();
    });

    testWidgets('纯色卡模式下卡内与页面直接输入框都切换为纯色样式（不渲染 prism 壳），切换开关实时生效', (
      tester,
    ) async {
      await initSp(modeWallpaper);
      await SpUtil.putBool(spCardGlassEnabled, true); // 初始液态玻璃卡
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final TextEditingController ctrl1 = TextEditingController();
      final TextEditingController ctrl2 = TextEditingController();
      addTearDown(() {
        ctrl1.dispose();
        ctrl2.dispose();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Column(
                children: [
                  // 直接放在页面背景上（不在 PrismSurfaceScope 内）
                  GlassTextField(controller: ctrl1, hintText: '独立'),
                  // 放在卡片内
                  PrismLiquidCardShell(
                    child: SelectionFollowTextField(
                      controller: ctrl2,
                      maxLines: 1,
                      showDebugBadge: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      // 液态玻璃卡 + 独立输入框：保留一层 prism；卡内：纯色
      expect(
        find.descendant(
          of: find.byType(GlassTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SelectionFollowTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsNothing,
      );

      // 开启「纯色卡」：卡内与独立输入框都应切为纯色样式
      container.read(cardGlassEnabledProvider.notifier).state = false;
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(GlassTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SelectionFollowTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsNothing,
      );

      // 切回液态玻璃卡：独立恢复棱镜、卡内仍纯色
      container.read(cardGlassEnabledProvider.notifier).state = true;
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find.descendant(
          of: find.byType(GlassTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SelectionFollowTextField),
          matching: find.byType(PrismLiquidCardShell),
        ),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
