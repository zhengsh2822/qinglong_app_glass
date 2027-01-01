import 'package:flutter/widgets.dart';

/// 惰性挂载且保活的 `IndexedStack`，并对非选中槽位自动关闭 `TickerMode`。
///
/// 与直接 `IndexedStack(children: List.generate(n, ...))` 的区别：
/// - 普通 `IndexedStack` 在首次 build 就会构建并挂载全部 `children`（所有 State/initState 立即运行），
///   且 Flutter 的 `IndexedStack` **不会**为非选中子树关闭 `TickerMode`。
/// - 本组件只挂载曾经成为过目标页的槽位（与 `SpringDepthPageTrack` 的 `_mountedPages` 惰性保活思想一致），
///   挂载后常驻保留 State/滚动位置；非当前选中槽位统一包 `TickerMode(enabled: false)`，
///   使后台账号槽位里的动画 Ticker 与可见性感知轮询自动暂停。
class LazyIndexedStack extends StatefulWidget {
  final int index;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const LazyIndexedStack({
    super.key,
    required this.index,
    required this.itemCount,
    required this.itemBuilder,
  }) : assert(itemCount >= 0);

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final Set<int> _mountedIndices = <int>{};

  int get _clampedIndex {
    if (widget.itemCount <= 0) return 0;
    return widget.index.clamp(0, widget.itemCount - 1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.itemCount > 0) _mountedIndices.add(_clampedIndex);
  }

  @override
  void didUpdateWidget(covariant LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.itemCount > 0) {
      _mountedIndices.add(_clampedIndex);
      // 收缩 itemCount 时清理越界索引，保持集合干净
      _mountedIndices.removeWhere((i) => i >= widget.itemCount);
    } else {
      _mountedIndices.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount <= 0) return const SizedBox.shrink();
    final int current = _clampedIndex;
    final List<Widget> children = <Widget>[
      for (int i = 0; i < widget.itemCount; i++)
        if (_mountedIndices.contains(i))
          TickerMode(enabled: i == current, child: widget.itemBuilder(context, i))
        else
          const SizedBox.shrink(),
    ];
    return IndexedStack(index: current, children: children);
  }
}
