import 'package:material_ui/material_ui.dart';

/// 弹簧滚动容器（短页面专用）。
///
/// - [extraExtent] = 0（默认）：内容不足一屏时只做弹性过滚动，松手回弹到
///   顶部，不保留滚动位置，内容不会停在顶部菜单下方被遮住。
/// - [extraExtent] > 0：内容不足一屏时补齐到「视口 + extraExtent」，
///   形成一段真实滚动范围（适合内容接近一屏的页面，如字体设置）。
///
/// 内容本身已超过一屏时，两种模式都表现为普通滚动。
class SpringScrollView extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// 额外滚动范围；0 表示仅弹性回弹，不保留滚动偏移
  final double extraExtent;

  const SpringScrollView({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.extraExtent = 0,
  });

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final EdgeInsetsGeometry effectivePadding = padding.add(
      EdgeInsets.only(bottom: bottomInset + 20),
    );

    if (extraExtent <= 0) {
      return SingleChildScrollView(
        primary: true,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: effectivePadding,
        child: child,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double minHeight =
            (constraints.maxHeight.isFinite ? constraints.maxHeight : 0) +
            extraExtent;
        return SingleChildScrollView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: effectivePadding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: child,
          ),
        );
      },
    );
  }
}
