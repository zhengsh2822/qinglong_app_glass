import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as prism;
import 'package:prism_ui/color_scheme.dart' as prism_cs;
import 'package:prism_ui/icons/glyph.dart' as pi;
import 'package:prism_ui/theme_data.dart' as prism_theme;

import 'package:qinglong_app/base/ui/spring_sheet.dart' show cappedBottomInset;

/// 与 prism NavigationDock 原生透镜一致的切页弹簧参数（400ms / bounce 0.15），
/// 用于驱动主页页面景深轨道与底栏透镜同步。
final SpringDescription kPrismDockTravelSpring =
    SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 400),
      bounce: 0.15,
    );

// 以下 4 个字形由本机 Flutter `materialicons-regular.otf` 按 `Icons.*_outlined` 的精确
// codePoint 提取（UPM=512 精确映射到 24 网格），像素 IoU 与原生 `Icon` 达 0.95~0.99。
const pi.Glyph _glyphScheduleOutlined = pi.Glyph([
  pi.GlyphPath(
    'M12 2.02C6.47 2.02 2.02 6.47 2.02 12C2.02 17.53 6.47 21.98 12 21.98C17.53 21.98 21.98 17.53 21.98 12C21.98 6.47 17.53 2.02 12 2.02ZM12 20.02C7.59 20.02 3.98 16.41 3.98 12C3.98 7.59 7.59 3.98 12 3.98C16.41 3.98 20.02 7.59 20.02 12C20.02 16.41 16.41 20.02 12 20.02ZM12.52 6.98H11.02V12.98L16.27 16.17L17.02 14.91L12.52 12.23V6.98Z',
    role: pi.GlyphRole.body,
    solid: true,
  ),
]);

const pi.Glyph _glyphSettingsEthernetOutlined = pi.Glyph([
  pi.GlyphPath(
    'M7.78 6.75 6.23 5.48 0.8 12 6.23 18.52 7.78 17.25 3.42 12 7.78 6.75ZM6.98 12.98H9V11.02H6.98V12.98ZM17.02 11.02H15V12.98H17.02V11.02ZM11.02 12.98H12.98V11.02H11.02V12.98ZM17.77 5.48 16.22 6.75 20.58 12 16.22 17.25 17.77 18.52 23.2 12 17.77 5.48Z',
    role: pi.GlyphRole.body,
    solid: true,
  ),
]);

const pi.Glyph _glyphDescriptionOutlined = pi.Glyph([
  pi.GlyphPath(
    'M8.02 15.98H15.98V18H8.02V15.98ZM8.02 12H15.98V14.02H8.02V12ZM14.02 2.02H6C4.92 2.02 3.98 2.91 3.98 3.98V20.02C3.98 21.09 4.88 21.98 6 21.98H18C19.08 21.98 20.02 21.09 20.02 20.02V8.02L14.02 2.02ZM18 20.02H6V3.98H12.98V9H18V20.02Z',
    role: pi.GlyphRole.body,
    solid: true,
  ),
]);

const pi.Glyph _glyphPersonOutlined = pi.Glyph([
  pi.GlyphPath(
    'M12 5.91C13.17 5.91 14.11 6.84 14.11 8.02C14.11 9.14 13.17 10.08 12 10.08C10.83 10.08 9.89 9.14 9.89 8.02C9.89 6.84 10.83 5.91 12 5.91ZM12 14.91C14.95 14.91 18.09 16.36 18.09 17.02V18.09H5.91V17.02C5.91 16.36 9.05 14.91 12 14.91ZM12 3.98C9.8 3.98 8.02 5.81 8.02 8.02C8.02 10.22 9.8 12 12 12C14.2 12 15.98 10.22 15.98 8.02C15.98 5.81 14.2 3.98 12 3.98ZM12 12.98C9.33 12.98 3.98 14.34 3.98 17.02V20.02H20.02V17.02C20.02 14.34 14.67 12.98 12 12.98Z',
    role: pi.GlyphRole.body,
    solid: true,
  ),
]);

/// 供测试与外部复用的原版 outlined 图标字形列表。
const List<pi.Glyph> kProjectDockOutlinedGlyphs = <pi.Glyph>[
  _glyphScheduleOutlined,
  _glyphSettingsEthernetOutlined,
  _glyphDescriptionOutlined,
  _glyphPersonOutlined,
];

