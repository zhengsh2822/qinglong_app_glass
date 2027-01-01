import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/base/sp_const.dart';

/// 旧毛玻璃兼容外壳（2027-01-01 起**全局禁用高斯模糊**）。
///
/// 按用户拍板彻底去掉旧毛玻璃能力：本组件保留构造参数仅为不破坏历史调用签名，
/// 内部**永不生成 `BackdropFilter`、永不做滚动 `toImage` 截图回读**：
/// - [forceOpaqueSolid] = true：固定不透明黑/白底；
/// - [sigma] <= 0：纯色卡底色（[cardSolidColor]）；
/// - [sigma] > 0（旧毛玻璃调用）：使用非模糊的半透明深色/浅色着色层代替（零离屏模糊开销）。
class OptimizedFrostedGlass extends ConsumerWidget {
  final Widget child;
  final double sigma;
  final Color tintColor;
  final BorderRadius? borderRadius;

  /// 旧滚动截图缓存参数：仅为签名兼容保留，已废弃不再截图。
  final bool enableScrollCache;
  final bool forceOpaqueSolid;
  final AppCornerStyle cornerStyle;

  const OptimizedFrostedGlass({
    super.key,
    required this.child,
    this.sigma = 4,
    this.tintColor = const Color(0x26FFFFFF),
    this.borderRadius,
    this.enableScrollCache = false,
    this.forceOpaqueSolid = false,
    this.cornerStyle = AppCornerStyle.continuous,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider).themeMode;
    final isDark = themeMode == modeDark || ref.watch(themeProvider).usesCyberPalette;

    final Color fill;
    if (forceOpaqueSolid) {
      fill = isDark ? Colors.black : Colors.white;
    } else if (sigma <= 0) {
      fill = cardSolidColor(isDark: isDark);
    } else {
      // 旧毛玻璃调用的兜底：非模糊半透明色层，不产生任何 BackdropFilter 离屏纹理
      fill = tintColor.a > 0.08
          ? tintColor
          : (isDark ? const Color(0x591B1D24) : const Color(0xB8FFFFFF));
    }

    final BorderRadius br = borderRadius ?? BorderRadius.zero;
    return RepaintBoundary(
      child: _clipCorner(
        br,
        ColoredBox(color: fill, child: child),
      ),
    );
  }

  Widget _clipCorner(BorderRadius br, Widget child) {
    if (br == BorderRadius.zero) return child;
    if (cornerStyle == AppCornerStyle.continuous) {
      return ClipRSuperellipse(borderRadius: br, child: child);
    }
    return ClipRRect(borderRadius: br, child: child);
  }
}

/// 卡片纯色模式：卡片样式开关切到「纯色卡」（`spCardGlassEnabled` = false）时返回 true。
bool isCardSolidMode() {
  return !isCardGlassModeEnabledSync();
}

/// 卡片纯色背景：颜色可自定义，整体 × 不透明度。
Color cardSolidColor({required bool isDark}) {
  final opacity = SpUtil.getDouble(
    spCardSolidOpacity,
    defValue: 0.45,
  ).clamp(0.0, 1.0);
  final custom = SpUtil.getInt(spCardSolidColor, defValue: -1);
  final Color base =
      custom >= 0 ? Color(custom) : (isDark ? Colors.black : Colors.white);
  return base.withValues(alpha: opacity);
}
