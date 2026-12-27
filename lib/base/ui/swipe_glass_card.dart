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

/// 单条滑动操作：只描述内容和颜色，长什么样由 [SwipeGlassCard] 按外观决定。
class SwipeActionSpec {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// 赛博配色、壁纸模式的按钮色；浅色 / 白色没给 [normalColor] 时也用它
  final Color color;

  /// 浅色 / 白色外观等分按钮的背景色（null 时使用 [color]）
  final Color? normalColor;

  /// 浅色 / 白色外观是否显示文字（切换账号、任务日志的删除按钮只显示图标）
  final bool showNormalLabel;

  const SwipeActionSpec({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.color,
    this.normalColor,
    this.showNormalLabel = true,
  });
}

/// 非壁纸外观里滑动层的写法（主题版各页本来就不一致，按页保留原来的样子）
enum ThemeSwipeStyle {
  /// 卡片壳在外、里面滑内容；赛博配色用 [CyberSlidable] 的胶囊按钮，浅色 / 白色用等分按钮
  /// （定时任务 / 环境变量 / 依赖 / 任务日志）
  capsule,

  /// 卡片壳在外、里面滑内容；赛博 / 浅色都是 [Slidable] 等分按钮，只是赛博用
  /// [SwipeActionSpec.color]、浅色用 [SwipeActionSpec.normalColor]（订阅 / 应用管理）
  divided,

  /// 整张卡片一起滑走，按钮露在卡片外的页面底上（切换账号页）
  cardSlides,
}

/// 统一「列表卡片 + 滑动操作」组件：各列表页只描述一次操作（[SwipeActionSpec]），外壳按外观由它自己定。
///
/// - 壁纸模式：毛玻璃外壳（壁纸版写法）。固定层级（解决"按钮跑到卡片外"的根因）：
///   ```text
///   Container(margin)
///    └ OptimizedFrostedGlass（静态毛玻璃外壳）
///       └ Container（静态描边/置顶描边）
///          └ ClipPath（同时裁剪内容与 ActionPane）
///             └ CyberSlidable（只滑内容）
///                └ child（纯内容，不能再自带毛玻璃/描边）
///   ```
/// - 其它外观：主题版的实色卡片外壳 [CapsuleGlowCard.continuous]（赛博发光 / 浅色实色由它自己取）。
///   滑动层按 [themeStyle] 分三种（见 [ThemeSwipeStyle]）；内容用 [themeChild]，不传用 [child]。
///
/// 赛博配色和壁纸模式用 [SwipeActionSpec.color]，浅色 / 白色用 [SwipeActionSpec.normalColor]
/// （不传就用 color）。调用方只提供内容与动作数据，不再各页手写外壳/圆角/裁剪，
/// 避免再次出现"修一页漏五页"。
class SwipeGlassCard extends ConsumerWidget {
  final Widget child;
  final List<SwipeActionSpec> startActions;
  final List<SwipeActionSpec> endActions;
  final Key? slidableKey;
  final bool enabled;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final double sigma;

  /// 是否置顶；壁纸模式下配合 [highlightPinned]，其它外观下交给 [CapsuleGlowCard] 的置顶样式
  final bool isPinned;

  /// 置顶时描边高亮（定时任务页专属，壁纸模式）
  final bool highlightPinned;

  /// 圆角曲线类型（默认连续曲率 G2），只用于壁纸模式的外壳
  final AppCornerStyle cornerStyle;

  // ---------- 只影响非壁纸外观（主题版写法的外壳）----------

  /// 滑动层的写法，见 [ThemeSwipeStyle]
  final ThemeSwipeStyle themeStyle;

  /// 非壁纸外观的外边距；不传用 [margin]
  final EdgeInsetsGeometry? themeMargin;

  /// 定时任务页的置顶新样式（苹果置顶 / 未置顶颜色互换 + 赛博置顶边框 1.25px）
  final bool newPinnedStyle;

  /// 浅色 / 白色外观右滑（start）/ 左滑（end）面板的宽度比例；不传按按钮数算
  final double? startExtentRatio;
  final double? endExtentRatio;

  /// 浅色 / 白色外观等分按钮的圆角和上下留白（[AppSlideButton.cornerRadius] / [AppSlideButton.innerGap]）
  final double normalButtonRadius;
  final double normalButtonInnerGap;

  /// 非壁纸外观的内容；不传用 [child]（两版的卡片内容写法不同时各传各的）
  final Widget Function(BuildContext context)? themeChild;

