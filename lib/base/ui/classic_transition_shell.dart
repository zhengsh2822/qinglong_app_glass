import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// 经典右侧滑入转场（左侧滑入视差 -30% + 0.28 压暗）的上下层共用壳。
///
/// 供 `ContainerPageRoute` 与 `WallpaperPageRoute` 的经典分支共用（原先两处是完全重复的两份实现），
/// 保证经典视觉节奏只有这一份定义。
///
/// 稳态功耗优化（K80 至尊版 1400Hz `gpufreq_status` 采样定型）：
/// - 两类经典路由都恒为 `opaque=false`、`maintainState=true`。稳态下被上层不透明页面（两类 classic
///   `buildPage` 都强制垫了全屏不透明的 `RoutePageBackdrop`）完全盖住的下层仍保持 onstage，
///   每帧在滚动/点击产生重绘时都被整页光栅绘制一遍，外加常驻 -30% 视差与 0.28 压暗层，导致经典模式下
///   二级页滚动/点击 GPU 频率冲到 500~700MHz（实测均值 ~610MHz，而首页同设备 ~338MHz）。
/// - 本组件在稳态（`secondaryAnimation.value >= 0.9999`）通过固定树形状的 `Visibility` 隐藏下层：
///   `Offstage` 停止下层 paint，`TickerMode(enabled:false)` 暂停下层动画 Ticker，子树 State/Element 全保留。
/// - 安全门控用 `value` 而非 `status`（release_211 预测性返回教训）：
///   Android 预测性返回手势直接改 `controller.value` 时 `animation.status` 可能仍为 completed；
///   `secondaryAnimation` 是挂在直接上层 `animation` 上的 `ProxyAnimation`，逐值跟随 `controller.value`，
///   一旦用户回滑哪怕不到 1 像素（value < 0.9999），下层立即恢复绘制与 Ticker。
/// - 为什么必须放在 `delegatedTransition` 参数 `secondaryAnimation` 上、而不是 `buildTransitions` 里：
///   Flutter SDK 的 `ModalRoute._buildFlexibleTransitions` 在上层提供 `delegatedTransition` 时，
///   会把下层 `buildTransitions` 收到的 `secondaryAnimation` 替换成恒 0 的 `ProxyAnimation`（抑制双重视差），
///   只有传给 `delegatedTransition` 的参数才是真实的覆盖进度。
/// - 不改 `opaque`、不动路由 `offstage`（避免 Overlay `skipCount` 在手势期跳过下层的雷区）。
Widget buildClassicLowerDelegatedTransition({
  required Animation<double> secondaryAnimation,
  required Widget child,
}) {
  return Visibility(
    visible: secondaryAnimation.value < 0.9999,
    maintainState: true,
    maintainAnimation: false,
    child: _ClassicLowerParallaxAndScrim(
      secondaryAnimation: secondaryAnimation,
      child: child,
    ),
  );
}

/// 经典模式下上层右侧滑入壳（与原先两处 `SlideTransition` 写法完全一致）。
Widget buildClassicUpperSlideTransition({
  required Animation<double> animation,
  required Widget child,
}) {
  return SlideTransition(
    position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: animation, curve: Curves.linearToEaseOut),
        ),
    child: child,
  );
}

/// 下层「左移 30% 视差 + 0.28 压暗」原视觉壳：转场播放期间逐帧渲染，视觉与改动前 100% 一致。
class _ClassicLowerParallaxAndScrim extends StatelessWidget {
  const _ClassicLowerParallaxAndScrim({
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: const Offset(-0.30, 0))
          .animate(
            CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.linearToEaseOut,
              reverseCurve: Curves.easeInToLinear,
            ),
          ),
      transformHitTests: false,
      child: AnimatedBuilder(
        animation: secondaryAnimation,
        builder: (context, page) {
          final double t = Curves.easeOut.transform(secondaryAnimation.value);
          return Stack(
            fit: StackFit.expand,
            children: [
              page!,
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.28 * t),
                  ),
                ),
              ),
            ],
          );
        },
        child: child,
      ),
    );
  }
}

