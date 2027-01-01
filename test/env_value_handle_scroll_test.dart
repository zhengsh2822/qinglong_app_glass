import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/base/ui/selection_follow_text_field.dart';
import 'package:qinglong_app/module/env/add_env_page.dart';
import 'package:qinglong_app/module/env/env_bean.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Finder fieldFinder() => find.byType(SelectionFollowTextField);

  Future<void> pumpEnv(
    WidgetTester tester, {
    required int themeMode,
    required String value,
    bool keyboardOpen = true,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(480, 1000);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, themeMode);
    appearanceMode.value = themeMode;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AddEnvPage(
            envBean: EnvBean(
              name: 'MY_KEY',
              value: value,
              sId: 'sid_1',
              status: 1,
            ),
          ),
        ),
      ),
    );
    for (int i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    if (keyboardOpen) {
      // FakeViewPadding 是物理像素；dpr=1 时数值即逻辑像素
      final double dpr = tester.view.devicePixelRatio;
      tester.view.viewInsets = FakeViewPadding(bottom: 300 * dpr);
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
  }

  ScrollPosition outerPosition(WidgetTester tester) {
    final Finder outerSv = find
        .ancestor(
          of: fieldFinder(),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    final ScrollableState st = tester.state<ScrollableState>(
      find.descendant(of: outerSv, matching: find.byType(Scrollable)).first,
    );
    return st.position;
  }

  ScrollPosition innerPosition(WidgetTester tester) {
    final ScrollableState st = tester.state<ScrollableState>(
      find
          .descendant(of: fieldFinder(), matching: find.byType(Scrollable))
          .first,
    );
    return st.position;
  }

  EditableTextState editableOf(WidgetTester tester) =>
      tester.state<EditableTextState>(
        find
            .descendant(of: fieldFinder(), matching: find.byType(EditableText))
            .first,
      );

  TextField textFieldOf(WidgetTester tester) => tester.widget<TextField>(
    find.descendant(of: fieldFinder(), matching: find.byType(TextField)).first,
  );

  /// 在最新截图/元素树中找出值框附近左侧起点/右侧终点手柄 48x48 命中框中心。
  List<Offset> handleCenters(WidgetTester tester) {
    final Set<String> seen = <String>{};
    final List<Offset> all = <Offset>[];
    void visit(Element e) {
      final RenderObject? ro = e.renderObject;
      if (e.widget is RawGestureDetector &&
          ro is RenderBox &&
          ro.hasSize &&
          ro.size.width == 48 &&
          ro.size.height == 48) {
        final Offset c = (ro.localToGlobal(Offset.zero) & ro.size).center;
        final String key = '${c.dx.round()}_${c.dy.round()}';
        if (seen.add(key)) all.add(c);
      }
      e.visitChildren(visit);
    }

    tester.binding.rootElement!.visitChildElements(visit);
    return all;
  }

  /// 选中一段并确保工具栏与手柄已出现，返回与给定目标 offset 手柄最接近的触控框。
  Future<Offset> showSelectionAndPickHandle(
    WidgetTester tester, {
    required int base,
    required int extent,
    required bool pickEnd,
  }) async {
    textFieldOf(tester).controller!.selection = TextSelection(
      baseOffset: base,
      extentOffset: extent,
    );
    editableOf(tester).showToolbar();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
    final List<Offset> handles = handleCenters(tester);
    expect(
      handles.length,
      greaterThanOrEqualTo(2),
      reason: '应有两个手柄命中框，实际 $handles',
    );
    final Offset targetHandle;
    if (pickEnd) {
      // 取 x 最大的手柄为终点手柄（LTR 正向选区 base < extent）
      targetHandle = handles.reduce((a, b) => a.dx >= b.dx ? a : b);
    } else {
      targetHandle = handles.reduce((a, b) => a.dx <= b.dx ? a : b);
    }
    return targetHandle;
  }

  group('环境变量值框手柄选值不触发外层页面滚动', () {
    test(
      'SessionLockScrollPhysics 固定 runtimeType 且实时切换 allowImplicitScrolling',
      () {
        final ValueNotifier<bool> lock = ValueNotifier<bool>(false);
        addTearDown(lock.dispose);
        final physics = SessionLockScrollPhysics(lockListenable: lock);
        expect(physics.allowImplicitScrolling, isTrue);

        final applied = physics.applyTo(null);
        expect(applied.runtimeType, physics.runtimeType);
        lock.value = true;
        expect(physics.allowImplicitScrolling, isFalse);
        expect(applied.allowImplicitScrolling, isFalse);
        lock.value = false;
        expect(applied.allowImplicitScrolling, isTrue);
      },
    );

    testWidgets('复现原 G 场景：14 行长值拖终点手柄出框外并微抖停留，外层 pixels 与值框位置恒定', (
      tester,
    ) async {
      final String value = List<String>.generate(
        14,
        (i) => 'L$i abcdefghijklmnopqrstuvwxyz',
      ).join('\n');
      await pumpEnv(tester, themeMode: modeLight, value: value);

      final ScrollPosition outer = outerPosition(tester);
      final ScrollPosition inner = innerPosition(tester);
      final double outerBefore = outer.pixels;
      final double boxTopBefore = tester.getRect(fieldFinder()).top;
      expect(outer.allowImplicitScrolling, isTrue);

      final Offset start = await showSelectionAndPickHandle(
        tester,
        base: 0,
        extent: 35,
        pickEnd: true,
      );
      final TextSelection selBefore = textFieldOf(tester).controller!.selection;

      final TestGesture gesture = await tester.startGesture(start);
      final double targetY = tester.getRect(fieldFinder()).bottom + 180;
      for (int step = 1; step <= 75; step++) {
        await gesture.moveTo(
          Offset(start.dx, start.dy + (targetY - start.dy) * step / 75),
        );
        await tester.pump(const Duration(milliseconds: 32));
        expect(
          outer.pixels,
          outerBefore,
          reason: '拖动第 $step 步外层就动了：${outer.pixels}',
        );
      }

      // 会话期间外层隐式滚动应被锁住，但 ScrollPosition 实例不重建（同一引用）
      expect(
        identical(outerPosition(tester), outer),
        isTrue,
        reason: '外层 ScrollPosition 不应被重建',
      );
      expect(outer.allowImplicitScrolling, isFalse, reason: '会话期间外层隐式滚动必须关闭');

      // 手指停在框外并做极轻微自然抖动（原先这里 outer 会持续爬升、boxTop 一路向上）
      for (int i = 1; i <= 100; i++) {
        await gesture.moveTo(Offset(start.dx, targetY + i * 0.004));
        await tester.pump(const Duration(milliseconds: 32));
      }
      expect(outer.pixels, outerBefore, reason: '内层到底后外层仍发生爬升');
      expect(
        tester.getRect(fieldFinder()).top,
        boxTopBefore,
        reason: '值框屏幕位置发生上移',
      );
      expect(tester.takeException(), isNull);

      // 确认选区/内层确实在交互（不是没抓到手柄导致的空测）
      final bool interacted =
          textFieldOf(tester).controller!.selection != selBefore ||
          inner.pixels != 0;
      expect(interacted, isTrue, reason: '测试必须真实拖动了选区或滚动了内层');

      await gesture.up();
      for (int i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
      expect(outer.pixels, outerBefore);
      expect(outer.allowImplicitScrolling, isTrue, reason: '松手后外层隐式滚动必须恢复');
      expect(tester.takeException(), isNull);
    });

    testWidgets('三种外观（浅色/赛博/壁纸）长短值外拖停留，外层滚动全程为零位移', (tester) async {
      for (final int mode in <int>[modeLight, modeCyber, modeWallpaper]) {
        for (final int lines in <int>[9, 22]) {
          final String value = List<String>.generate(
            lines,
            (i) => 'VALUE_$i abcdefghijklmnopqrstuvwxyz',
          ).join('\n');
          await pumpEnv(tester, themeMode: mode, value: value);
          final ScrollPosition outer = outerPosition(tester);
          final double outerBefore = outer.pixels;
          final double boxTopBefore = tester.getRect(fieldFinder()).top;

          final Offset start = await showSelectionAndPickHandle(
            tester,
            base: 2,
            extent: 25,
            pickEnd: true,
          );
          final TestGesture gesture = await tester.startGesture(start);
          final double targetY = tester.getRect(fieldFinder()).bottom + 150;
          for (int step = 1; step <= 40; step++) {
            await gesture.moveTo(
              Offset(start.dx, start.dy + (targetY - start.dy) * step / 40),
            );
            await tester.pump(const Duration(milliseconds: 32));
          }
          for (int i = 0; i < 80; i++) {
            await tester.pump(const Duration(milliseconds: 32));
          }
          expect(
            outer.pixels,
            outerBefore,
            reason: '外观 $mode、$lines 行值外拖停留时外层位置改变了',
          );
          expect(tester.getRect(fieldFinder()).top, boxTopBefore);
          await gesture.up();
          for (int i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 32));
          }
          expect(outer.pixels, outerBefore);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
    });

    testWidgets('起点手柄向下收拢至折叠，外层仍不动；滑动查看时外层也不动', (tester) async {
      final String value = List<String>.generate(
        18,
        (i) => 'ROW_$i some token text for value',
      ).join('\n');
      await pumpEnv(tester, themeMode: modeLight, value: value);
      final ScrollPosition outer = outerPosition(tester);
      final double outerBefore = outer.pixels;

      // 1) 起点手柄向下收拢
      final Offset startBase = await showSelectionAndPickHandle(
        tester,
        base: 10,
        extent: 90,
        pickEnd: false,
      );
      TestGesture g = await tester.startGesture(startBase);
      for (int i = 1; i <= 35; i++) {
        await g.moveTo(Offset(startBase.dx, startBase.dy + i * 10));
        await tester.pump(const Duration(milliseconds: 32));
      }
      await g.up();
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
      expect(outer.pixels, outerBefore, reason: '起点手柄下收触发了外层滚动');

      // 2) 滑动查看：有非折叠选区时手指按在值框文字上向下滑动
      final Rect fr = tester.getRect(fieldFinder());
      textFieldOf(tester).controller!.selection = const TextSelection(
        baseOffset: 5,
        extentOffset: 60,
      );
      await tester.pump(const Duration(milliseconds: 32));
      g = await tester.startGesture(Offset(fr.left + 120, fr.top + 24));
      for (int i = 1; i <= 30; i++) {
        await g.moveTo(Offset(fr.left + 120, fr.top + 24 + i * 10));
        await tester.pump(const Duration(milliseconds: 32));
      }
      await g.up();
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 32));
      }
      expect(outer.pixels, outerBefore, reason: '滑动查看时触发了外层页面滚动');
      expect(tester.takeException(), isNull);
    });

    testWidgets('非指针选区变化（键盘方向键/程序更新）只滚内层，不动外层', (tester) async {
      final String value = List<String>.generate(
        25,
        (i) => 'LINE_$i abcdefghijkl',
      ).join('\n');
      await pumpEnv(tester, themeMode: modeCyber, value: value);
      final ScrollPosition outer = outerPosition(tester);
      final ScrollPosition inner = innerPosition(tester);
      final double outerBefore = outer.pixels;
      final EditableTextState es = editableOf(tester);
      final String text = es.textEditingValue.text;

      for (int step = 1; step <= 20; step++) {
        es.userUpdateTextEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(
              offset: (text.length * step ~/ 20),
            ),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump(const Duration(milliseconds: 32));
      }
      await tester.pump(const Duration(milliseconds: 400));
      expect(outer.pixels, outerBefore, reason: '键盘方向键选值滚到了外层页面');
      expect(inner.pixels, inInclusiveRange(0, inner.maxScrollExtent));
      expect(tester.takeException(), isNull);
    });
  });
}
