import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/edition.dart';

/// 赛博终端全局背景
///
/// 【合并实验】底色和底部光影按包取：
/// - 壁纸包：底色透明（让全局壁纸透过），没有光影渐变层——
///   渐变与全局壁纸叠加会导致视觉杂乱（壁纸版原样）。
/// - 主题包：主题版原样，结构层级（从底到顶）：
///   1. 纯黑底色 (#050505) — 极致纯净的深空黑
///   2. 底部光影渐变 — 屏幕底部35%区域，青色光从底部向上散射（[showGradient] 可关）
///   3. 可选网格纹理（默认关闭）
///   4. 页面内容 child
///
/// 光影效果参考Gemini的深邃纯净感，模拟环境光从屏幕底部向上散射的科技氛围。
///
/// 页面要按外观包一层时写成 `CyberBackground(isCyber: isCyber, child: 页面内容)`，
/// 不要写 `isCyber ? CyberBackground(child: 页面内容) : 页面内容`：
/// 后一种写法每切换一次外观，页面内容的整棵树就重建一次。内容里有 NestedScrollView
/// 且里面的列表靠全局键保活时（环境变量页、定时任务页），重建出来的 NestedScrollView
/// 换了新的内层滚动控制器，保活的列表却还拿着已销毁的旧控制器——下一次重新挂载
/// 就在框架的 `_NestedScrollController.attach` 里抛空值，整块列表变成报错占位，
/// 切回原外观也不恢复，只能重启 App。
class CyberBackground extends StatelessWidget {
  final Widget child;
  final bool showGrid;

  /// 主题包：是否显示底部光影渐变（默认开）。
  /// 壁纸包底色透明、没有这一层，传了也不生效。
  final bool showGradient;

  /// 是否画赛博背景层（底色 + 光影，默认开）。
  /// 传 false 时组件仍然在树上，只是只剩 [child]——两种外观下树的形状一样，
  /// 切换外观时 [child] 的元素树（滚动控制器、全局键保活的子树）原样保留。
  final bool isCyber;

  const CyberBackground({
    super.key,
    required this.child,
    this.showGrid = false,
    this.showGradient = true,
    this.isCyber = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 第1层：底色——壁纸包透明（让全局壁纸透过），主题包纯黑；非赛博外观没有这层
        if (isCyber)
          Container(
            color: kWallpaperEdition ? Colors.transparent : CyberColors.bg,
          ),

        // 第2层（仅主题包赛博外观）：底部光影渐变 — 青色光从底部向上散射
        if (isCyber && !kWallpaperEdition && showGradient)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.of(context).size.height * 0.38,
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Color(0x1A00F0FF), // 底部：青色带10%透明度
                      Color(0x0800F0FF), // 中部：青色带3%透明度
                      Colors.transparent, // 顶部：完全透明
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
          ),

        // 第3层：可选网格纹理
        if (showGrid)
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),

        // 第4层：页面内容。带固定 key：上面的背景层随外观增减时，
        // 内容这一格始终是同一个元素，不会被当成「换了一个孩子」而重建
        KeyedSubtree(key: _contentKey, child: child),
      ],
    );
  }
}

/// [CyberBackground] 里页面内容那一格的 key（只需在同一个 Stack 的兄弟之间唯一）
const Key _contentKey = ValueKey<String>('cyber-background-content');

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = CyberColors.gridLine
          ..strokeWidth = 0.5;

    const step = 30.0;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final dotPaint =
        Paint()
          ..color = CyberColors.cyan.withValues(alpha: 0.06)
          ..style = PaintingStyle.fill;
    final rng = Random(42);
    for (int i = 0; i < 8; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 80 + rng.nextDouble() * 60, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
