import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/services/wallpaper_service.dart';

/// 可复用的壁纸背景组件（已去除壁纸高斯模糊层：清晰壁纸原图 + 柔光暗蒙层）。
///
/// 原因：全屏 `ImageFiltered(ImageFilter.blur)` 产生 `ImageFilterLayer` 离屏纹理，不仅自身耗 GPU，
/// 还会让上方 prism `LiquidGlassHost` 背景捕获额外处理离屏层导致掉帧。按用户拍板去掉壁纸模糊；
/// 不改写用户存储的 `dimOpacity`，仅在渲染层将暗蒙层下限设为 0.28 保证文字可读。
/// [overrideBlurSigma] 仅为兼容旧调用签名保留，已不生效。
class WallpaperBackground extends StatelessWidget {
  /// 已废弃：壁纸模糊已全局移除（仅为兼容构造签名保留）。
  final double? overrideBlurSigma;
  final Color? overrideBlurTint;
  final bool? cacheBlur;

  const WallpaperBackground({
    super.key,
    this.overrideBlurSigma,
    this.overrideBlurTint,
    this.cacheBlur,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width.toInt();
    final decodeWidth = (screenWidth * 2).clamp(720, 2160);
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: WallpaperService.instance,
        builder: (_, __) => _buildLayered(decodeWidth),
      ),
    );
  }

  Widget _buildLayered(int decodeWidth) {
    final svc = WallpaperService.instance;
    final cfg = svc.config;
    final Widget crispBase = _buildBase(cfg, decodeWidth);
    final bool useCache = cacheBlur ?? true;
    final Widget bgLayer = useCache ? RepaintBoundary(child: crispBase) : crispBase;
    final double effectiveDim = cfg.dimOpacity < 0.28 ? 0.28 : cfg.dimOpacity;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: bgLayer),
        if (overrideBlurTint != null)
          Positioned.fill(child: ColoredBox(color: overrideBlurTint!)),
        if (effectiveDim > 0)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: effectiveDim.clamp(0.0, 1.0)),
            ),
          ),
      ],
    );
  }

  Widget _buildBase(WallpaperConfig cfg, int decodeWidth) {
    switch (cfg.type) {
      case WallpaperType.gradient:
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: WallpaperService.instance.currentGradient,
          ),
        );
      case WallpaperType.solid:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colorFromInt(cfg.solidColor),
          ),
        );
      case WallpaperType.local:
        final file = WallpaperService.instance.localImageFile;
        if (file == null) {
          // 文件丢失，回退到默认渐变
          return const DecoratedBox(
            decoration: BoxDecoration(gradient: PresetGradients.defaultGradient),
          );
        }
        return Image.file(
          file,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          cacheWidth: decodeWidth,
        );
      case WallpaperType.network:
        final url = cfg.networkUrl;
        if (url == null || url.isEmpty || !isHttpUrl(url)) {
          return const DecoratedBox(
            decoration: BoxDecoration(gradient: PresetGradients.defaultGradient),
          );
        }
        // 优先用本地缓存文件（下载完成后切换为 Image.file，加载快且离线可用）
        final cached = WallpaperService.instance.networkCachedFile;
        if (cached != null) {
          return Image.file(
            cached,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: decodeWidth,
          );
        }
        // 下载中：用 Image.network 实时预览，loading/error 时回退默认渐变
        return Image.network(
          url,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          cacheWidth: decodeWidth,
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return const DecoratedBox(
              decoration: BoxDecoration(gradient: PresetGradients.defaultGradient),
            );
          },
          errorBuilder: (_, __, ___) => const DecoratedBox(
            decoration: BoxDecoration(gradient: PresetGradients.defaultGradient),
          ),
        );
    }
  }
}
