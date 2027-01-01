import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/ui/container_reveal.dart';
import 'package:qinglong_app/base/ui/prism_blur_backdrop.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';

/// 二级页垫在页面下面的整页背景，按**当前外观**取，不按推入时的外观。
///
/// 路由按推入时的外观选类（见 `appPageRoute`），在二级页上切换外观时路由不会换类，
/// 所以 [ContainerPageRoute] 和 [WallpaperPageRoute] 都要走这里。路由恒为不透明度 false
/// （容器展开 / 经典转场都要透出下层页面，经典转场还会让下层左移 30% + 压暗），
/// 全靠这一层挡住下层页面：
/// - 壁纸模式：壁纸层（页面底色透明，靠它遮住下层并透出壁纸）；
/// - 其它外观：主题页面底色（和 [ContainerReveal.pageBackground] 同源，自动跟随外观）。
///
/// 壁纸层只在外观序号变化时重建，不跟着主题过渡动画逐帧重建（壁纸层重建会打断它自己的缓存）；
/// 主题页面底色那一块跟随主题（和原来直接写 `Theme.of(context)` 一样）。
class RoutePageBackdrop extends StatelessWidget {
  const RoutePageBackdrop({super.key, this.blurSigma, this.blurTint});

  /// 壁纸模式下给壁纸层的模糊半径 / 底色（壁纸版二级页加深底层模糊的参数）
  final double? blurSigma;
  final Color? blurTint;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: appearanceMode,
      builder: (BuildContext context, int mode, Widget? _) {
        if (mode == modeWallpaper) {
          // `blurSigma > 0` 的纯文案/二级页（`appPageRoute(blurred: true)`）使用 prism 自身的
          // 模糊能力单独做背景磨砂，不再只是清晰壁纸+纯色压暗，也不使用旧高斯模糊 API。
          if (blurSigma != null && blurSigma! > 0) {
            return PrismBlurBackdrop(
              blurSigma: blurSigma!,
              tintColor: blurTint,
            );
          }
          return WallpaperBackground(
            overrideBlurSigma: blurSigma,
            overrideBlurTint: blurTint,
            cacheBlur: true,
          );
        }
        return ColoredBox(color: Theme.of(context).scaffoldBackgroundColor);
      },
    );
  }
}

/// 容器展开模式给 [ContainerReveal.background] 的那层壁纸：壁纸模式才垫，
/// 其它外观返回 null（主题版的容器只有 pageBackground 底色，保持原样）。
Widget? routeContainerBackground({double? blurSigma, Color? blurTint}) {
  if (!wallpaperMode) return null;
  if (blurSigma != null && blurSigma > 0) {
    return PrismBlurBackdrop(
      blurSigma: blurSigma,
      tintColor: blurTint,
    );
  }
  return WallpaperBackground(
    overrideBlurSigma: blurSigma,
    overrideBlurTint: blurTint,
    cacheBlur: true,
  );
}

/// 账号页容器（[ContainerTransformRoute] 的 `followAppearance`）的整页背景和底色：
/// - 壁纸模式：容器里垫壁纸层 + 壁纸版原样的收回底色（写死 `0xFF080A0D`，不随主题）；
/// - 其它外观：不垫壁纸层 + 主题页面底色（主题版原样，跟随主题）。
({Widget? background, Color pageBackground}) routeAccountBackdrop(
  BuildContext context,
) {
  if (wallpaperMode) {
    return (
      background: const WallpaperBackground(cacheBlur: true),
      pageBackground: const Color(0xFF080A0D),
    );
  }
  return (
    background: null,
    pageBackground: Theme.of(context).scaffoldBackgroundColor,
  );
}

/// 容器展开时容器的描边和结霜模糊，按**当前外观**取（与对应外观原来的取值一致）：
/// - 壁纸模式：不描边；结霜跟随用户的卡片模糊设置（[sourceBlurSigma] 没给时）；
/// - 其它外观：深色配色青色、浅色白色描边；结霜固定 10（主题版没有卡片模糊设置项）。
({Color stroke, double frostSigma}) routeContainerMaterial(
  BuildContext context, {
  required Color? sourceBorderColor,
  double sourceBlurSigma = 0,
}) {
  if (wallpaperMode) {
    return (
      stroke: sourceBorderColor ?? Colors.transparent,
      frostSigma: sourceBlurSigma > 0.01
          ? sourceBlurSigma
          : kFixedGlassBlurSigma,
    );
  }
  final Color pageBackground = Theme.of(context).scaffoldBackgroundColor;
  return (
    stroke:
        sourceBorderColor ??
        (pageBackground.computeLuminance() < 0.2
            ? CyberColors.cyan.withValues(alpha: 0.2)
            : Colors.white),
    frostSigma: 10,
  );
}
