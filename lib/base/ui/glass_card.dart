import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';

/// 通用透明毛玻璃卡片组件。
///
/// 设计要点：
/// - 使用 [BackdropFilter] 实现真正的高斯模糊，能透过卡片看到壁纸
/// - 卡片背景为半透明色（不透明度由主题决定），保证文字可读性
/// - 圆角默认 18（与 [AppleColors.radiusCard] 一致）
/// - 顶部 1px 高光边模拟玻璃边缘的光线反射
/// - 柔和阴影传达层级深度
///
/// 主题适配：
/// - 浅色主题（light/white）：白色 70% 不透明 + 浅灰边框
/// - 暗色主题（cyber/dark）：深色 50% 不透明 + 青色微光边框
///
/// 性能要点：
/// - 使用 [OptimizedFrostedGlass]：ClipRect(hardEdge) 限制模糊区域 +
///   RepaintBoundary 隔离重绘 + sigma ≤10 + 可选滚动缓存
/// - sigma 默认 10，列表场景建议 ≤10 以保证滚动流畅
class GlassCard extends ConsumerWidget {
  final Widget child;
  final EdgeInsets? margin;
  final EdgeInsets? padding;
  final double radius;
  final double sigma;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  /// 是否启用滚动缓存（用于列表中的卡片，滚动期间用静态缓存图替代实时模糊）
  final bool enableScrollCache;

  /// 强制 100% 不透明固定纯色（供弹窗使用，透传给 OptimizedFrostedGlass）
  final bool forceOpaqueSolid;

  /// 圆角曲线类型（默认连续曲率 G2）
  final AppCornerStyle cornerStyle;

  /// 顶部高光的强度（深色配色 / 浅色配色），列表项版略淡，见 [GlassListItemCard]
  final double highlightAlphaDark;
  final double highlightAlphaLight;

  const GlassCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.radius = AppleColors.radiusCard,
    this.sigma = 4,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.boxShadow,
    this.onTap,
    this.borderRadius,
    this.enableScrollCache = false,
    this.forceOpaqueSolid = false,
    this.cornerStyle = AppCornerStyle.continuous,
    this.highlightAlphaDark = 0.06,
    this.highlightAlphaLight = 0.18,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider).themeMode;
    // 壁纸模式恒为深色配色（ADR-0002），和赛博一样按深色取值
    final isDark =
        themeMode == modeDark || ref.watch(themeProvider).usesCyberPalette;
    final bool wallpaper = ref.watch(themeProvider.select((t) => t.isWallpaper));
    final br = borderRadius ?? BorderRadius.circular(radius);
    final bool cardGlass = ref.watch(cardGlassEnabledProvider);

    // 壁纸毛玻璃卡（开关开启、非 forceOpaqueSolid）：demo 同款 prism 清透棱镜外壳并去青色描边；
    // 纯色卡（开关关闭）、forceOpaqueSolid 或非壁纸外观保持原逻辑不变。
    if (wallpaper && !forceOpaqueSolid && cardGlass) {
      final ShapeBorder innerShape = appCornerBorder(
        borderRadius: br,
        style: cornerStyle,
      );
      final Widget innerContent = onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                customBorder: innerShape,
                child: child,
              ),
            )
          : child;
      return Container(
        margin: margin,
        child: PrismLiquidCardShell(
          borderRadius: br,
          padding: padding,
          child: innerContent,
        ),
      );
    }

    // 壁纸纯色卡强制 sigma=0 走 cardSolidColor（不依赖旧模糊滑块 SP）；其它外观仍用组件 sigma 参数
    final double effectiveSigma = (wallpaper && !forceOpaqueSolid && !cardGlass)
        ? 0
        : sigma;
    // 全透明，仅保留 BackdropFilter 高斯模糊
    final effectiveColor = color ?? Colors.transparent;
    final effectiveBorder = borderColor ?? CyberColors.cardStroke;
    final ShapeBorder shape = appCornerBorder(
      borderRadius: br,
      style: cornerStyle,
      side: BorderSide(color: effectiveBorder, width: borderWidth),
    );

    return Container(
      margin: margin,
      child: OptimizedFrostedGlass(
        sigma: effectiveSigma,
        tintColor: Colors.transparent,
        borderRadius: br,
        cornerStyle: cornerStyle,
        enableScrollCache: enableScrollCache,
        forceOpaqueSolid: forceOpaqueSolid,
        child: Container(
          decoration: ShapeDecoration(
            shape: shape,
            // 底色由外层 OptimizedFrostedGlass 提供；ShapeDecoration 不可同时传非空 color 与 gradient
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(
                  alpha: isDark ? highlightAlphaDark : highlightAlphaLight,
                ),
                Colors.white.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.15],
            ),
          ),
          padding: padding,
          child: onTap != null
              ? Material(
                  color: effectiveColor,
                  child: InkWell(
                    onTap: onTap,
                    customBorder: shape,
                    child: child,
                  ),
                )
              : (color != null ? ColoredBox(color: effectiveColor, child: child) : child),
        ),
      ),
    );
  }
}

