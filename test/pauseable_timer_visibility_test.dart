import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/app_lifecycle_provider.dart' as lifecycle;
import 'package:qinglong_app/base/ui/pauseable_timer_mixin.dart';

class _ProbePage extends StatefulWidget {
  final FutureOr<void> Function() onTick;
  final Duration interval;
  final bool fireImmediately;
  final bool Function()? canRun;
  final GlobalKey<_ProbePageState>? stateKey;

  const _ProbePage({
    required this.onTick,
    this.interval = const Duration(seconds: 1),
    this.fireImmediately = true,
    this.canRun,
    this.stateKey,
  }) : super(key: stateKey);

  @override
  State<_ProbePage> createState() => _ProbePageState();
}

class _ProbePageState extends State<_ProbePage>
    with PauseableTimerMixin<_ProbePage> {
  bool _started = false;

  void begin() {
    if (_started) return;
    _started = true;
    startPauseableTimer(
      widget.interval,
      widget.onTick,
      fireImmediately: widget.fireImmediately,
      canRun: widget.canRun,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => begin());
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

Future<void> _goLifecycle(WidgetTester tester, AppLifecycleState target) async {
  AppLifecycleState cur = WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
  final path = <AppLifecycleState>[];
  if (cur == AppLifecycleState.paused && target == AppLifecycleState.resumed) {
    path.addAll(<AppLifecycleState>[AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
  } else if (cur == AppLifecycleState.resumed && target == AppLifecycleState.paused) {
    path.addAll(<AppLifecycleState>[AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
  } else if (cur != target) {
    path.add(target);
  }
  for (final step in path) {
    tester.binding.handleAppLifecycleStateChanged(step);
    await tester.pump();
  }
}

void main() {
  tearDown(() async {
    // 测试间确保回到 resumed（合法路径）
    final ws = WidgetsBinding.instance.lifecycleState;
    if (ws == AppLifecycleState.paused) {
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    } else if (ws == AppLifecycleState.hidden) {
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('可见时立即触发并按周期运行；被路由压栈暂停、pop 后恢复', (tester) async {
    int ticks = 0;
    final stateKey = GlobalKey<_ProbePageState>();
    await tester.pumpWidget(
      MaterialApp(
        home: _ProbePage(stateKey: stateKey, onTick: () => ticks++),
      ),
    );
    await tester.pump(); // postFrame start -> immediate tick
    expect(ticks, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(ticks, 4);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('cover'))));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(ticks, 4, reason: '被不透明路由盖住期间 Timer 必须暂停，不得继续轮询');

    nav.pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, 6, reason: '回到栈顶可见后自动恢复周期轮询');
  });

  testWidgets('TickerMode 关闭（隐藏账号槽位/非当前 Tab）时不启动也不立即触发，开启后恢复', (tester) async {
    int ticks = 0;
    final ValueNotifier<bool> tickerOn = ValueNotifier<bool>(false);
    addTearDown(tickerOn.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: tickerOn,
          builder: (_, v, __) => TickerMode(
            enabled: v,
            child: _ProbePage(onTick: () => ticks++),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(ticks, 0, reason: '隐藏槽位启动不得立即执行回调也不得建 Timer');

    tickerOn.value = true;
    await tester.pump(); // didChangeDependencies -> sync creates Timer
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, 2);
  });

  testWidgets('业务 stopPauseableTimer 后不被后台恢复逻辑重启', (tester) async {
    int ticks = 0;
    final GlobalKey<_ProbePageState> key = GlobalKey<_ProbePageState>();
    await tester.pumpWidget(
      MaterialApp(home: _ProbePage(stateKey: key, onTick: () => ticks++)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, 2);

    key.currentState!.stopPauseableTimer();
    key.currentState!.startPauseableTimer(const Duration(seconds: 1), () => ticks++);
    // 立即 start 会重置业务停止标志；改为纯 stop 测试
    key.currentState!.stopPauseableTimer();
    await tester.pump(const Duration(seconds: 5));
    expect(ticks, 3, reason: '业务主动停止后周期必须停住');

    await _goLifecycle(tester, AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 2));
    await _goLifecycle(tester, AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 3));
    expect(ticks, 3, reason: '业务主动停止的 Timer 切后台再回来不应自动恢复');
  });

  testWidgets('App 进入后台暂停，回前台恢复', (tester) async {
    int ticks = 0;
    await tester.pumpWidget(
      MaterialApp(home: _ProbePage(onTick: () => ticks++)),
    );
    await tester.pump();
    expect(ticks, 1);

    await _goLifecycle(tester, AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    expect(ticks, 1, reason: '引擎生命周期 paused 期间不得触发周期轮询');

    await _goLifecycle(tester, AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, 3);
  });

  testWidgets('in-flight 防重叠：上一轮 Future 未完成时后续 tick 跳过', (tester) async {
    int started = 0;
    int active = 0;
    int maxActive = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: _ProbePage(
          interval: const Duration(seconds: 1),
          onTick: () async {
            started++;
            active++;
            if (active > maxActive) maxActive = active;
            await Future<void>.delayed(const Duration(milliseconds: 2500));
            active--;
          },
        ),
      ),
    );
    await tester.pump(); // immediate tick starts (active=1)
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(maxActive, 1, reason: '周期 1s、请求耗时 2.5s 时绝不允许多个轮询并发叠加');
    expect(started, greaterThan(1));
    expect(started, lessThan(8));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3)); // 排空测试里的 Future.delayed 定时器
  });


  testWidgets('fireImmediately=false 不立即执行；canRun 关闭时不触发、开启后按周期触发', (tester) async {
    int ticks = 0;
    final ValueNotifier<bool> allow = ValueNotifier<bool>(false);
    addTearDown(allow.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: allow,
          builder: (_, __, ___) => _ProbePage(
            interval: const Duration(seconds: 1),
            fireImmediately: false,
            canRun: () => allow.value,
            onTick: () => ticks++,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(ticks, 0, reason: 'canRun=false 时不立即也不周期执行');

    allow.value = true;
    await tester.pump(); // didUpdateWidget -> _syncTimerState
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, 2, reason: 'canRun 变为 true 后按周期触发（不在开启瞬间额外连发）');
  });

  testWidgets('isAppForegroundNow 与引擎生命周期同步', (tester) async {
    expect(lifecycle.isAppForegroundNow(), isTrue);
    await _goLifecycle(tester, AppLifecycleState.paused);
    expect(lifecycle.isAppForegroundNow(), isFalse);
    await _goLifecycle(tester, AppLifecycleState.resumed);
    expect(lifecycle.isAppForegroundNow(), isTrue);
  });
}
