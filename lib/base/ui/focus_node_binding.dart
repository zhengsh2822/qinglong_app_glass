import 'package:flutter/widgets.dart';

/// 可复用的 FocusNode 生命周期绑定器（供各输入框 State 共用）。
///
/// 解决问题：手写 `_internalFocusNode` 的组件在 `didUpdateWidget` 里处理外部 `focusNode`
/// 从 `null` 变为非 `null` 时，只移除 `oldWidget.focusNode`（此时为 null），漏移除旧内部节点
/// 上的监听器；而只监听外部 `focusNode` 的组件在 `focusNode == null` 时收不到焦点变化。
///
/// 用法：
/// - 字段：`late final FocusNodeBinding _focusBinding = FocusNodeBinding(_onFocusChanged);`
/// - `initState` / `didUpdateWidget`：调用 `_focusBinding.nodeFor(widget.focusNode)`；
/// - `build`：`final focusNode = _focusBinding.nodeFor(widget.focusNode);` 并传给 TextField；
/// - `dispose`：调用 `_focusBinding.dispose()`。
///
/// 保证任何时刻只有当前有效节点挂着一个监听器，节点切换时旧节点一定解绑，内部节点只销毁一次。
class FocusNodeBinding {
  FocusNodeBinding(this.onFocusChange);

  final VoidCallback onFocusChange;

  FocusNode? _internalNode;
  FocusNode? _listenedNode;

  /// 返回当前有效 FocusNode（外部传入优先，否则用内部自建节点），并确保监听器挂在该节点上。
  FocusNode nodeFor(FocusNode? external) {
    final node = external ?? (_internalNode ??= FocusNode());
    if (!identical(_listenedNode, node)) {
      _listenedNode?.removeListener(onFocusChange);
      _listenedNode = node;
      _listenedNode!.addListener(onFocusChange);
    }
    return node;
  }

  void dispose() {
    _listenedNode?.removeListener(onFocusChange);
    _listenedNode = null;
    _internalNode?.dispose();
    _internalNode = null;
  }
}