/// 经典转场左缘侧滑返回手势的共用实现（[ContainerPageRoute] / [WallpaperPageRoute] 共用）。
///
/// 与 Cupertino `popGestureEnabled` 对齐的安全门控，防止把首页（内层 Navigator 首路由）滑走：
/// - `isFirst` / `willHandlePopInternally` / 非当前路由 / `PopScope` 禁止 pop 时，手势**完全不接管指针**
///   （不是只忽略回调），避免首路由左缘的横向滑动被无意义吃掉；
/// - 路由动画未完成（推入/弹出中）或已有用户手势时同样不接管；
/// - 拖动结束只有 `navigator.canPop()` 仍为真时才 `pop`，否则回弹到 1，绝不能把唯一路由 pop 空。
///
/// 旧实现（仅 WallpaperPageRoute 经典分支）无条件挂 20dp `GestureDetector` 且无任何守卫，
/// 首页左缘右滑会把首页路由拖出并 pop 掉，内层 Navigator 变空、只剩根层壁纸（“一张纯背景”）。
mixin ClassicEdgeBackGestureMixin<T extends Object?> on TransitionRoute<T> {
  bool _edgeDragging = false;

  /// 当前路由此刻是否允许开始左缘返回手势（对齐 Cupertino `popGestureEnabled` 语义）。
  bool get classicEdgeBackEnabled {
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

  void classicEdgeBackStart() {
    if (!classicEdgeBackEnabled) return;
    _edgeDragging = true;
    navigator?.didStartUserGesture();
  }

  /// [deltaFraction] 为向右拖动距离占屏幕宽度的比例（正数 = 往右拖 = 关闭当前页）。
  void classicEdgeBackUpdate(double deltaFraction) {
    if (!_edgeDragging) return;
    final AnimationController? c = controller;
    if (c == null) return;
    c.value = (c.value - deltaFraction).clamp(0.0, 1.0);
  }

  void classicEdgeBackEnd(double velocityPxPerSecond) {
    if (!_edgeDragging) return;
    _edgeDragging = false;
    final NavigatorState? nav = navigator;
    final AnimationController? c = controller;
    if (nav == null || !nav.mounted || c == null) return;
    final double v = c.value;
    final bool shouldPop =
        nav.canPop() && (v < 0.5 || velocityPxPerSecond > 500);
    if (shouldPop) {
      nav.pop();
    } else if (!c.isAnimating) {
      c.animateTo(1.0, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    }
    if (nav.mounted) nav.didStopUserGesture();
  }

  void classicEdgeBackCancel() {
    if (!_edgeDragging) return;
    _edgeDragging = false;
    final AnimationController? c = controller;
    if (c != null && !c.isAnimating) {
      c.animateTo(1.0, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    }
    final NavigatorState? nav = navigator;
    if (nav != null && nav.mounted) nav.didStopUserGesture();
  }
}

/// 左缘侧滑返回检测区域：仿 Cupertino `_CupertinoBackGestureDetector`，
/// 指针落下时仅当 [enabled] 为 true 才把指针交给横向拖动识别器。
///
/// 不直接用 `GestureDetector` 常驻：禁用态（首路由/动画中）若仍参与手势竞技场，
/// 左缘 20dp 的横向拖动会被吃掉，可能影响页面内横向控件与下拉回弹。
class ClassicEdgeBackGestureDetector extends StatefulWidget {
  const ClassicEdgeBackGestureDetector({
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
  State<ClassicEdgeBackGestureDetector> createState() =>
      _ClassicEdgeBackGestureDetectorState();
}

class _ClassicEdgeBackGestureDetectorState
    extends State<ClassicEdgeBackGestureDetector> {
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
      ClassicEdgeBackGestureDetector.edgeWidth,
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
