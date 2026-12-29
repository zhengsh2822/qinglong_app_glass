import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 壁纸模式毛玻璃输入框的统一焦点外壳（GlassTextField 与 SelectionFollowTextField 共用）。
///
/// 视觉与 [GlassTextField] 原壁纸分支完全一致：
/// - 圆角 14 的 G2 连续曲率圆角矩形；
/// - 普通态描边 [CyberColors.borderGlow]（深色配色）/ [AppleColors.cardBorder]，宽 0.5；
/// - 聚焦态描边 `themeProvider.primaryColor`（壁纸下为青色），宽 1.0；
/// - 模糊值读壁纸版卡片模糊设置 `spCardBlurSigma`（默认 [sigma]，即 4）。
///
/// 内层输入框自行把 `InputDecoration` 边框设为 `InputBorder.none`（本壳负责外框描边）。
class GlassInputFocusShell extends ConsumerWidget {
  const GlassInputFocusShell({
    super.key,
    required this.focused,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.sigma = 4,
  });

  final bool focused;
  final Widget child;
  final EdgeInsets padding;
  final double sigma;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final bool isDark = theme.themeMode == modeDark || theme.usesCyberPalette;
    final borderColor = isDark
        ? CyberColors.borderGlow
        : AppleColors.cardBorder;
    final focusColor = theme.primaryColor;
    const radius = 14.0;
    final BorderRadius br = BorderRadius.circular(radius);
    final ShapeBorder shape = appCornerBorder(
      borderRadius: br,
      style: AppCornerStyle.continuous,
      side: BorderSide(
        color: focused ? focusColor : borderColor,
        width: focused ? 1 : 0.5,
      ),
    );
    final effectiveSigma = SpUtil.getDouble(spCardBlurSigma, defValue: sigma);

    return OptimizedFrostedGlass(
      sigma: effectiveSigma,
      borderRadius: br,
      cornerStyle: AppCornerStyle.continuous,
      child: Container(
        decoration: ShapeDecoration(shape: shape),
        padding: padding,
        child: child,
      ),
    );
  }
}
