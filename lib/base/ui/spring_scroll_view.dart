import 'package:material_ui/material_ui.dart';

/// 弹簧滚动容器：内容不足一屏时补齐到「视口 + [extraExtent]」，
/// 保证在 [AlwaysScrollableScrollPhysics] 下有真实滚动范围，
/// 避免每次拖动都只是过滚动拉伸（表现为内容被裁切）。
///
/// 内容本身已超过一屏时，minHeight 不生效，行为与普通滚动一致。
class SpringScrollView extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// 内容至少超出视口的高度，提供可感知的滚动/回弹范围
  final double extraExtent;

  const SpringScrollView({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.extraExtent = 40,
  });

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double minHeight =
            (constraints.maxHeight.isFinite ? constraints.maxHeight : 0) +
            extraExtent;
        return SingleChildScrollView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding.add(EdgeInsets.only(bottom: bottomInset + 20)),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: child,
          ),
        );
      },
    );
  }
}
