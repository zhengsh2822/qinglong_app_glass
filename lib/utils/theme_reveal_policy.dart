// 主题圆形扩散切换的纯决策与遮罩所有权工具。
// 与 SettingPage 的扩散状态机配套：不依赖 Flutter widget / Riverpod，便于单测覆盖打断分支与竞态。

/// 点击外观布尔开关（白色主题 / 深色模式 / 壁纸模式）时的目标主题。
///
/// 规则：
/// - 开关当前显示为「关」→ 切到该开关的开启目标 [onTarget]；
/// - 开关当前显示为「开」，且当前扩散/捕获会话的来源主题下该开关为「关」→ 回来源主题
///   （同一个开关连点 = 反悔取消本次切换，直接走圆孔实时反向到 0）；
/// - 其余情况 → 切到该开关默认关闭时的 [offTarget]。
int resolveThemeSwitchToggleTarget({
  required bool Function(int mode) isOn,
  required int onTarget,
  required int offTarget,
  required int displayMode,
  required bool sessionActive,
  required int sessionSourceMode,
}) {
  if (!isOn(displayMode)) return onTarget;
  if (sessionActive && !isOn(sessionSourceMode)) return sessionSourceMode;
  return offTarget;
}

/// 圆扩动画（非收尾窗口）中收到目标主题 T 的路由分支。
enum RevealActiveTapBranch {
  /// T 是目标端点 B：立即正向到 1（若正在回收途中则实时掉头，不等播完）。
  forwardEndpoint,

  /// T 是源端点 A：立即反向到 0（若正在正向扩散则实时掉头）。
  reverseEndpoint,

  /// T 是第三主题 C：S1 策略——先快速回源 A，到 0 后复用同一张快照无缝接力 C。
  queueS1,
}

/// 圆扩进行中的点击路由：端点优先实时正反向，第三目标走 S1 队列。
RevealActiveTapBranch classifyRevealActiveTap({
  required int tappedTarget,
  required int circleTargetMode,
  required int circleFromMode,
}) {
  if (tappedTarget == circleTargetMode) {
    return RevealActiveTapBranch.forwardEndpoint;
  }
  if (tappedTarget == circleFromMode) {
    return RevealActiveTapBranch.reverseEndpoint;
  }
  return RevealActiveTapBranch.queueS1;
}

/// 圆扩遮罩的全局持有者登记：防止旧页面 dispose / 过期收尾回调清掉新一轮扩散的标记。
class ThemeRevealOwnerRegistry {
  int _next = 0;
  int _active = 0;

  /// 当前持有者编号（0 表示无持有者）。
  int get activeOwner => _active;

  /// 领取一个新编号并成为当前持有者。
  int acquire() {
    _active = ++_next;
    return _active;
  }

  /// 仅当 [owner] 仍是当前持有者时清空持有权并返回 true；否则不改动状态并返回 false。
  bool release(int owner) {
    if (owner == 0 || _active != owner) return false;
    _active = 0;
    return true;
  }
}
