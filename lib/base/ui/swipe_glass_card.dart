import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slide_action.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 单条滑动操作（语义化描述，由 [SwipeGlassCard] 决定赛博/普通样式）
class SwipeActionSpec {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// 赛博模式背景色（同时作为普通模式默认色）
  final Color color;

  /// 普通模式背景色（null 时使用 [color]）
  final Color? normalColor;

  /// 普通模式标签（null 时使用 [label]）
  final String? normalLabel;

  /// 普通模式图标（null 时使用 [icon]）
  final IconData? normalIcon;

  /// 普通模式是否显示文字（账号卡片删除按钮只显示图标）
  final bool showNormalLabel;

  const SwipeActionSpec({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.color,
    this.normalColor,
    this.normalLabel,
    this.normalIcon,
    this.showNormalLabel = true,
  });
}

/// 统一「列表卡片 + 滑动操作」组件：各列表页只描述一次操作（[SwipeActionSpec]），外壳按外观由它自己定。
///
/// - 壁纸模式：毛玻璃外壳（壁纸版写法）。固定层级（解决"按钮跑到卡片外"的根因）：
///   ```text
///   Container(margin)
///    └ OptimizedFrostedGlass（静态毛玻璃外壳）
///       └ Container（静态描边/置顶描边）
///          └ ClipRRect（同时裁剪内容与 ActionPane）
///             └ CyberSlidable（只滑内容）
///                └ child（纯内容，不能再自带毛玻璃/描边）
///   ```
/// - 其它外观：主题版的实色卡片外壳 [CapsuleGlowCard.continuous]（赛博发光 / 浅色实色由它自己取）。
///   赛博配色下是 [CyberSlidable] 的独立胶囊按钮；浅色 / 白色下是 [ClipPath] + [Slidable] +
///   [AppSlideButton] 等分按钮（主题版写法）。
///
/// 赛博配色用 [SwipeActionSpec.color]，浅色 / 白色用 [SwipeActionSpec.normalColor]（不传就用 color）。
/// 调用方只提供内容与动作数据，不再各页手写外壳/圆角/裁剪，避免再次出现"修一页漏五页"。
class SwipeGlassCard extends ConsumerWidget {
  final Widget child;
  final List<SwipeActionSpec> startActions;
  final List<SwipeActionSpec> endActions;
  final Key? slidableKey;
  final bool enabled;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final double sigma;

  /// 强制赛博 / 普通样式；null 时跟随外观（深色配色走 CyberSlidable）
  final bool? isCyber;

  /// 是否置顶；壁纸模式下配合 [highlightPinned]，其它外观下交给 [CapsuleGlowCard] 的置顶样式
  final bool isPinned;

  /// 置顶时描边高亮（定时任务页专属，壁纸模式）
  final bool highlightPinned;

  /// 普通模式 extentRatio 覆盖；null 时按按钮数自动计算
  final double? normalExtentRatio;

  /// 普通模式按钮圆角
  final double normalButtonRadius;

  /// 圆角曲线类型（默认连续曲率 G2）
  final AppCornerStyle cornerStyle;

  // ---------- 只影响非壁纸外观（主题版写法的外壳）----------

  /// 非壁纸外观的外边距；不传用 [margin]
  final EdgeInsetsGeometry? themeMargin;

  /// 定时任务页的置顶新样式（苹果置顶 / 未置顶颜色互换 + 赛博置顶边框 1.25px）
  final bool newPinnedStyle;

  /// 浅色 / 白色外观左滑（start）/ 右滑（end）面板的宽度比例；不传按按钮数算
  final double? startExtentRatio;
  final double? endExtentRatio;

  /// 非壁纸外观的内容；不传用 [child]（两版的卡片内容写法不同时各传各的）
  final Widget Function(BuildContext context)? themeChild;

