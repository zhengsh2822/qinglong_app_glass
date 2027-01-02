import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';

/// 输入框统一焦点外壳：按「输入框自身是否只有一层 prism」自动选择玻璃或纯色。
///
/// 用户长期规则（2027-01-01 修正版）：「不能在 prism 样式上再叠加一层；只有一层 prism 的输入框都可以保留」。
/// - 自动模式（默认，`usePrism == null`）：
///   - 外层已是 prism 玻璃面（在 `PrismLiquidCardShell` / `PrismSurfaceScope` 内，叠上去会变两层），
///     **或已开启「纯色卡」模式（`cardGlassEnabledProvider == false`）**：
///     自动用登录页 `G2TextField` 同款的纯色/半透明纯色块（`loginFieldFill()`），不包任何玻璃壳。
///     纯色卡模式下不再依赖 `PrismSurfaceScope`：纯色卡本身不提供该作用域，
///     若只看作用域会让纯色卡下输入框反而变成 prism；
///   - 液态玻璃卡模式且外层没有 prism 玻璃面（输入框自身只有一层 prism，与具体在哪个页面无关）：
///     自动保留 prism 棱镜输入框（[PrismLiquidCardShell]，内层透明不填色），聚焦画 1px 主题色细边。
/// - [usePrism] 非 null 时可显式覆盖（`true` 强制 prism，`false` 强制纯色）。
/// - 不产生任何 `BackdropFilter` / 旧高斯模糊层。
class GlassInputFocusShell extends ConsumerWidget {
  const GlassInputFocusShell({
    super.key,
    required this.focused,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.sigma = 4,
    this.usePrism,
  });

  final bool focused;
  final Widget child;
  final EdgeInsets padding;

  /// 旧模糊参数仅为兼容调用签名保留，已不参与任何模糊渲染。
  final double sigma;

  /// 可选显式覆盖：null = 按外层是否有 prism 玻璃面及是否为纯色卡模式自动判断；
  /// true = 强制 prism；false = 强制纯色。
  final bool? usePrism;

  static const double radius = 14.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final bool cardGlass = ref.watch(cardGlassEnabledProvider);
    final bool prism =
        usePrism ?? (!PrismSurfaceScope.isInside(context) && cardGlass);
    final BorderRadius br = BorderRadius.circular(radius);

    if (prism) {
      // 只有一层 prism 的输入框：保留棱镜玻璃壳，内层透明，聚焦 1px 主题色细边
      final ShapeBorder prismShape = appCornerBorder(
        borderRadius: br,
        style: AppCornerStyle.continuous,
        side: focused
            ? BorderSide(color: theme.primaryColor, width: 1.0)
            : BorderSide.none,
      );
      return PrismLiquidCardShell(
        borderRadius: br,
        child: Container(
          decoration: ShapeDecoration(shape: prismShape),
          padding: padding,
          child: child,
        ),
      );
    }

    // 卡内防叠两层或纯色卡模式：用纯色块（与卡内纯色输入框同款），不包 prism 壳
    final Color fill = theme.themeColor.loginFieldFill();
    final Color unfocusedBorderColor = theme.themeColor.loginFieldBorder();
    final ShapeBorder solidShape = appCornerBorder(
      borderRadius: br,
      style: AppCornerStyle.continuous,
      side: focused
          ? BorderSide(color: theme.primaryColor, width: 1.0)
          : BorderSide(
              color: unfocusedBorderColor,
              width: unfocusedBorderColor.a > 0 ? 1.0 : 0.0,
            ),
    );
    return Container(
      decoration: ShapeDecoration(shape: solidShape, color: fill),
      padding: padding,
      child: child,
    );
  }
}