  // ---------- 只影响壁纸模式 ----------

  /// 壁纸模式的外壳顶部加一层白色渐变高光（依赖页原来用的 GlassListItemCard 自带）
  final bool topHighlight;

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
    this.isPinned = false,
    this.highlightPinned = false,
    this.cornerStyle = AppCornerStyle.continuous,
    this.themeStyle = ThemeSwipeStyle.capsule,
    this.themeMargin,
    this.newPinnedStyle = false,
    this.startExtentRatio,
    this.endExtentRatio,
    this.normalButtonRadius = 10,
    this.normalButtonInnerGap = 5,
    this.themeChild,
    this.topHighlight = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 只看外观序号派生出来的两个布尔值，切外观的颜色过渡动画不会让每张卡片逐帧重建
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    if (!wallpaper) {
      final bool cyber = ref.watch(
        themeProvider.select((ThemeViewModel t) => t.usesCyberPalette),
      );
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

    // 壁纸模式恒为深色配色（ADR-0002），滑动层固定是 CyberSlidable
    final Widget slidable = CyberSlidable(
      slidableKey: slidableKey,
      enabled: enabled,
      borderRadius: radius,
      startActions: _toCyberActions(startActions),
      endActions: _toCyberActions(endActions),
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
          decoration: ShapeDecoration(
            shape: shape,
            // 和 GlassListItemCard 同款：顶部 15% 处一层 5% 白，往下淡出
            gradient: topHighlight
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.05),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.15],
                  )
                : null,
          ),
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

  /// 非壁纸外观的外壳（主题版写法），按 [themeStyle] 分三种，各页保留合并前的样子。
  Widget _buildThemeShell(BuildContext context, {required bool cyber}) {
    final Widget content = themeChild?.call(context) ?? child;
    final BorderRadius borderRadius = BorderRadius.circular(radius);

    // 整张卡片滑走：滑动层包着卡片壳，不裁剪
    if (themeStyle == ThemeSwipeStyle.cardSlides) {
      final Widget card = CapsuleGlowCard.continuous(
        isPinned: isPinned,
        newPinnedStyle: newPinnedStyle,
        margin: themeMargin ?? margin,
        borderRadius: borderRadius,
        child: content,
      );
      if (cyber) {
        return CyberSlidable(
          slidableKey: slidableKey,
          enabled: enabled,
          borderRadius: radius,
          startActions: _toCyberActions(startActions),
          endActions: _toCyberActions(endActions),
          child: card,
        );
      }
      return Slidable(
        key: slidableKey,
        enabled: enabled,
        startActionPane: _buildNormalPane(
          context,
          startActions,
          startExtentRatio,
          useNormalColor: true,
        ),
        endActionPane: _buildNormalPane(
          context,
          endActions,
          endExtentRatio,
          useNormalColor: true,
        ),
        child: card,
      );
    }

    // 四种非壁纸外观都是等分按钮：赛博也用 Slidable，只是换成赛博色
    final bool divided = themeStyle == ThemeSwipeStyle.divided;
    final Widget slidable = (cyber && !divided)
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
                useNormalColor: !cyber,
              ),
              endActionPane: _buildNormalPane(
                context,
                endActions,
                endExtentRatio,
                useNormalColor: !cyber,
              ),
              child: content,
            ),
          );
    return CapsuleGlowCard.continuous(
      isPinned: isPinned,
      newPinnedStyle: newPinnedStyle,
      margin: themeMargin ?? margin,
      borderRadius: borderRadius,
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

  /// [useNormalColor]：浅色 / 白色外观用 normalColor；赛博配色下的等分按钮用 color。
  ActionPane? _buildNormalPane(
    BuildContext context,
    List<SwipeActionSpec> actions,
    double? sideExtentRatio, {
    required bool useNormalColor,
  }) {
    if (actions.isEmpty) return null;
    final double extentRatio =
        sideExtentRatio ?? (actions.length * 0.18).clamp(0.2, 0.9);
    return ActionPane(
      motion: const ScrollMotion(),
      extentRatio: extentRatio,
      children: actions
          .map(
            (a) => AppSlideButton(
              context: context,
              color: useNormalColor ? (a.normalColor ?? a.color) : a.color,
              icon: a.icon,
              onTap: a.onTap,
              label: a.showNormalLabel ? a.label : null,
              width: double.infinity,
              cornerRadius: normalButtonRadius,
              innerGap: normalButtonInnerGap,
            ),
          )
          .toList(),
    );
  }
}
