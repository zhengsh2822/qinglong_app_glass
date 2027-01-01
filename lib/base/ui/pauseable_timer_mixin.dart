import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:qinglong_app/base/app_lifecycle_provider.dart' as lifecycle;

/// 可暂停、可见性感知的周期轮询 Mixin（全项目唯一周期轮询收口组件）。
///
/// 与旧版的区别（旧版只感知 App 前后台，且只在切后台事件到达后取消 Timer）：
/// 1. 四重可见性门控同时满足才真正建表/触发回调：
///    - App 在前台（引擎 `WidgetsBinding.lifecycleState` + `AppLifecycleProvider` 双校验，启动时同步对齐）；
///    - 当前路由在栈顶（`ModalRoute.isCurrent`，被 push 二级页盖住时自动暂停，pop 回来恢复）；
///    - `TickerMode` 开启（非当前 Tab/非当前多账号槽位关闭 TickerMode 时自动暂停）；
///    - 可选业务附加条件 [startPauseableTimer] 的 `canRun`。
/// 2. 在不可见状态下调用 [startPauseableTimer] 不会立即执行回调，也不会创建后台 Timer；
///    回到可见时自动恢复周期 Timer（不立即连发，沿用原恢复语义）。
/// 3. 内置 `Future` in-flight 防重叠：上一轮异步请求未完成时本轮 tick 跳过，避免慢网络下轮询堆积。
/// 4. 业务主动调用 [stopPauseableTimer] 后保持停止，回到前台/可见也不会自动恢复。
///
/// 注意：页面 `dispose` 中调用 [cancelPauseableTimer] 释放订阅（Mixin 自身 dispose 也会兜底调用一次）。
mixin PauseableTimerMixin<T extends StatefulWidget> on State<T> {
  Timer? _pauseableTimer;
  StreamSubscription<lifecycle.AppLifecycleState>? _lifecycleSub;
  WidgetsBindingObserver? _engineLifecycleObserver;
  Duration? _timerDuration;
  FutureOr<void> Function()? _timerCallback;
  bool Function()? _extraCanRun;

  // 业务是否主动停止（区分"可见性暂停"和"业务停止"）
  bool _stoppedByBusiness = false;
  bool? _lastCanRun;
  bool _tickInFlight = false;
  bool _observingEngineLifecycle = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTimerState();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimerState();
  }

  @override
  void dispose() {
    cancelPauseableTimer();
    super.dispose();
  }

  /// 启动周期轮询。
  ///
  /// - [fireImmediately]：默认 true 保持原行为立即执行一次回调（仅在当前可见时执行）。
  ///   面板升级等原本只在周期到达时才首次请求的页面传 `false`。
  /// - [canRun]：额外业务可见性条件（如当前账号槽位可见）；返回 false 视同不可见暂停。
  void startPauseableTimer(
    Duration duration,
    FutureOr<void> Function() callback, {
    bool fireImmediately = true,
    bool Function()? canRun,
  }) {
    _timerDuration = duration;
    _timerCallback = callback;
    _extraCanRun = canRun;
    _stoppedByBusiness = false;
    _lastCanRun = null;
    _pauseableTimer?.cancel();
    _pauseableTimer = null;

    // 订阅前后台状态（避免重复订阅）。订阅时 AppLifecycleProvider 会立即推送当前状态。
    _lifecycleSub ??= lifecycle.AppLifecycleProvider.instance.stream.listen((state) {
      _lastCanRun = null;
      _syncTimerState();
    });
    // 同步兜底监听 Flutter 引擎生命周期（覆盖原生 EventChannel 延迟到达、以及测试环境直接驱动生命周期场景）。
    _engineLifecycleObserver ??= _TimerLifecycleObserver(() {
      _lastCanRun = null;
      _syncTimerState();
    });
    if (!_observingEngineLifecycle) {
      WidgetsBinding.instance.addObserver(_engineLifecycleObserver!);
      _observingEngineLifecycle = true;
    }

    _syncTimerState();
    if (fireImmediately && !_stoppedByBusiness && _canRunNow()) {
      unawaited(_invokeCallback());
    }
  }

  bool _canRunNow() {
    if (!mounted || !lifecycle.isAppForegroundNow()) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    if (_extraCanRun != null && !_extraCanRun!.call()) return false;
    return true;
  }

  void _syncTimerState() {
    if (!mounted || _timerDuration == null || _timerCallback == null) return;
    final canRun = _canRunNow();
    if (canRun == _lastCanRun) return;
    _lastCanRun = canRun;

    _pauseableTimer?.cancel();
    _pauseableTimer = null;
    if (canRun && !_stoppedByBusiness) {
      _pauseableTimer = Timer.periodic(
        _timerDuration!,
        (_) => unawaited(_invokeCallback()),
      );
    }
  }

  Future<void> _invokeCallback() async {
    if (_tickInFlight || !mounted || _timerCallback == null) return;
    if (!_canRunNow()) {
      _syncTimerState();
      return;
    }
    _tickInFlight = true;
    try {
      await Future.sync(_timerCallback!);
    } finally {
      _tickInFlight = false;
    }
  }

  /// 业务主动停止周期 Timer（回到前台/可见也不会自动恢复）。
  void stopPauseableTimer() {
    _stoppedByBusiness = true;
    _pauseableTimer?.cancel();
    _pauseableTimer = null;
  }

  /// 取消周期 Timer 并释放生命周期订阅。
  void cancelPauseableTimer() {
    _pauseableTimer?.cancel();
    _pauseableTimer = null;
    _lifecycleSub?.cancel();
    _lifecycleSub = null;
    if (_observingEngineLifecycle && _engineLifecycleObserver != null) {
      WidgetsBinding.instance.removeObserver(_engineLifecycleObserver!);
      _observingEngineLifecycle = false;
    }
    _timerDuration = null;
    _timerCallback = null;
    _extraCanRun = null;
    _lastCanRun = null;
  }
}

class _TimerLifecycleObserver extends WidgetsBindingObserver {
  final VoidCallback onChanged;

  _TimerLifecycleObserver(this.onChanged);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onChanged();
  }
}
