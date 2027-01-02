import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// 左缘侧滑返回手势的共用实现（经典右侧滑入、容器展开两类外观路由共用）。
///
/// 与 Cupertino `popGestureEnabled` 对齐的安全门控，防止把首页（内层 Navigator 首路由）滑走：
/// - `isFirst` / `willHandlePopInternally` / 非当前路由 / `PopScope` 禁止 pop 时，手势**完全不接管指针**
///   （不是只忽略回调），避免首路由左缘的横向滑动被无意义吃掉；
/// - 路由动画未完成（推入/弹出中）或已有用户手势时同样不接管；
/// - 拖动结束只有 `navigator.canPop()` 仍为真时才 `pop`，否则回弹到 1，绝不能把唯一路由 pop 空。
///
/// [edgeBackSession] 标识一次「手指跟手会话」（从拖动开始一直持续到松手后的回弹或 pop 反向动画结束）：
/// 容器展开转场（`ContainerReveal`）据此保持线性进度映射与一致的溶出区间，避免松手瞬间曲线切换跳变。
/// 模式（Cupertino `_CupertinoBackGestureController`）：`didStopUserGesture` 延迟到反向/回弹动画结束后再调。
mixin EdgeBackGestureMixin<T extends Object?> on TransitionRoute<T> {
  bool _edgeDragging = false;
  bool _edgeSessionActive = false;
  AnimationStatusListener? _edgeSettleListener;

  final ValueNotifier<bool> edgeBackSession = ValueNotifier<bool>(false);

  /// 当前路由此刻是否允许开始左缘返回手势（对齐 Cupertino `popGestureEnabled` 语义）。
  bool get edgeBackEnabled {
    final NavigatorState? nav = navigator;
    if (nav == null || !nav.mounted) return false;
    if (isFirst || willHandlePopInternally) return false;
    if (!isCurrent) return false;
    if (popDisposition == RoutePopDisposition.doNotPop) return false;
    if (nav.userGestureInProgress) return false;
    final Animation<double>? a = animation;
    if (a == null || !a.isCompleted) return false;
    final AnimationController? c = controller;
    if (c == null || c.isAnimating) return false;
    return nav.canPop();
  }

  void edgeBackStart() {
    if (!edgeBackEnabled) return;
    final NavigatorState? nav = navigator;
    if (nav == null || !nav.mounted) return;
    _edgeDragging = true;
    _edgeSessionActive = true;
    edgeBackSession.value = true;
    nav.didStartUserGesture();
  }

  /// [deltaFraction] 为向右拖动距离占屏幕宽度的比例（正数 = 往右拖 = 关闭当前页）。
  void edgeBackUpdate(double deltaFraction) {
    if (!_edgeDragging) return;
    final AnimationController? c = controller;
    if (c == null) return;
    c.value = (c.value - deltaFraction).clamp(0.0, 1.0);
  }

  void edgeBackEnd(double velocityPxPerSecond) {
    if (!_edgeDragging) return;
    _edgeDragging = false;
    final NavigatorState? nav = navigator;
    final AnimationController? c = controller;
    if (nav == null || !nav.mounted || c == null) {
      _finishSessionNow();
      return;
    }
    final double v = c.value;
    final bool shouldPop =
        nav.canPop() && (v < 0.5 || velocityPxPerSecond > 500);
    if (shouldPop) {
      nav.pop();
    } else if (!c.isAnimating) {
      c.animateTo(
        1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
    _endSessionAfterSettle(nav, c);
  }

  void edgeBackCancel() {
    if (!_edgeDragging) return;
    _edgeDragging = false;
    final NavigatorState? nav = navigator;
    final AnimationController? c = controller;
    if (c != null && !c.isAnimating) {
      c.animateTo(
        1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
    if (nav != null && nav.mounted && c != null) {
      _endSessionAfterSettle(nav, c);
    } else {
      _finishSessionNow();
    }
  }

  void _removeSettleListener(AnimationController? c) {
    final AnimationStatusListener? l = _edgeSettleListener;
    if (l != null && c != null) {
      c.removeStatusListener(l);
    }
    _edgeSettleListener = null;
  }

  void _endSessionAfterSettle(NavigatorState nav, AnimationController c) {
    _removeSettleListener(c);
    if (!c.isAnimating) {
      _endSessionNow(nav);
      return;
    }
    late final AnimationStatusListener listener;
    listener = (AnimationStatus status) {
      if (status == AnimationStatus.completed ||
          status == AnimationStatus.dismissed) {
        _removeSettleListener(c);
        _endSessionNow(nav);
      }
    };
    _edgeSettleListener = listener;
    c.addStatusListener(listener);
  }

  void _endSessionNow(NavigatorState nav) {
    _edgeSessionActive = false;
    edgeBackSession.value = false;
    if (nav.mounted) nav.didStopUserGesture();
  }

  void _finishSessionNow() {
    if (!_edgeSessionActive) return;
    _edgeSessionActive = false;
    edgeBackSession.value = false;
    final NavigatorState? nav = navigator;
    if (nav != null && nav.mounted) nav.didStopUserGesture();
  }

  @override
  void dispose() {
    _removeSettleListener(controller);
    if (_edgeSessionActive) {
      _edgeSessionActive = false;
      final NavigatorState? nav = navigator;
      // 与 Cupertino 一致：dispose 期间不直接触发监听 setState，下一帧结束用户手势
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (nav != null && nav.mounted) nav.didStopUserGesture();
      });
    }
    edgeBackSession.dispose();
    super.dispose();
  }
}

/// 左缘侧滑返回检测区域：仿 Cupertino `_CupertinoBackGestureDetector`，
/// 指针落下时仅当 [enabled] 为 true 才把指针交给横向拖动识别器。
///
/// 不直接用 `GestureDetector` 常驻：禁用态（首路由/动画中）若仍参与手势竞技场，
/// 左缘 20dp 的横向拖动会被吃掉，可能影响页面内横向控件与下拉回弹。
class EdgeBackGestureDetector extends StatefulWidget {
  const EdgeBackGestureDetector({
    super.key,
    required this.enabled,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
    required this.child,
  });

  final bool Function() enabled;
  final VoidCallback onStart;

  /// 参数为向右拖动占屏幕宽度的比例（已按阅读方向换算，正数表示向右）。
  final ValueChanged<double> onUpdate;

  /// 参数为松手时水平速度（px/s，正数表示向右）。
  final ValueChanged<double> onEnd;
  final VoidCallback onCancel;
  final Widget child;

  static const double edgeWidth = 20.0;

  @override
  State<EdgeBackGestureDetector> createState() =>
      _EdgeBackGestureDetectorState();
}

class _EdgeBackGestureDetectorState extends State<EdgeBackGestureDetector> {
  late final HorizontalDragGestureRecognizer _recognizer =
      HorizontalDragGestureRecognizer(debugOwner: this)
        ..onStart = _handleDragStart
        ..onUpdate = _handleDragUpdate
        ..onEnd = _handleDragEnd
        ..onCancel = _handleDragCancel;

  bool _active = false;

  @override
  void dispose() {
    _recognizer.dispose();
    if (_active) {
      _active = false;
      // 与 Cupertino 一致：拖动中路由被销毁/替换时，下一帧通知 Navigator 结束用户手势
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onCancel();
      });
    }
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (widget.enabled()) {
      _recognizer.addPointer(event);
    }
  }

  void _handleDragStart(DragStartDetails details) {
    _active = true;
    widget.onStart();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_active) return;
    final Size? size = context.size;
    if (size == null || size.width <= 0) return;
    final double delta = details.primaryDelta ?? 0;
    widget.onUpdate(_convertToLogical(delta / size.width));
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_active) return;
    _active = false;
    widget.onEnd(_convertToLogical(details.velocity.pixelsPerSecond.dx));
  }

  void _handleDragCancel() {
    if (!_active) return;
    _active = false;
    widget.onCancel();
  }

  double _convertToLogical(double value) {
    return switch (Directionality.of(context)) {
      TextDirection.rtl => -value,
      TextDirection.ltr => value,
    };
  }

  @override
  Widget build(BuildContext context) {
    final double edgeWidth = math.max(
      MediaQuery.paddingOf(context).left,
      EdgeBackGestureDetector.edgeWidth,
    );
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        widget.child,
        PositionedDirectional(
          start: 0,
          width: edgeWidth,
          top: 0,
          bottom: 0,
          child: Listener(
            onPointerDown: _handlePointerDown,
            behavior: HitTestBehavior.translucent,
          ),
        ),
      ],
    );
  }
}