/// prism 底栏条目数据（与原生 `NavigationDockDestination` 解耦，便于复用与测试）。
class PrismLiquidDockItem {
  final pi.Glyph glyph;
  final String label;

  const PrismLiquidDockItem({required this.glyph, required this.label});
}

/// 项目默认 4 个底栏条目（标签与原底栏一致）。
const List<PrismLiquidDockItem> kDefaultPrismDockItems = <PrismLiquidDockItem>[
  PrismLiquidDockItem(glyph: _glyphScheduleOutlined, label: '定时任务'),
  PrismLiquidDockItem(glyph: _glyphSettingsEthernetOutlined, label: '环境变量'),
  PrismLiquidDockItem(glyph: _glyphDescriptionOutlined, label: '配置文件'),
  PrismLiquidDockItem(glyph: _glyphPersonOutlined, label: '我的'),
];

/// prism 液态玻璃共享背景捕获宿主（仅挂 `LiquidGlassScope` + `LiquidGlassHost`）。
///
/// 注意两点（已核对 prism_ui 源码 `liquid_glass_capture.dart`）：
/// 1. `LiquidGlassHost` 的背景回放以宿主 Layer 子树为边界，因此必须同时包住
///    底栏下方要折射的内容（全局壁纸层 + 页面列表）与底栏本身，只包底栏会采不到背景；
/// 2. 本宿主**不挂** `prism.Theme` / `IconTheme` / `DefaultTextStyle`，对子树内的
///    Material 页面与现有卡片零样式污染，也不额外引入 `RepaintBoundary` 截图层。
/// 全局「毛玻璃效果」关闭时，底栏自身的 `LiquidGlassScope(enabled: false)` 会阻止玻璃层创建，
/// 此时宿主找不到任何玻璃 pane，背景快照次数为 0。
class PrismLiquidBackdropHost extends StatelessWidget {
  final Widget child;

  const PrismLiquidBackdropHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return prism.LiquidGlassScope(
      enabled: true,
      quality: prism.LiquidGlassQuality.ultra,
      child: prism.LiquidGlassHost(enabled: true, child: child),
    );
  }
}

/// 方案 A 可复用液态玻璃底栏：100% 原生 `prism.NavigationDock` + 项目原版精确轮廓字形。
///
/// 集成规范：
/// - 必须在 [PrismLiquidBackdropHost] 子树内使用（才能折射下方壁纸与卡片）；
/// - 未选中图标/标签颜色 = [unselectedColor]，选中高亮（透镜内 lit 色）= [selectedColor]（项目主色青）；
/// - 标签字重通过 [labelFontWeight] 跟随全局字重设置；选中不切换实心图标（按用户审美定案）；
/// - [blurEnabled] 跟随全局毛玻璃开关：关闭时底栏走 prism 非玻璃实色回退，不建立背景采样；
/// - 底部安全区复用项目统一的 [cappedBottomInset] 封顶规则，兼容安卓手势小白条与三键导航。
class PrismLiquidDock extends StatelessWidget {
  final List<PrismLiquidDockItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final ValueChanged<int>? onReselected;
  final Color selectedColor;
  final Color unselectedColor;
  final bool dark;
  final bool blurEnabled;
  final FontWeight labelFontWeight;
  final String? fontFamily;

  /// 是否壁纸模式：壁纸模式使用 prism 原生 `pill` 底栏样式（已拍板不动）；
  /// 非壁纸（颜色模式）默认使用 [nonWallpaperBarGlassStyle] 清透液态样式，避免原生浅色 `pill`
  /// 的奶白厚膜与 `hairline` 灰色细描边显得像普通灰框。
  final bool wallpaper;

  const PrismLiquidDock({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.selectedColor,
    required this.unselectedColor,
    this.items = kDefaultPrismDockItems,
    this.onReselected,
    this.dark = false,
    this.blurEnabled = true,
    this.labelFontWeight = FontWeight.w500,
    this.fontFamily = 'MiSans',
    this.wallpaper = true,
  });

