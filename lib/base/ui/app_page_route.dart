import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/ui/container_page_route.dart';
import 'package:qinglong_app/base/ui/wallpaper_page_route.dart';

/// 页面路由的统一出口：路由表和页面都不直接 new 路由类，一律从这里拿。
///
/// 按推入时的外观选路由类（切换外观不影响已经打开的页面）：
/// - 壁纸模式：壁纸版的页面路由；`blurred: true` 用在二级页上，把底下的壁纸层加深模糊
///   （即壁纸版各页原来写的 `blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50)`）。
/// - 其它外观：主题版的页面路由（容器展开转场 + 「收回可打断续播」），`blurred` 不生效。
PageRoute<T> appPageRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
  bool blurred = false,
  bool fullscreenDialog = false,
  String? title,
  Rect? sourceRect,
  Widget? sourceChild,
  double sourceRadius = 18,
  double sourceHighlightOpacity = 0,
  Color? sourceBorderColor,
  double sourceBlurSigma = 0,
}) {
  if (wallpaperMode) {
    return WallpaperPageRoute<T>(
      builder: builder,
      title: title,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      blurSigma: blurred ? _wallpaperBlurSigma : null,
      blurTintColor: blurred
          ? CyberColors.bg.withValues(alpha: 0.50)
          : null,
      sourceRect: sourceRect,
      sourceChild: sourceChild,
      sourceRadius: sourceRadius,
      sourceHighlightOpacity: sourceHighlightOpacity,
      sourceBorderColor: sourceBorderColor ?? Colors.transparent,
      sourceBlurSigma: sourceBlurSigma,
    );
  }
  return ContainerPageRoute<T>(
    builder: builder,
    title: title,
    settings: settings,
    fullscreenDialog: fullscreenDialog,
    sourceRect: sourceRect,
    sourceChild: sourceChild,
    sourceRadius: sourceRadius,
    sourceHighlightOpacity: sourceHighlightOpacity,
    sourceBorderColor: sourceBorderColor,
  );
}

/// 壁纸模式下二级页的背景模糊半径（壁纸版各页写死的值）
const double _wallpaperBlurSigma = 6;
