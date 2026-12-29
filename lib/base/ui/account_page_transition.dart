import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/container_transform_route.dart';
import 'package:qinglong_app/module/others/change_account_page.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 读取一次「经典页面转场」开关（与 `ContainerPageRoute` / `WallpaperPageRoute` 构造时读取一致）。
bool get isClassicPageTransition =>
    SpUtil.getBool(spClassicPageTransition, defValue: false);

/// 账号流程页转场的唯一入口（切换账号页 `ChangeAccountPage`、添加账号登录页等共用）。
///
/// 统一跟随「经典页面转场」开关（ADR-0010 2026-12-29 补记，替代早期“账号页不受开关影响”
/// 的历史契约）：
/// - **经典开关开启**：走全局统一路由出口 [appPageRoute]，右侧滑入 + 下层视差压暗；
///   [pageBuilder] 收到的 `animation` 为 `null`（页面用普通二级页形态自绘外壳），
///   源卡片/标题保持原位可见，不触发 [onContainerStart] 隐藏源卡片。
/// - **经典开关关闭（容器展开）**：从 [sourceRect] 共享展开（[ContainerTransformRoute]），
///   [pageBuilder] 收到路由动画做分段入场；推入前后通过 [onContainerStart] / [onContainerEnd]
///   通知调用方隐藏/恢复源区域。若取不到 [sourceRect]，回退 [appPageRoute] 的通用来源
///   （PageTapOrigin / 点击点回退），不再退回 `Duration.zero` 零时长硬切。
///
/// 容器整页背景和底色：[followAppearance] 为 true 时按当前外观取（`routeAccountBackdrop`），
/// 推入后在页面上切换外观也能跟随。
Future<void> pushAccountFlowRoute({
  required BuildContext context,
  required Widget Function(BuildContext context, Animation<double>? animation)
  pageBuilder,
  Rect? sourceRect,
  Widget? sourceChild,
  bool followAppearance = true,
  Widget? background,
  double sourceRadius = AppleColors.radiusCard,
  double sourceBlurSigma = 0,
  double sourceHighlightOpacity = 0,
  Color sourceBorderColor = Colors.transparent,
  Color? pageBackground,
  VoidCallback? onContainerStart,
  VoidCallback? onContainerEnd,
}) {
  if (isClassicPageTransition) {
    return Navigator.of(context).push(
      appPageRoute(
        builder: (ctx) => pageBuilder(ctx, null),
        sourceRect: sourceRect,
        sourceChild: sourceChild,
        sourceRadius: sourceRadius,
        sourceHighlightOpacity: sourceHighlightOpacity,
        sourceBorderColor: sourceBorderColor,
        sourceBlurSigma: sourceBlurSigma,
      ),
    );
  }

  // 布局未完成、无精确来源矩形：走统一 appPageRoute（自带来源回退），不做零时长硬切。
  if (sourceRect == null) {
    onContainerStart?.call();
    return Navigator.of(context)
        .push(
          appPageRoute(
            builder: (ctx) => pageBuilder(ctx, null),
            sourceChild: sourceChild,
            sourceRadius: sourceRadius,
            sourceHighlightOpacity: sourceHighlightOpacity,
            sourceBorderColor: sourceBorderColor,
            sourceBlurSigma: sourceBlurSigma,
          ),
        )
        .whenComplete(() => onContainerEnd?.call());
  }

  onContainerStart?.call();
  return Navigator.of(context)
      .push(
        ContainerTransformRoute(
          sourceRect: sourceRect,
          sourceChild: sourceChild,
          followAppearance: followAppearance,
          background: background,
          sourceRadius: sourceRadius,
          sourceBlurSigma: sourceBlurSigma,
          sourceHighlightOpacity: sourceHighlightOpacity,
          sourceBorderColor: sourceBorderColor,
          pageBackground: pageBackground ?? const Color(0xFF080808),
          pageBuilder: (ctx, animation) => pageBuilder(ctx, animation),
        ),
      )
      .whenComplete(() => onContainerEnd?.call());
}

/// 顶部标题 / 空白区域 → 切换账号页的统一入口（`QlAppBar`、登录页标题等共用）。
///
/// 经典开关开：右侧滑入；经典开关关：以标题矩形为起点展开共享容器（圆角 18）。
Future<void> pushAccountPageFromTitle({
  required BuildContext context,
  Rect? sourceRect,
  Widget? sourceChild,
  VoidCallback? onContainerStart,
  VoidCallback? onContainerEnd,
}) {
  return pushAccountFlowRoute(
    context: context,
    sourceRect: sourceRect,
    sourceChild: sourceChild,
    followAppearance: true,
    sourceRadius: AppleColors.radiusCard,
    sourceBlurSigma: 0,
    sourceHighlightOpacity: 0,
    sourceBorderColor: Colors.transparent,
    onContainerStart: onContainerStart,
    onContainerEnd: onContainerEnd,
    pageBuilder: (context, animation) =>
        ChangeAccountPage(animation: animation),
  );
}