  const SwipeGlassCard({
    super.key,
    required this.child,
    this.startActions = const [],
    this.endActions = const [],
    this.slidableKey,
    this.enabled = true,
    this.margin = const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
    this.radius = AppleColors.radiusCard,
    this.sigma = 4,
    this.isCyber,
    this.isPinned = false,
    this.highlightPinned = false,
    this.normalExtentRatio,
    this.normalButtonRadius = 10,
    this.cornerStyle = AppCornerStyle.continuous,
    this.themeMargin,
    this.newPinnedStyle = false,
    this.startExtentRatio,
    this.endExtentRatio,
    this.themeChild,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool cyber = isCyber ?? (ref.watch(themeProvider).usesCyberPalette);
    if (!ref.watch(themeProvider.select((ThemeViewModel t) => t.isWallpaper))) {
      return _buildThemeShell(context, cyber: cyber);
    }
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final double effectiveSigma = SpUtil.getDouble(
      spCardBlurSigma,
      defValue: sigma,
    );
    final bool pinnedHighlight = highlightPinned && isPinned;
    final ShapeBorder shape = appCornerBorder(
      borderRadius: borderRadius,
      style: cornerStyle,
      side: BorderSide(
        color: pinnedHighlight
            ? CyberColors.cyan.withValues(alpha: 0.85)
            : CyberColors.cardStroke,
        width: pinnedHighlight ? 1.2 : 1,
      ),
    );

    final Widget slidable = cyber
        ? CyberSlidable(
            slidableKey: slidableKey,
            enabled: enabled,
            borderRadius: radius,
            startActions: _toCyberActions(startActions),
            endActions: _toCyberActions(endActions),
            child: child,
          )
        : Slidable(
            key: slidableKey,
            enabled: enabled,
            startActionPane: _buildNormalPane(context, startActions, null),
            endActionPane: _buildNormalPane(context, endActions, null),
            child: child,
          );

    return Container(
      margin: margin,
      child: OptimizedFrostedGlass(
        sigma: effectiveSigma,
        // 与「我的」页 GlassCard 一致：全透明仅保留模糊，
        // 不再叠加默认 15% 白膜，避免列表卡片比其它卡片偏白
        tintColor: Colors.transparent,
        borderRadius: borderRadius,
        cornerStyle: cornerStyle,
        child: Container(
          decoration: ShapeDecoration(shape: shape),
          child: ClipPath(
            clipper: ShapeBorderClipper(
              shape: appCornerBorder(radius: radius - 1, style: cornerStyle),
            ),
            child: slidable,
          ),
        ),
      ),
    );
  }

  /// 非壁纸外观的外壳（主题版写法）：实色卡片里放可滑动的内容，只滑内容、卡片外壳不动。
  Widget _buildThemeShell(BuildContext context, {required bool cyber}) {
    final Widget content = themeChild?.call(context) ?? child;
    final Widget slidable = cyber
        ? CyberSlidable(
            slidableKey: slidableKey,
            enabled: enabled,
            borderRadius: radius,
            startActions: _toCyberActions(startActions),
            endActions: _toCyberActions(endActions),
            child: content,
          )
        : ClipPath(
            clipper: ShapeBorderClipper(shape: appCornerBorder(radius: radius)),
            child: Slidable(
              key: slidableKey,
              enabled: enabled,
              startActionPane: _buildNormalPane(
                context,
                startActions,
                startExtentRatio,
              ),
              endActionPane: _buildNormalPane(
                context,
                endActions,
                endExtentRatio,
              ),
              child: content,
            ),
          );
    return CapsuleGlowCard.continuous(
      isPinned: isPinned,
      newPinnedStyle: newPinnedStyle,
      margin: themeMargin ?? margin,
      borderRadius: BorderRadius.circular(radius),
      child: slidable,
    );
  }

  List<CyberSlideAction> _toCyberActions(List<SwipeActionSpec> actions) {
    return actions
        .map(
          (a) => CyberSlideAction(
            label: a.label,
            icon: a.icon,
            color: a.color,
            onTap: a.onTap,
          ),
        )
        .toList();
  }

  ActionPane? _buildNormalPane(
    BuildContext context,
    List<SwipeActionSpec> actions,
    double? sideExtentRatio,
  ) {
    if (actions.isEmpty) return null;
    final double extentRatio =
        sideExtentRatio ??
        normalExtentRatio ??
        (actions.length * 0.18).clamp(0.2, 0.9);
    return ActionPane(
      motion: const ScrollMotion(),
      extentRatio: extentRatio,
      children: actions
          .map(
            (a) => AppSlideButton(
              context: context,
              color: a.normalColor ?? a.color,
              icon: a.normalIcon ?? a.icon,
              onTap: a.onTap,
              label: a.showNormalLabel ? (a.normalLabel ?? a.label) : null,
              width: double.infinity,
              cornerRadius: normalButtonRadius,
            ),
          )
          .toList(),
    );
  }
}
