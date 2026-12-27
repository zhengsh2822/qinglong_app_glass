import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 只读标签 chip 组件
///
/// 用于展示已选中的权限/分类等只读标签，与 [SelectableChip] 风格协调：
/// - 矩形圆角 5（参考壁纸版本设计）
/// - 主题色高亮背景 + 主题色文字
/// - 无勾选图标（只读展示，不可点击）
///
/// 【合并实验】壁纸模式在外面再包一层 [OptimizedFrostedGlass]（高斯模糊，
/// 模糊值读壁纸版的卡片模糊设置，默认 8）；其它外观不包。内层各外观相同。
///
/// 使用场景：
/// - 应用管理列表项的权限范围标签
/// - 应用详情页的权限标签
class TagChip extends ConsumerWidget {
  final String label;

  const TagChip({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final _ = ref.watch(themeProvider);

    final Color accentColor =
        ref.watch(themeProvider).primaryColor;

    final Widget chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        shape: appCornerBorder(
          radius: 10,
          side: BorderSide(color: accentColor.withValues(alpha: 0.4)),
        ),
        color: accentColor.withValues(alpha: 0.15),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight(ref.watch(textWeightProvider)),
          color: accentColor,
        ),
      ),
    );

    // 其它外观：实色标签，不包毛玻璃
    if (!wallpaperMode) return chip;

    // 壁纸模式：毛玻璃包装，sigma<=0 时 OptimizedFrostedGlass 自动退化为纯色
    final double sigma = SpUtil.getDouble(spCardBlurSigma, defValue: 8);
    return OptimizedFrostedGlass(
      sigma: sigma,
      borderRadius: BorderRadius.circular(10),
      child: chip,
    );
  }
}
