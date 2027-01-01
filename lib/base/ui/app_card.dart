import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';
import 'package:qinglong_app/base/ui/settings_widgets.dart';

/// 页面里重复出现的「卡片外壳 / 页面背景层」的统一入口。
///
/// 各页原来都自己写一遍 `wallpaperMode ? GlassCard(...) : OtherPageCard.continuous(...)`
/// （`_shellCard` / `_editionCard` / `_pageBackground` 十几份），这里收成三个组件；
/// 按外观取外壳的事只在组件里做一次，页面不再判断外观。

/// 卡片外壳：壁纸模式用毛玻璃 [GlassCard]（透过卡片能看到壁纸），其它外观用主题版的
/// [OtherPageCard.continuous]（赛博发光 / 浅色实色由它自己按外观取）。
class AppCard extends ConsumerWidget {
  const AppCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.sigma = 4,
    this.radius = AppleColors.radiusCard,
    this.onTap,
  }) : listItem = false;

  /// 列表项版：壁纸模式用 [GlassListItemCard]（和 [GlassCard] 只差顶部高光略淡，默认左右边距 15）
  const AppCard.listItem({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.sigma = 4,
    this.radius = AppleColors.radiusCard,
    this.onTap,
  }) : listItem = true;

  final Widget child;
  final EdgeInsets? margin;
  final EdgeInsets? padding;

  /// 壁纸模式下毛玻璃的模糊值（用户在「模糊调节」里设过则以设置为准）
  final double sigma;

  /// 壁纸模式下毛玻璃的圆角
  final double radius;
  final VoidCallback? onTap;

  /// 是否列表项版（见 [AppCard.listItem]）
  final bool listItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    if (wallpaper) {
      if (listItem) {
        return GlassListItemCard(
          margin: margin,
          padding: padding,
          sigma: sigma,
          radius: radius,
          onTap: onTap,
          child: child,
        );
      }
      return GlassCard(
        margin: margin,
        padding: padding,
        sigma: sigma,
        radius: radius,
        onTap: onTap,
        child: child,
      );
    }
    // 非壁纸分支的默认边距必须与壁纸分支对齐：
    // - 普通卡：壁纸 [GlassCard] 默认无边距（0）→ 非壁纸也默认 0，由页面列表 padding 统一留白；
    // - 列表项卡：壁纸 [GlassListItemCard] 默认左右 15 → 非壁纸同样默认左右 15。
    // 之前直接透传 null 会落到 [OtherPageCard] 默认左右 16，导致无显式 margin 的页面
    // （如 AI 设置页下拉卡）在非壁纸模式比其它控件多缩进 16dp。
    final EdgeInsets resolvedMargin =
        margin ??
        (listItem
            ? const EdgeInsets.symmetric(horizontal: 15)
            : EdgeInsets.zero);
    return OtherPageCard.continuous(
      margin: resolvedMargin,
      padding: padding,
      onTap: onTap,
      child: child,
    );
  }
}

/// 设置页的分组卡片：壁纸模式用 [SettingsCard]（毛玻璃、模糊 10、圆角 18、默认左右边距 15），
/// 其它外观用主题版卡片。
class AppSettingsCard extends ConsumerWidget {
  const AppSettingsCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    if (wallpaper) {
      return SettingsCard(padding: padding, child: child);
    }
    // 与壁纸分支 [SettingsCard] 的默认左右边距（15）保持一致，避免两种外观卡片宽度差 1dp
    return OtherPageCard.continuous(
      margin: const EdgeInsets.symmetric(horizontal: 15),
      padding: padding,
      child: child,
    );
  }
}

/// 页面背景层：壁纸模式垫一层 [GlassPageBackground]（页面自身底色透明），其它外观原样透传。
class AppPageBackground extends ConsumerWidget {
  const AppPageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    return wallpaper ? GlassPageBackground(child: child) : child;
  }
}
