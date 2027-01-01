import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as prism;

import 'package:qinglong_app/base/ui/wallpaper_background.dart';

/// 纯文案二级页的整页磨砂壁纸背景：单独使用 prism 的模糊能力（`blur`），
/// 不使用旧 `BackdropFilter` / `ImageFilter.blur` / `ImageFiltered`，也不只是纯色压暗。
///
/// 实现要点：
/// - 底层放清晰 [WallpaperBackground]（含 `tintColor` 与最低 0.28 暗蒙层），保证壁纸不透明、
///   遮住下层路由；prism 的模糊直接对这张调暗后的壁纸采样；
/// - 上层铺满一块 `prism.LiquidGlass`（`borderRadius: BorderRadius.zero`、空 child），
///   样式只开 `blur`、关闭全部玻璃框特征（`rim/refraction/hairline/dispersion/endShade` 全 0、
///   `tint` 全透明、`saturation: 1`、`brightness: 1`、`contrast: 0`），视觉上就是磨砂壁纸本身，
///   没有玻璃边框、没有棱镜折光边；
/// - 共享根部 `PrismLiquidBackdropHost` 的下采样背景图集与预模糊 band：高斯模糊在宿主图集层
///   只算一次，像素着色器只采样预模糊后的纹理，不在每个像素重跑全屏模糊；
/// - 这是「页面底层壁纸背景板」，上方直接放页面文字/内容，不属于「在 prism 卡片上再叠一层 prism」。
class PrismBlurBackdrop extends StatelessWidget {
  const PrismBlurBackdrop({
    super.key,
    this.blurSigma = 6.0,
    this.tintColor,
  });

  /// prism 模糊 sigma（沿用原二级页 `_wallpaperBlurSigma = 6`）。
  final double blurSigma;

  /// 壁纸上的染色层（如 `CyberColors.bg` alpha 0.50），在模糊采样之前作用于壁纸。
  final Color? tintColor;

  /// 纯模糊样式：只保留 `blur`，无任何描边/折射/高光/色散。
  static prism.LiquidGlassStyle blurOnlyStyle(double blurSigma) {
    return prism.LiquidGlassStyle(
      tint: Colors.transparent,
      contrast: 0,
      blur: blurSigma,
      haze: 0,
      hazeBlur: 0,
      refraction: 0,
      bevel: 0,
      saturation: 1,
      brightness: 1,
      rim: 0,
      rimWidth: 0,
      rimTail: 0,
      rimFocus: 0,
      rimAdded: 0,
      endShade: 0,
      dispersion: 0,
      rimBlur: 0,
      hairline: 0,
      hairlineSide: 0,
      rimSaturation: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: WallpaperBackground(
            overrideBlurTint: tintColor,
            cacheBlur: true,
          ),
        ),
        Positioned.fill(
          child: prism.LiquidGlass(
            style: blurOnlyStyle(blurSigma),
            borderRadius: BorderRadius.zero,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
