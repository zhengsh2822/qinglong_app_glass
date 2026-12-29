import 'package:material_ui/material_ui.dart';

// 版本更新提示弹窗的「唯一显示」守卫与原提醒规则纯函数。
//
// 解决的问题：
// 「关于软件」页点击「版本」行（以及「青龙服务端」行）或冷启动 5s 自动提醒并发触发版本检查时，
// 没有防重入保护——每次调用各自发请求、各自 `showGeneralDialog`（默认 useRootNavigator: true 压到同一个根导航器），
// 双击/快速连点会叠出多张版本提示卡片。且 `showGeneralDialog` 的 Future 在 pop 瞬间即完成，
// 不等 400ms 退场动画结束，只在 await Future 后释放锁会在退场期留下重叠窗口。

/// 冷启动主动提醒（autoRemind=true）是否应弹窗的原有规则（纯函数，与原内联逻辑等价）：
/// - `autoRemind == false`（手动刷新）：调用方已判定有新版本，恒返回 true（每次手动刷新有新包都提醒）；
/// - `autoRemind == true`：序号路径 `remindNo >= githubNo` 或时间路径 `remindAt >= latestEpoch` 视为已提醒过，返回 false；
///   否则返回 true（由调用方写入新的提醒时间/序号 SP，本函数不写 SP）。
bool shouldAutoRemindForVersion({
  required bool autoRemind,
  required bool newByNo,
  required bool newByTime,
  required int githubNo,
  required int remindNo,
  required int latestEpoch,
  required int remindAt,
}) {
  if (!autoRemind) return true;
  if ((newByNo && remindNo >= githubNo) ||
      (newByTime && remindAt >= latestEpoch)) {
    return false;
  }
  return true;
}

/// 版本更新提示弹窗守卫（进程级单例，通过 [navigatorObserver] 注册到根 MaterialApp）。
///
/// 占用窗口覆盖：
/// - 检测任务执行中（网络请求/解析未完成，`isChecking == true`）；
/// - 弹窗路由在屏幕上（含退场动画中，`hasOpenDialog == true`）。
///
/// 释放时机（纯事件驱动，不用死计时器）：
/// - 弹窗 `ModalRoute.animation` 状态变为 `AnimationStatus.dismissed`（退场动画播完、卡片完全不可见）；
/// - 或路由被 `removeRoute` / `pushReplacement` 等直接移除/替换（`didRemove` / `didReplace` 回调）。
/// 注：Flutter 3.50 中正常 `pop` 只回调 `didPop`（pop 开始），不回调 `didRemove`，因此必须监听退场动画状态。
///
/// 在占用窗口内的任何重复触发（双击、连续点击、重复刷新、冷启动自动提醒撞车、不同入口并发）一律忽略并返回 false，
/// 不执行回调（连多余网络请求都不发）。完全关闭后守卫自动释放，后续手动刷新/按既有规则可再次触发。
class VersionPromptGuard {
  VersionPromptGuard();

  /// 进程级共享实例：跨入口（手动「版本」行 / 手动「青龙服务端」行 / 冷启动自动提醒 / 多账号 HomePage 槽位）共用同一把锁。
  static final VersionPromptGuard instance = VersionPromptGuard();

  /// GitHub 新版安装包提示弹窗的路由标记（传给 `showConfirmDialog` 的 `routeTag`）。
  static const String githubDialogRouteName = '/_version_prompt/github';

  /// 面板新版本提示弹窗的路由标记。
  static const String panelDialogRouteName = '/_version_prompt/panel';

  bool _running = false;
  final Set<Route<dynamic>> _openRoutes = Set<Route<dynamic>>.identity();
  final Map<Route<dynamic>, AnimationStatusListener> _routeListeners =
      Map<Route<dynamic>, AnimationStatusListener>.identity();

  /// 注册到 `MaterialApp.navigatorObservers`（每个守卫实例独立一个 observer，便于单测隔离）。
  late final NavigatorObserver navigatorObserver =
      _VersionPromptNavigatorObserver(this);

  /// 是否正在执行版本检测任务（网络请求/解析阶段）。
  bool get isChecking => _running;

  /// 是否仍有版本提示弹窗路由在屏幕上（含退场动画中尚未播完的路由）。
  bool get hasOpenDialog => _openRoutes.isNotEmpty;

  /// 当前是否被占用（检测中 或 弹窗显示/关闭退场中）。
  bool get isBusy => _running || _openRoutes.isNotEmpty;

  /// 互斥执行一次版本检测任务：当前无占用时同步置锁并执行 [action]，否则直接忽略并返回 false。
  ///
  /// 弹窗分支在 [action] 内应 `await showConfirmDialog(..., routeTag: ...)`；
  /// 即便弹窗 Future 在 `pop` 时提前完成，[hasOpenDialog] 也会由退场动画状态监听持有到 `dismissed` 才释放。
  Future<bool> runExclusive(Future<void> Function() action) async {
    if (isBusy) return false;
    _running = true;
    try {
      await action();
    } finally {
      _running = false;
    }
    return true;
  }

  static bool isPromptRoute(Route<dynamic>? route) {
    final String? name = route?.settings.name;
    return name == githubDialogRouteName || name == panelDialogRouteName;
  }

  void _handlePush(Route<dynamic> route) {
    if (!isPromptRoute(route)) return;
    _openRoutes.add(route);
    if (route is ModalRoute<dynamic> && !_routeListeners.containsKey(route)) {
      final Animation<double>? anim = route.animation;
      if (anim != null) {
        void onStatus(AnimationStatus status) {
          if (status == AnimationStatus.dismissed) {
            _removeTracked(route);
          }
        }

        _routeListeners[route] = onStatus;
        anim.addStatusListener(onStatus);
      }
    }
  }

  void _removeTracked(Route<dynamic> route) {
    _openRoutes.remove(route);
    final AnimationStatusListener? listener = _routeListeners.remove(route);
    if (listener != null && route is ModalRoute<dynamic>) {
      route.animation?.removeStatusListener(listener);
    }
  }

  void _handleRemove(Route<dynamic> route) {
    _removeTracked(route);
  }
}

class _VersionPromptNavigatorObserver extends NavigatorObserver {
  _VersionPromptNavigatorObserver(this._guard);

  final VersionPromptGuard _guard;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _guard._handlePush(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // removeRoute 等无退场动画的直接移除路径走 didRemove
    _guard._handleRemove(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _guard._handleRemove(oldRoute);
    if (newRoute != null) _guard._handlePush(newRoute);
  }
}
