import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/theme_scope.dart';

/// 赛博终端全局背景（页面外壳，入口是 [AppPage]）
///
/// 按外观取：
/// - 赛博：主题版原样，结构层级（从底到顶）：
///   1. 纯黑底色 — 极致纯净的深空黑
///   2. 底部光影渐变 — 屏幕底部38%区域，青色光从底部向上散射（[showGradient] 可关）
///   3. 可选网格纹理（默认关闭）
///   4. 页面内容 child
/// - 壁纸模式：只有页面内容，底色透明让根部壁纸层透过——渐变与全局壁纸叠加会视觉杂乱（壁纸版原样）。
/// - 浅色 / 白色：只有页面内容，原样透传。
///
/// 光影效果参考Gemini的深邃纯净感，模拟环境光从屏幕底部向上散射的科技氛围。
///
/// 页面外壳统一写成 `AppPage(child: 页面内容)`（内部就是本组件），不要写
/// `isCyber ? CyberBackground(child: 页面内容) : 页面内容`：
/// 后一种写法每切换一次外观，页面内容的整棵树就重建一次。内容里有 NestedScrollView
/// 且里面的列表靠全局键保活时（环境变量页、定时任务页），重建出来的 NestedScrollView
/// 换了新的内层滚动控制器，保活的列表却还拿着已销毁的旧控制器——下一次重新挂载
/// 就在框架的 `_NestedScrollController.attach` 里抛空值，整块列表变成报错占位，
/// 切回原外观也不恢复，只能重启 App。
///
/// [isCyber] 不传时组件自己按外观判断（深色配色且不是壁纸模式才画背景层）；
/// 只有测试需要固定某种外观时才传。
class CyberBackground extends StatelessWidget {
  final Widget child;
  final bool showGrid;

  /// 是否显示底部光影渐变（默认开）。壁纸模式没有这一层，传了也不生效。
  final bool showGradient;

  /// 是否画赛博背景层（底色 + 光影）。不传（null）按外观取；传 false 时组件仍然在树上，
  /// 只剩 [child]——各种外观下树的形状一样，切换外观时 [child] 的元素树
  /// （滚动控制器、全局键保活的子树）原样保留。
  final bool? isCyber;

  const CyberBackground({
    super.key,
    required this.child,
    this.showGrid = false,
    this.showGradient = true,
    this.isCyber,
  });

  @override
  Widget build(BuildContext context) {
    // 深色配色（赛博 / 壁纸模式）才算；壁纸模式底色透明、靠根部壁纸层，不画赛博背景
    final bool on =
        isCyber ?? (context.themeColors.onDarkPalette && !wallpaperMode);
    return Stack(
      // 非赛博外观只是一层原样透传，不能把内容溢出的部分裁掉
      clipBehavior: on ? Clip.hardEdge : Clip.none,
      children: [
        // 第1层：赛博纯黑；非赛博外观没有这层
        if (on) Container(color: CyberColors.bg),

        // 第2层：底部光影渐变 — 青色光从底部向上散射
        if (on && showGradient)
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

/// 页面外壳（统一入口）：页面一律 `return AppPage(child: scaffold);`，不在页面里判断外观。
///
/// 赛博外观画纯黑底 + 底部光影；浅色 / 白色外观原样透传；壁纸模式原样透传、由根部壁纸层给背景。
/// 各种外观下树的形状一样，切换外观时页面内容（滚动位置、保活的列表）原样保留。
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child, this.showGradient = true});

  final Widget child;

  /// 是否显示赛博的底部光影渐变（代码编辑这类深色内容页可以关掉）
  final bool showGradient;

  @override
  Widget build(BuildContext context) =>
      CyberBackground(showGradient: showGradient, child: child);
}

/// [CyberBackground] 里页面内容那一格的 key（只需在同一个 Stack 的兄弟之间唯一）
const Key _contentKey = ValueKey<String>('cyber-background-content');

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CyberColors.gridLine
      ..strokeWidth = 0.5;

    const step = 30.0;

    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final dotPaint = Paint()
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