/// 列表项毛玻璃卡片：[GlassCard] 的列表版——默认左右边距 15，顶部高光略淡
/// （深色配色 0.05 / 浅色配色 0.15），其余和 GlassCard 完全一样。
///
/// 用于登录页历史账号、账号排序、脚本历史等列表；壁纸模式下透过卡片能看到壁纸，
/// 模糊值跟随卡片模糊设置（没设过就是 [sigma]），支持 [onTap]（自动包 Material+InkWell）。
class GlassListItemCard extends GlassCard {
  const GlassListItemCard({
    super.key,
    required super.child,
    EdgeInsets? margin,
    super.padding,
    super.radius = AppleColors.radiusCard,
    super.sigma = 4,
    super.onTap,
    super.cornerStyle = AppCornerStyle.continuous,
  }) : super(
         margin: margin ?? const EdgeInsets.symmetric(horizontal: 15),
         highlightAlphaDark: 0.05,
         highlightAlphaLight: 0.15,
       );
}

/// 页面级高斯模糊背景层。
///
/// 用于定时任务/环境变量/配置文件/依赖管理等列表页面，
/// 在壁纸之上、内容之下加一层高斯模糊 + 半透明底色，
/// 让页面不会全透明（壁纸过于清晰影响内容可读性）。
///
/// 用法：包裹在 Scaffold body 外层
/// ```dart
/// body: GlassPageBackground(
///   child: NestedScrollView(...),
/// ),
/// ```
///
/// 性能要点：
/// - sigma 默认 8，列表场景够用且不影响滚动流畅度
/// - 用 Stack 分层：底层 BackdropFilter 模糊壁纸，上层放实际内容
///   内容不被模糊，只有背景壁纸被模糊
class GlassPageBackground extends StatelessWidget {
  final Widget child;
  final double sigma;
  final Color? color;

  const GlassPageBackground({
    super.key,
    required this.child,
    this.sigma = 4,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    // 不使用 BackdropFilter：BackdropFilter 会跨路由采样下层页面内容，
    // 导致下层路由也被模糊。壁纸模糊已由 WallpaperPageRoute 中的
    // WallpaperBackground(overrideBlurSigma) 在路由级别完成，
    // 这里只需提供半透明底色即可。
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: color ?? Colors.transparent)),
        child,
      ],
    );
  }
}

/// 顶部 AppBar 区域的毛玻璃容器。
///
/// 用于替代原项目 [QlAppBar] 中的纯色 appBarBg 渐变，
/// 实现"顶部色块也使用透明毛玻璃"的需求。
class GlassAppBarContainer extends ConsumerWidget {
  final Widget child;
  final double sigma;

  const GlassAppBarContainer({super.key, required this.child, this.sigma = 4});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider).themeMode;
    final isDark =
        themeMode == modeDark || ref.watch(themeProvider).usesCyberPalette;
    // 旧高斯模糊已移除：顶部 AppBar 用高不透明主题色底保证可读性，零 BackdropFilter 离屏采样
    return ColoredBox(
      color: isDark ? const Color(0xD914171C) : const Color(0xF5FFFFFF),
      child: child,
    );
  }
}
