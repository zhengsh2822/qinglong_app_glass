import 'package:material_ui/material_ui.dart';

import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/ui/classic_transition_shell.dart';
import 'package:qinglong_app/base/ui/container_reveal.dart';
import 'package:qinglong_app/base/ui/edge_back_gesture.dart';
import 'package:qinglong_app/base/ui/page_tap_origin.dart';
import 'package:qinglong_app/base/ui/route_page_backdrop.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/utils/ql_debug_log.dart';

/// 壁纸模式下推入页面用的路由：统一容器转场，整页背景按**当前外观**取
/// （壁纸层 / 主题页面底色，见 [RoutePageBackdrop]）——在二级页上关闭壁纸模式时
/// 路由不会换成主题版的 [ContainerPageRoute]，背景要自己跟着变。
///
/// 页面转场动画二选一（SP [spClassicPageTransition]，构造时读一次本次路由
/// 生命周期内不变）：
/// - false（默认）：容器展开——以「最后一次点击命中的视觉卡片矩形」为来源
///   展开页面，返回时沿同一来源收回；取不到时回退到点击点 64x64 圆角源。
/// - true：经典右侧滑入（Cupertino 同款节奏），并向下层页面注入
///   「左移 30% + 压暗 0.28」视差变换（delegatedTransition）。
///
/// 注意：继承 [PageRoute] 而不是 CupertinoPageRoute——后者构造函数
/// `assert(opaque)`，而本路由 opaque=false（容器展开需要透出下层页面），
/// debug 模式必崩；转场与右滑均已由 ContainerReveal 自定义，无 Cupertino 依赖。
class WallpaperPageRoute<T> extends PageRoute<T>
    with EdgeBackGestureMixin<T> {
  final double? blurSigma;
  final Color? blurTintColor;

  /// 显式指定的来源（预留：自动识别不准时可传精确矩形）。
  final Rect? sourceRect;
  final Widget? sourceChild;
  final double sourceRadius;
  final double sourceBlurSigma;
  final double sourceHighlightOpacity;
  final Color sourceBorderColor;

  final String? title;

  final WidgetBuilder builder;

  /// 是否走经典右侧滑入（构造时读一次 SP，本次路由生命周期内不变）。
  final bool _classic;

  /// 构造时捕获的点击来源（由根部 PageTapScope 记录）。
  final TapOriginData? _tapOrigin;

  WallpaperPageRoute({
    required this.builder,
    this.title,
    super.settings,
    super.fullscreenDialog = false,
    this.blurSigma,
    this.blurTintColor,
    this.sourceRect,
    this.sourceChild,
    this.sourceRadius = 18,
    this.sourceBlurSigma = 0,
    this.sourceHighlightOpacity = 0,
    this.sourceBorderColor = Colors.transparent,
  }) : _classic = SpUtil.getBool(spClassicPageTransition, defValue: false),
       _tapOrigin = PageTapOrigin.lastFresh;

  @override
  TickerFuture didPush() {
    QlDebugLog.write('[RTE] didPush classic=$_classic');
    return super.didPush();
  }

  @override
  bool didPop(dynamic result) {
    QlDebugLog.write('[RTE] didPop classic=$_classic');
    return super.didPop(result);
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    QlDebugLog.write('[RTE] didPopNext classic=$_classic');
    super.didPopNext(nextRoute);
  }

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => _classic
      ? const Duration(milliseconds: 400)
      : const Duration(milliseconds: 480);

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // 页面全程实时渲染，不做快照、不加透明度包裹。两个硬约束：
    // 1) PageSnapshot 位图无法携带 BackdropFilter 模糊——离屏截图的画布里
    //    毛玻璃采样不到背景，转场期间会看到「展开完模糊才出现」的跳变；
    // 2) 页面层的渐显 Opacity(<1) 会产生 saveLayer 隔离，卡片模糊同样只能
    //    采到隔离层内的空内容，透明度到 1.0（完全展开）才恢复。
    // 代价是转场期间毛玻璃实时渲染（成本与首页滚动同级，容器转场不缩放
    // 页面，可承受）；壁纸仍在 ContainerReveal 的壁纸层随窗口渐显。
    // 经典模式没有 ContainerReveal 壳——页面自身透明，必须垫整页背景
    // （壁纸层跟随路由的 blurSigma/blurTint 参数），否则页面全黑无背景。
    // 按**当前外观**取（见 RoutePageBackdrop）：在二级页上关掉壁纸模式时路由不会换成
    // 主题版的同类，底色要跟着变成主题页面底色。
    if (_classic) {
      return Stack(
        fit: StackFit.expand,
        children: [
          RoutePageBackdrop(blurSigma: blurSigma, blurTint: blurTintColor),
          builder(context),
        ],
      );
    }
    return builder(context);
  }

  /// 经典模式：向下层页面注入「左移 30% + 压暗 0.28」视差变换（用户选型，
  /// CupertinoPageTransition.delegatedTransition 同款机制）。delegated 由
  /// 上层路由提供下层变换，与下层页面自身路由类型无关；SDK 会自动抑制下层
  /// 原有 secondary 变换，不会双重叠加。容器展开模式返回 null，下层保持
  /// 原行为（容器转场不依赖下层变换）。
  @override
  /// 经典模式：向下层注入「左移 30% + 压暗 0.28」，稳态下层由共用壳隐藏停画（详见 classic_transition_shell.dart）。
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _classic
      ? (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          bool allowSnapshotting,
          Widget? child,
        ) => buildClassicLowerDelegatedTransition(
          secondaryAnimation: secondaryAnimation,
          child: child!,
        )
      : null;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // 经典模式：右侧滑入/滑出（复刻 CupertinoPageRoute 节奏），返回时
    // 随动画反向自动滑回右侧，无需单独处理 pop
    if (_classic) {
      // 经典模式补左缘侧滑返回手势（共用 [EdgeBackGestureDetector]，
      // 带首路由/当前路由/动画中守卫）：首页（首路由）左缘右滑不再被拖出 pop 成纯壁纸。
      return EdgeBackGestureDetector(
        enabled: () => edgeBackEnabled,
        onStart: edgeBackStart,
        onUpdate: edgeBackUpdate,
        onEnd: edgeBackEnd,
        onCancel: edgeBackCancel,
        child: buildClassicUpperSlideTransition(animation: animation, child: child),
      );
    }

    final Size screen = MediaQuery.sizeOf(context);
    // pageBackground：收回完成帧（animation=0）的容器底色。路由移除后该帧
    // 因合成层清理延迟还会显示 ~0.3s——垫上 scaffoldBackgroundColor 后完成帧
    // 与首页卡片视觉一致，残留不可见（主题版同款参数，壁纸版此前漏传导致
    // 二级页内容透在壁纸上显形 = "卡片闪烁/残留"）。
    final Color pageBackground = Theme.of(context).scaffoldBackgroundColor;
    // 描边和结霜模糊按当前外观取：在二级页上关掉壁纸模式后，收回动画按主题版的样子走
    final (:stroke, :frostSigma) = routeContainerMaterial(
      context,
      sourceBorderColor: sourceBorderColor,
      sourceBlurSigma: sourceBlurSigma,
    );
    // 收回阶段整页 IgnorePointer：正在溶解的面板不应再吃输入，否则收回
    // 期间点下层页面无响应（表现=收回不支持打断）。展开与静止阶段保持
    // 可交互（展开中可打断返回）。
    // 容器展开模式同样支持左缘跟手侧滑返回（[EdgeBackGestureDetector] 同款守卫）：
    // 拖动期间由 edgeBackSession 驱动 ContainerReveal 走线性跟手映射，松手继续
    // 原收回溶解或回弹展开，会话结束再切回普通分支（首尾端点值一致零跳变）。
    return EdgeBackGestureDetector(
      enabled: () => edgeBackEnabled,
      onStart: edgeBackStart,
      onUpdate: edgeBackUpdate,
      onEnd: edgeBackEnd,
      onCancel: edgeBackCancel,
      child: IgnorePointer(
        ignoring: animation.status == AnimationStatus.reverse,
        child: ValueListenableBuilder<bool>(
          valueListenable: edgeBackSession,
          builder: (context, inSession, _) => ContainerReveal(
            animation: animation,
            originRect: _resolveOrigin(screen),
            // 容器里的壁纸层：壁纸模式才垫（按当前外观取）
            background: routeContainerBackground(
              blurSigma: blurSigma,
              blurTint: blurTintColor,
            ),
            sourceChild: sourceChild,
            sourceRadius: sourceRadius,
            sourceBlurSigma: frostSigma,
            sourceHighlightOpacity: sourceHighlightOpacity,
            sourceBorderColor: stroke,
            pageBackground: pageBackground,
            // pageFade 保持 null：页面层透明度会破坏卡片实时模糊（见 buildPage 注释），
            // 内容在展开窗口内以全透明度直接呈现。
            // reverseFade：收回方向内容随窗口收缩逐渐淡出，避免路由移除瞬间
            // 内容才消失产生闪烁（页面无自带入场动画，需容器代管收回淡出）。
            reverseFade: true,
            interactiveBack: inSession,
            child: child,
          ),
        ),
      ),
    );
  }

  Rect _resolveOrigin(Size screen) {
    final Rect screenRect = Offset.zero & screen;

    final Rect? explicit = sourceRect;
    if (explicit != null) {
      final Rect clipped = explicit.intersect(screenRect);
      if (!clipped.isEmpty) return clipped;
    }

    final Rect? cardRect = _tapOrigin?.rect;
    if (cardRect != null) {
      final Rect clipped = cardRect.intersect(screenRect);
      if (!clipped.isEmpty) return clipped;
    }

    final Offset? point = _tapOrigin?.point;
    if (point != null) {
      final Rect rect = Rect.fromCenter(
        center: point,
        width: 64,
        height: 64,
      ).intersect(screenRect);
      if (!rect.isEmpty) return rect;
    }

    return Rect.fromCenter(
      center: screen.center(Offset.zero),
      width: 64,
      height: 64,
    );
  }
}
