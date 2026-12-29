import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/ui/classic_transition_shell.dart';

/// 模拟预测性返回：controller.value 已改变，但 animation.status 仍为 completed。
class _ValueOnlyController extends AnimationController {
  _ValueOnlyController({required super.vsync, super.value});

  @override
  AnimationStatus get status => AnimationStatus.completed;
}

class _ProbeState extends State<_ProbeStateful> {
  final Object token = Object();

  @override
  Widget build(BuildContext context) => const SizedBox(width: 100, height: 100);
}

class _ProbeStateful extends StatefulWidget {
  const _ProbeStateful({super.key});

  @override
  State<_ProbeStateful> createState() => _ProbeState();
}

void main() {
  Widget wrap(Animation<double> sec, Widget child) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: buildClassicLowerDelegatedTransition(
        secondaryAnimation: sec,
        child: child,
      ),
    );
  }

  Visibility findVisibility(WidgetTester tester) {
    return tester.widget<Visibility>(find.byType(Visibility));
  }

  testWidgets('稳态 value=1 时隐藏下层绘制但保留子树 Element/State 挂载', (tester) async {
    final sec = AnimationController(vsync: tester, value: 1.0);
    addTearDown(sec.dispose);
    const key = ValueKey<String>('lower-page');
    await tester.pumpWidget(wrap(sec, const _ProbeStateful(key: key)));

    expect(findVisibility(tester).visible, isFalse);
    expect(findVisibility(tester).maintainState, isTrue);
    expect(find.byKey(key, skipOffstage: false), findsOneWidget);
    final Offstage offstage = tester.widget<Offstage>(find.byType(Offstage));
    expect(offstage.offstage, isTrue);
    final TickerMode ticker = tester.widget<TickerMode>(
      find.byType(TickerMode, skipOffstage: false),
    );
    expect(ticker.enabled, isFalse);
  });

  testWidgets('value 跌破 1 且 status 仍为 completed 时立即恢复显示，且子树 State 不重建', (
    tester,
  ) async {
    final sec = _ValueOnlyController(vsync: tester, value: 1.0);
    addTearDown(sec.dispose);
    const key = ValueKey<String>('lower-page');
    await tester.pumpWidget(wrap(sec, const _ProbeStateful(key: key)));
    final State<StatefulWidget> stateBefore = tester.state(
      find.byKey(key, skipOffstage: false),
    );

    sec.value = 0.995; // 返回手势刚开始，直接改 value，status 仍为 completed
    await tester.pumpWidget(wrap(sec, const _ProbeStateful(key: key)));

    expect(sec.status, AnimationStatus.completed);
    expect(findVisibility(tester).visible, isTrue);
    final Offstage offstage = tester.widget<Offstage>(find.byType(Offstage));
    expect(offstage.offstage, isFalse);
    final TickerMode ticker = tester.widget<TickerMode>(
      find.byType(TickerMode, skipOffstage: false),
    );
    expect(ticker.enabled, isTrue);
    final State<StatefulWidget> stateAfter = tester.state(find.byKey(key));
    expect(
      identical(stateBefore, stateAfter),
      isTrue,
      reason: '反复隐藏/恢复不得卸载子树 State',
    );
  });

  testWidgets('反复隐藏与恢复多轮，子树 State 实例始终不变', (tester) async {
    final sec = AnimationController(vsync: tester, value: 1.0);
    addTearDown(sec.dispose);
    const key = ValueKey<String>('lower-page');
    await tester.pumpWidget(wrap(sec, const _ProbeStateful(key: key)));
    final State<StatefulWidget> first = tester.state(
      find.byKey(key, skipOffstage: false),
    );

    for (final double v in <double>[0.3, 1.0, 0.7, 0.9995, 1.0]) {
      sec.value = v;
      await tester.pumpWidget(wrap(sec, const _ProbeStateful(key: key)));
    }
    expect(
      identical(first, tester.state(find.byKey(key, skipOffstage: false))),
      isTrue,
    );
  });

  testWidgets('转场途中（0 < value < 1）下层保持可见且视差壳存在', (tester) async {
    final sec = AnimationController(vsync: tester, value: 0.4);
    addTearDown(sec.dispose);
    await tester.pumpWidget(wrap(sec, const SizedBox.expand()));
    expect(findVisibility(tester).visible, isTrue);
    expect(find.byType(SlideTransition), findsWidgets);
  });

  testWidgets('上层 SlideTransition 在稳态 value=1 位移为 0', (tester) async {
    final anim = AnimationController(vsync: tester, value: 1.0);
    addTearDown(anim.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: buildClassicUpperSlideTransition(
          animation: anim,
          child: const SizedBox(width: 100, height: 100),
        ),
      ),
    );
    final SlideTransition st = tester.widget<SlideTransition>(
      find.byType(SlideTransition),
    );
    expect(st.position.value, Offset.zero);
  });
}