  /// 非壁纸浅色底栏的柔和外阴影（iOS 风格宽软投影 + 接触阴影，由 `LiquidGlass(shadows:)` 画在玻璃外部）。
  ///
  /// prism 原生只在非玻璃实色分支画 `dockShadows`，玻璃分支默认阴影为空；浅色白底白卡上玻璃没有阴影会分不清边界。
  static const List<BoxShadow> nonWallpaperLightBarShadows = [
    BoxShadow(color: Color(0x24000000), blurRadius: 22, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2)),
  ];

  /// 非壁纸（颜色模式）底栏液态玻璃样式：**沿用原生 `pill` 的模糊/雾感与底色浓度**
  /// （`blur: 0, haze: 0.72, hazeBlur: 15.6` 不另设模糊值，`tint` 保持原生 `0.576` 不透明度），深色原样返回原生 `pill`；
  /// 浅色样式仅去掉原生 `hairline: 0.35` 灰色细描边，保留外阴影勾勒边界。
  ///
  /// 注：曾因防白卡透字把浅色 `tint` 浓度提到 0.76，结果奶白膜过厚导致浅色模式看着像纯色板（2027-01-01 用户反馈），
  /// 现已调回原生 `pill` 的 `tint`，让下方卡片与色彩柔和透出，恢复通透液态玻璃感。
  static prism.LiquidGlassStyle nonWallpaperBarGlassStyle(
    prism_cs.ColorScheme cs,
    bool dark,
  ) {
    final base = prism.LiquidGlassStyle.pill(cs);
    if (dark) return base;
    return base.copyWith(
      hairline: 0,
      hairlineSide: 0,
    );
  }

  static const ValueKey<String> dockKey = ValueKey<String>(
    'formal_prism_navigation_dock',
  );

  @override
  Widget build(BuildContext context) {
    final int safeIndex = items.isEmpty
        ? 0
        : selectedIndex.clamp(0, items.length - 1).toInt();
    final Brightness brightness = dark ? Brightness.dark : Brightness.light;
    final prism_cs.ColorScheme baseCs = prism_cs.ColorScheme.fromSeed(
      seedColor: selectedColor,
      brightness: brightness,
      style: prism.ColorStyle.vivid,
    ).copyWith(primary: selectedColor, onSurfaceVariant: unselectedColor);
    // 浅色非壁纸选中底片（prism 内部 `_Lens` platter 取 `secondary` 色相、tint alpha 0.85）：
    // 用中性灰作为 secondary 可让它呈干净 iOS 浅灰胶囊，而不是高饱和浅青色圆饼。壁纸/深色保持原 secondary。
    final prism_cs.ColorScheme cs = (!wallpaper && !dark)
        ? baseCs.copyWith(secondary: const Color(0xFF808080))
        : baseCs;

    // 与底部弹层共用同一封顶规则；NavigationDock 内部底边距取 max(21, padding.bottom)。
    final EdgeInsets mediaPadding = MediaQuery.of(context).padding;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        padding: mediaPadding.copyWith(
          bottom: cappedBottomInset(mediaPadding.bottom),
        ),
      ),
      child: prism_theme.Theme(
        data: prism.ThemeData(
          colorScheme: cs,
          brightness: brightness,
          fontFamily: fontFamily,
          scaffoldBackgroundColor: dark ? Colors.black : Colors.white,
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 10,
            color: unselectedColor,
            fontWeight: labelFontWeight,
            decoration: TextDecoration.none,
            decorationColor: Colors.transparent,
            decorationStyle: TextDecorationStyle.solid,
          ),
          child: prism.LiquidGlassScope(
            enabled: blurEnabled,
            quality: prism.LiquidGlassQuality.ultra,
            child: prism.NavigationDock(
              key: dockKey,
              destinations: [
                for (final item in items)
                  prism.NavigationDockDestination(
                    glyph: item.glyph,
                    label: item.label,
                  ),
              ],
              selectedIndex: safeIndex,
              onSelected: onSelected,
              onReselected: onReselected,
              labelFontWeight: labelFontWeight,
              barStyle: wallpaper ? null : nonWallpaperBarGlassStyle(cs, dark),
              barShadows: (!wallpaper && !dark)
                  ? nonWallpaperLightBarShadows
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
