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
