import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slide_action.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _setFontWeight(WidgetTester tester, int w) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp).first),
  );
  container.read(textWeightProvider.notifier).state = w;
  await tester.pump();
}

FontWeight _labelWeight(WidgetTester tester, String label) {
  final text = tester.widget<Text>(find.text(label));
  return text.style!.fontWeight!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spTextFontWeight, 400);
  });

  testWidgets('CyberSlidable 滑出按钮文案实时跟随全局 textWeightProvider 四档字重', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                height: 90,
                child: CyberSlidable(
                  endActions: const [
                    CyberSlideAction(label: '编辑', icon: Icons.edit, color: Color(0xFF00F0FF), onTap: _noop),
                    CyberSlideAction(label: '删除', icon: Icons.delete, color: Color(0xFFFF3D00), onTap: _noop),
                  ],
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // 左滑展开 endActions
    await tester.drag(find.byType(Slidable), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SlideActionContent), findsNWidgets(2), reason: 'CyberSlidable 文案走共享组件');

    expect(_labelWeight(tester, '编辑'), FontWeight.w400);
    expect(_labelWeight(tester, '删除'), FontWeight.w400);

    await _setFontWeight(tester, 600);
    expect(_labelWeight(tester, '编辑'), FontWeight.w600);
    expect(_labelWeight(tester, '删除'), FontWeight.w600);

    await _setFontWeight(tester, 700);
    expect(_labelWeight(tester, '编辑'), FontWeight.w700);
    expect(_labelWeight(tester, '删除'), FontWeight.w700);

    await _setFontWeight(tester, 500);
    expect(_labelWeight(tester, '编辑'), FontWeight.w500);
    expect(_labelWeight(tester, '删除'), FontWeight.w500);
  });

  testWidgets('AppSlideButton（浅色/树节点删除共用）与 CyberSlidable 同源组件，字重一致跟随且纯图标按钮不变', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 90,
              child: Row(
                children: [
                  Builder(
                    builder: (ctx) => AppSlideButton(
                      context: ctx,
                      color: const Color(0xFF007AFF),
                      icon: Icons.delete,
                      label: '删除',
                      width: double.infinity,
                      onTap: _noop,
                    ),
                  ),
                  Builder(
                    builder: (ctx) => AppSlideButton(
                      context: ctx,
                      color: const Color(0xFF007AFF),
                      icon: Icons.edit,
                      label: null,
                      width: double.infinity,
                      onTap: _noop,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SlideActionContent), findsOneWidget);
    expect(_labelWeight(tester, '删除'), FontWeight.w400);

    await _setFontWeight(tester, 700);
    expect(_labelWeight(tester, '删除'), FontWeight.w700);

    await _setFontWeight(tester, 500);
    expect(_labelWeight(tester, '删除'), FontWeight.w500);
    // 纯图标按钮不渲染文字
    expect(find.text('编辑'), findsNothing);
  });
}

void _noop() {}
