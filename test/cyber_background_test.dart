import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';

/// 记录自己被创建了几次的探针：用来判断切换外观时子树有没有被重建
class _Probe extends StatefulWidget {
  const _Probe({required this.label});

  final String label;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  static int created = 0;

  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) {
    return Text('${widget.label}-$created');
  }
}

/// CyberBackground 里的背景层（底色 / 光影 / 网格），不含内容
Finder _backgroundLayers() => find.descendant(
  of: find.byType(CyberBackground),
  matching: find.byWidgetPredicate(
    (Widget w) => w is Container || w is CustomPaint,
  ),
);

Finder _stack() => find.descendant(
  of: find.byType(CyberBackground),
  matching: find.byType(Stack),
);

void main() {
  setUp(() => _ProbeState.created = 0);

  testWidgets('赛博配色：画赛博背景层（底色 + 光影），内容在最后', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ThemeColorsScope(
          colors: CyberThemeColors(),
          child: CyberBackground(child: SizedBox.expand()),
        ),
      ),
    );

    final Stack stack = tester.widget<Stack>(_stack());
    // 底色、光影、内容三格
    expect(stack.children.length, 3);
    expect(stack.children.last, isA<KeyedSubtree>());
    expect(_backgroundLayers(), findsNWidgets(2));
  });

  testWidgets('浅色配色：不画背景层，组件还在树上，只剩内容一格', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ThemeColorsScope(
          colors: LightThemeColors(),
          child: AppPage(child: SizedBox.expand()),
        ),
      ),
    );

    expect(find.byType(AppPage), findsOneWidget);
    final Stack stack = tester.widget<Stack>(_stack());
    expect(stack.children.length, 1);
    expect(_backgroundLayers(), findsNothing);
  });

  testWidgets('isCyber 为 false：组件还在树上，只剩内容一格', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CyberBackground(isCyber: false, child: SizedBox.expand()),
      ),
    );

    expect(find.byType(CyberBackground), findsOneWidget);
    final Stack stack = tester.widget<Stack>(_stack());
    expect(stack.children.length, 1);
    expect(_backgroundLayers(), findsNothing);
  });

  testWidgets('切换外观：背景层增减，内容的元素树原样保留', (tester) async {
    Widget build(bool isCyber) => MaterialApp(
      home: CyberBackground(
        isCyber: isCyber,
        child: const _Probe(label: 'p'),
      ),
    );

    await tester.pumpWidget(build(true));
    await tester.pump();
    final State<StatefulWidget> first = tester.state(find.byType(_Probe));
    expect(_ProbeState.created, 1);

    await tester.pumpWidget(build(false));
    await tester.pump();
    expect(identical(tester.state(find.byType(_Probe)), first), isTrue);
    expect(_ProbeState.created, 1);
    expect(_backgroundLayers(), findsNothing);

    await tester.pumpWidget(build(true));
    await tester.pump();
    expect(identical(tester.state(find.byType(_Probe)), first), isTrue);
    expect(_ProbeState.created, 1);
    expect(_backgroundLayers(), findsNWidgets(2));
  });

  testWidgets('对照：按外观增减包装的旧写法会让内容整棵重建', (tester) async {
    Widget build(bool isCyber) => MaterialApp(
      home: isCyber
          ? const CyberBackground(child: _Probe(label: 'p'))
          : const _Probe(label: 'p'),
    );

    await tester.pumpWidget(build(true));
    await tester.pump();
    expect(_ProbeState.created, 1);

    await tester.pumpWidget(build(false));
    await tester.pump();
    await tester.pumpWidget(build(true));
    await tester.pump();
    expect(_ProbeState.created, 3);
  });
}
