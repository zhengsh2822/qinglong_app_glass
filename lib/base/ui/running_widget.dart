import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/loading_widget.dart';

class RunningWidget extends ConsumerWidget {
  /// 徽章文案：默认「运行中」；依赖管理卡片传「安装中」等场景化文案
  final String text;

  const RunningWidget({super.key, this.text = "运行中"});

  @override
  Widget build(BuildContext context, ref) {
    final isCyber = ref.read(themeProvider).themeMode == modeCyber;
    // 提示色统一走 primaryColor（赛博模式下返回 cyan），参与主题切换颜色过渡
    final color = ref.watch(themeProvider).primaryColor;
    // RepaintBoundary 隔离 LoadingWidget 的无限循环动画，
    // 避免向上冒泡触发整个列表项重绘（GPU 优化关键）
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          // 胶囊圆角：徽章高度约 17~19，9 已足够呈胶囊形（原 2 近似直角）
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: color, width: 1),
          boxShadow:
              isCyber
                  ? [
                    BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4),
                  ]
                  : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LoadingWidget(color: color, size: 12),
            const SizedBox(width: 3),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
