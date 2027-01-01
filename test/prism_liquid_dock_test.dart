import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:prism_ui/icons/glyph_icon.dart' show GlyphIcon;
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await loader.load();
  });

  Widget wrapHost(Widget child) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), padding: EdgeInsets.only(bottom: 24)),
        child: Material(
          color: Colors.transparent,
          child: PrismLiquidBackdropHost(child: child),
        ),
      ),
    );
  }

  testWidgets('底栏为原生 NavigationDock，图标与字重符合规范', (tester) async {
    await tester.pumpWidget(
      wrapHost(
        Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Colors.blueGrey)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: PrismLiquidDock(
                selectedIndex: 0,
                selectedColor: const Color(0xFF00E5F5),
                unselectedColor: Colors.white,
                dark: true,
                blurEnabled: true,
                labelFontWeight: FontWeight.w700,
                onSelected: (_) {},
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    expect(find.byKey(PrismLiquidDock.dockKey), findsOneWidget);
    expect(find.byType(prism.NavigationDock), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);

    // 标签字重跟随传入的 textWeightProvider 字重
    final Text label = tester.widget<Text>(find.text('定时任务').first);
    expect(label.style?.fontWeight, FontWeight.w700);
    // 无 prism 默认黄色双下划线
    final DefaultTextStyle dts = tester.widget<DefaultTextStyle>(
      find.ancestor(of: find.byKey(PrismLiquidDock.dockKey), matching: find.byType(DefaultTextStyle)).last,
    );
    expect(dts.style.decoration, TextDecoration.none);
  });

  testWidgets('点击切页触发 onSelected，点击已选 tab 触发 onReselected 而非 onSelected', (tester) async {
    final List<int> selectedCalls = [];
    final List<int> reselectCalls = [];
    int current = 0;

    await tester.pumpWidget(
      wrapHost(
        StatefulBuilder(
          builder: (context, setState) {
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: PrismLiquidDock(
                    selectedIndex: current,
                    selectedColor: const Color(0xFF00E5F5),
                    unselectedColor: Colors.white,
                    onSelected: (i) {
                      selectedCalls.add(i);
                      setState(() => current = i);
                    },
                    onReselected: (i) => reselectCalls.add(i),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // 点击未选中的「环境变量」
    await tester.tap(find.text('环境变量'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(selectedCalls, [1]);
    expect(current, 1);

    // 点击当前已选中的「环境变量」：走 onReselected
    await tester.tap(find.text('环境变量'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(selectedCalls, [1]);
    expect(reselectCalls, [1]);
  });

  testWidgets('blurEnabled 控制 LiquidGlassScope.enabled（毛玻璃总开关语义）', (tester) async {
    for (final bool enabled in [true, false]) {
      await tester.pumpWidget(
        wrapHost(
          PrismLiquidDock(
            selectedIndex: 0,
            blurEnabled: enabled,
            selectedColor: const Color(0xFF00E5F5),
            unselectedColor: Colors.white,
            onSelected: (_) {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final scopes = tester.widgetList<prism.LiquidGlassScope>(
        find.descendant(of: find.byType(PrismLiquidDock), matching: find.byType(prism.LiquidGlassScope)),
      ).toList();
      expect(scopes, isNotEmpty);
      expect(scopes.first.enabled, enabled);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('底栏原版字形轮廓与 Material 字体像素一致（IoU > 0.92）', (tester) async {
    const icons = [
      Icons.schedule_outlined,
      Icons.settings_ethernet_outlined,
      Icons.description_outlined,
      Icons.person_outline,
    ];
    const double side = 160.0;
    const int sideInt = 160;

    Future<List<int>> alphaOf(GlobalKey key) async {
      final bytes = await tester.runAsync<List<int>>(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 1.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        img.dispose();
        return List<int>.generate(sideInt * sideInt, (i) => bd!.getUint8(i * 4 + 3));
      });
      return bytes!;
    }

    for (int i = 0; i < icons.length; i++) {
      final keyA = GlobalKey();
      final keyB = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RepaintBoundary(key: keyA, child: SizedBox(width: side, height: side, child: Icon(icons[i], size: side, color: Colors.black))),
              RepaintBoundary(
                key: keyB,
                child: SizedBox(
                  width: side,
                  height: side,
                  child: Center(
                    child: GlyphIcon(kProjectDockOutlinedGlyphs[i], size: side, fill: 1, color: Colors.black),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      final a = await alphaOf(keyA);
      final b = await alphaOf(keyB);
      // 用 alpha 加权的软 IoU 替代 alpha > 96 硬二值化：
      // person_outline 笔画窄，硬二值化会把 Windows / Linux Skia 抗锯齿边缘
      // 1~2 灰阶差异放大成整圈像素翻转（Linux CI 实测 IoU 跌到 0.9118）。
      double inter = 0, uni = 0;
      for (int p = 0; p < sideInt * sideInt; p++) {
        final va = a[p], vb = b[p];
        inter += (va < vb ? va : vb) / 255.0;
        uni += (va > vb ? va : vb) / 255.0;
      }
      final double iou = uni == 0 ? 0 : inter / uni;
      expect(iou, greaterThan(0.92), reason: 'dock glyph $i IoU=$iou');
    }
  });
}
