import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';

/// 只读标签 chip 组件
///
/// 用于展示已选中的权限/分类等只读标签，与 [SelectableChip] 风格协调：
/// - 矩形圆角 5（参考壁纸版本设计）
/// - 主题色高亮背景 + 主题色文字
/// - 无勾选图标（只读展示，不可点击）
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

    return Container(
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
  }
}
