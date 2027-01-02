import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:prism_ui/color_scheme.dart' as prism_cs;
import 'package:prism_ui/theme_data.dart' as prism_theme;

import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';

/// 标记一棵子树已经处于 prism 玻璃面（[PrismLiquidCardShell]）内部的只读作用域。
///
/// 用途：落实「不能在 prism 样式上再叠加一层」。输入框等子组件通过
/// [PrismSurfaceScope.isInside] 判断外层是否已有 prism 玻璃面：
/// - 已在 prism 面内 → 内部元素用纯色块，不再叠一层玻璃；
/// - 不在 prism 面内 → 该元素自身只有一层 prism，可保留 prism 玻璃样式。
class PrismSurfaceScope extends InheritedWidget {
  const PrismSurfaceScope({super.key, required super.child});

  static bool isInside(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<PrismSurfaceScope>() !=
        null;
  }

  @override
  bool updateShouldNotify(PrismSurfaceScope oldWidget) => false;
}

/// 壁纸模式统一 prism 清透棱镜卡片外壳（Demo 方案 A 同款 `prism.LiquidGlass` + `LiquidGlassStyle.regular`）。
///
/// 设计约束（按用户 2027-01-01 拍板）：
/// - 只用于壁纸模式毛玻璃卡（调用方保证在 `wallpaper && sigma > 0` 时调用），纯色卡与非壁纸卡片不经过本组件；
/// - **不画外圈青色 `cardStroke` 描边、不叠额外白渐变或填色**，只保留 prism 原生柔和折光边与清透玻璃质感；
/// - 必须在 `main.dart` 根部的 `PrismLiquidBackdropHost` 子树内使用：多张卡片与底栏共享同一个
///   `LiquidGlassHost` 下采样背景图集（不在卡片内各自套 `LiquidGlassHost`，避免碎片化采样损害性能）；
/// - 不覆盖卡片内部的 `DefaultTextStyle`，并还原调用方 `IconTheme`，保证业务卡片内部文字、图标样式完全不变。
class PrismLiquidCardShell extends ConsumerWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double? width;

  const PrismLiquidCardShell({
    super.key,
    required this.child,
    this.borderRadius,
    this.radius = AppleColors.radiusCard,
    this.padding,
    this.width,
  });

  /// 卡片液态玻璃棱镜样式：用户在调参 Demo 实机调定的最新参数
  /// （2027-01-02 新调版：saturation 2.51 / rimAdded 0.40 / brightness 1.15 / refraction 50.25，
  /// rimSaturation 0.50 与 tint alpha 0.50 不变——实测 rimSaturation 1.00 会让边缘高光 100% 取
  /// 折射壁纸色，在 K80 至尊版（Mali-G925 + 蓝色壁纸）形成青蓝色亮边，改回 0.50 后已恢复正常）。
  ///
  /// 基准 `regular`，按用户给出的完整参数列表原样写入（含 `blur: 2.50, haze: 0.00,
  /// hazeBlur: 0.00`，`steadyFrost: false` 在组件处显式指定）。
  static prism.LiquidGlassStyle cardGlassStyle(
    prism_cs.ColorScheme cs,
    bool dark,
  ) {
    final base = prism.LiquidGlassStyle.regular(cs);
    return base.copyWith(
      tint: base.tint.withValues(alpha: 0.50),
      blur: 2.50,
      haze: 0.00,
      hazeBlur: 0.00,
      saturation: 2.51,
      rim: 0.60,
      rimSaturation: 0.50,
      rimAdded: 0.40,
      rimWidth: 1.80,
      rimFocus: 1.00,
      rimTail: 0.17,
      brightness: 1.15,
      contrast: -0.40,
      refraction: 50.25,
      bevel: 20.00,
      hairline: 0.00,
      hairlineSide: 0.75,
      dispersion: 0.00,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color primaryColor = ref.watch(
      themeProvider.select((t) => t.primaryColor),
    );
    final bool dark = ref.watch(
      themeProvider.select(
        (t) => t.themeMode == modeDark || t.usesCyberPalette,
      ),
    );
    final BorderRadius br = borderRadius ?? BorderRadius.circular(radius);
    final prism_cs.ColorScheme cs = prism_cs.ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: dark ? Brightness.dark : Brightness.light,
      style: prism.ColorStyle.vivid,
    ).copyWith(primary: primaryColor);

    // prism.Theme 内部会包一层它自己的 IconTheme；这里保存并在内层还原调用方 IconTheme，避免影响卡片内图标。
    final IconThemeData outerIconTheme = IconTheme.of(context);

    Widget inner = padding != null
        ? Padding(padding: padding!, child: child)
        : child;
    if (width != null) {
      inner = SizedBox(width: width, child: inner);
    }

    final Widget glass = prism.LiquidGlass(
      style: cardGlassStyle(cs, dark),
      borderRadius: br,
      steadyFrost: false,
      child: inner,
    );

    // 自动标记子树处于 prism 玻璃面内：内部输入框等自动改纯色块，避免「prism 叠 prism」
    return PrismSurfaceScope(
      child: prism_theme.Theme(
        data: prism.ThemeData(
          colorScheme: cs,
          brightness: dark ? Brightness.dark : Brightness.light,
          fontFamily: 'MiSans',
        ),
        child: IconTheme(data: outerIconTheme, child: glass),
      ),
    );
  }
}
