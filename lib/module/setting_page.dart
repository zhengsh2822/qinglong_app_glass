import 'dart:async';
import 'dart:io';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/routes.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/button.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/services/wallpaper_service.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/settings_widgets.dart';
import 'package:qinglong_app/base/ui/spring_scroll_view.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/module/home/panel_version_history.dart';
import 'package:qinglong_app/module/home/system_bean.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/utils/theme_reveal_policy.dart';

import '../base/ql_app_bar.dart';

import 'package:qinglong_app/base/ui/app_card.dart';

class SettingPage extends ConsumerStatefulWidget {
  const SettingPage({super.key});

  @override
  ConsumerState createState() => _SettingPageState();
}

class _RevealSnapshot {
  _RevealSnapshot({
    required this.image,
    required this.size,
    required this.globalOrigin,
    required this.origin,
    required this.maxR,
  });

  final ui.Image image;
  final Size size;
  final Offset globalOrigin;
  final Offset origin;
  final double maxR;
}

class _SettingPageState extends ConsumerState<SettingPage>
    with TickerProviderStateMixin {
  // ===== 主题切换羽化圆形扩散（demos/theme_circular_reveal_demo 验收参数）=====
  static const double _revealFeather = 100;
  static const Duration _revealDuration = Duration(milliseconds: 1000);

  ui.Image? _revealImage;
  Size _revealImageSize = Size.zero;
  Offset _revealCaptureGlobalOrigin = Offset.zero;
  AnimationController? _revealController;
  Offset _revealOrigin = Offset.zero;
  double _revealMaxR = 0;

  /// 当前快照（遮罩）对应的源主题 A：同一轮 S1 接力复用同一张快照，A 始终不变
  int _revealFromMode = modeLight;

  /// 当前圆扩分段的实时层端点主题 B（与 A 配对，端点点击优先实时正反向）
  int _revealTargetMode = modeCyber;
  double _revealSegmentTarget = 1;
  Offset? _lastPressPosition;

  /// 用户最新逻辑意图主题（开关显示值）：与实时下层渲染主题分离，
  /// 正反向掉头、S1 排队时开关立即响应，实时层在圆孔内保持原目标不变。
  int? _intentThemeMode;

  int get _displayThemeMode =>
      _intentThemeMode ?? ref.read(themeProvider).themeMode;

  bool get _hasActiveReveal =>
      _revealController != null && _revealImage != null;

  bool _revealPreparing = false;
  bool _revealPreparingCancel = false;
  int _preparingFromMode = modeLight;
  bool _preparingDisableFollowSystem = true;
  bool _preparingFollowSystemBefore = false;

  /// 反向到 0 后等实时源主题上屏再撤快照的窗口（此窗口内快照 100% 盖满全屏）
  bool _revealTeardownPending = false;

  /// S1 异目标队列：先快速回源 A，到 0 后复用同一张快照无缝接力到 C
  int? _queuedTarget;
  Offset? _queuedGlobalPosition;

  /// 本次扩散开始前的「跟随系统」开关值与是否允许取消时回写（取消时回滚）
  bool _revealFollowSystemBefore = false;
  bool _revealDisableFollowSystem = true;

  int _teardownToken = 0;
  int _revealOwner = 0;

  void _onThemePointerDown(PointerDownEvent event) {
    _lastPressPosition = event.position;
  }

  /// 是否「深色那一侧」的外观：赛博或壁纸模式（壁纸模式恒为深色，ADR-0002 / 0008）
  static bool _isDarkSide(int mode) =>
      mode == modeCyber || mode == modeWallpaper;

  bool get _sessionActive =>
      _revealPreparing || _hasActiveReveal || _revealTeardownPending;

  int get _sessionSourceMode =>
      _revealPreparing ? _preparingFromMode : _revealFromMode;

  /// 布尔外观开关（白色 / 深色 / 壁纸）点击 → 目标主题（同开关连点 = 回源取消）
  int _targetForToggleSwitch({
    required bool Function(int mode) isOn,
    required int onTarget,
    required int offTarget,
  }) {
    return resolveThemeSwitchToggleTarget(
      isOn: isOn,
      onTarget: onTarget,
      offTarget: offTarget,
      displayMode: _displayThemeMode,
      sessionActive: _sessionActive,
      sessionSourceMode: _sessionSourceMode,
    );
  }

  /// 切换主题并播放羽化圆形扩散（策略与 demo 真机定型一致）：
  /// - 根边界快照（含壁纸层）+ 优先 `toImageSync`（失败回退 `toImage` 与 `changeTheme`）；
  /// - 端点 A/B 点击实时正反向掉头，圆孔反向途中不改实时下层主题；
  /// - 第三目标 C 按 S1：快速回源 A 后复用同一张快照无缝接力 A→C，不重截图；
  /// - 反向到 0 圆孔闭合后先恢复实时源主题，等两帧真实上屏后再撤快照（token 防过期回调）。
  Future<void> _switchThemeWithReveal(
    int target, {
    bool disableFollowSystem = true,
    bool? followSystemBefore,
  }) async {
    if (!disableFollowSystem) {
      // 用户显式操作了「跟随系统」开关：本次会话后续取消不再回写该开关
      _revealDisableFollowSystem = false;
      _preparingDisableFollowSystem = false;
    }

    // 1) 圆孔闭合到 0 的收尾窗口：快照仍全屏覆盖，可原地复用
    if (_revealTeardownPending && _hasActiveReveal) {
      _handleTeardownPendingTarget(
        target,
        disableFollowSystem: disableFollowSystem,
      );
      return;
    }

    // 2) 圆扩进行中：端点优先实时掉头，第三目标 S1 排队
    if (_hasActiveReveal) {
      _handleActiveCircleTarget(
        target,
        disableFollowSystem: disableFollowSystem,
      );
      return;
    }

    // 3) 捕获 / 壁纸初始化准备中：只改逻辑意图，不动实时主题、不触发 setState 重绘页面
    if (_revealPreparing) {
      _intentThemeMode = target;
      _revealPreparingCancel = target == _preparingFromMode;
      return;
    }

    // 4) 空闲：新起一轮快照扩散
    await _startFreshReveal(
      target,
      disableFollowSystem: disableFollowSystem,
      followSystemBefore: followSystemBefore,
    );
  }

  void _handleTeardownPendingTarget(
    int target, {
    required bool disableFollowSystem,
  }) {
    if (target == _revealFromMode) {
      // 用户已确认回到源主题：让正在等待两帧上屏的收尾自然完成即可
      _queuedTarget = null;
      _intentThemeMode = target;
      setState(() {});
      return;
    }
    // 快照仍 100% 盖满全屏且 controller=0：作废旧收尾，直接换目标并从圆心重新开洞
    _teardownToken++;
    _revealTeardownPending = false;
    _queuedTarget = null;
    if (disableFollowSystem) {
      SpUtil.putBool(spThemeFollowSystem, false);
    }
    final AnimationController controller = _revealController!;
    controller.stop();
    controller.value = 0;
    final (Offset origin, double maxR) = _originAndRadiusAt(_lastPressPosition);
    _revealOrigin = origin;
    _revealMaxR = maxR;
    _revealTargetMode = target;
    _revealSegmentTarget = 1;
    _intentThemeMode = target;
    if (target == modeWallpaper) {
      unawaited(WallpaperService.instance.ensureInitialized());
    }
    setState(() {});
    ref.read(themeProvider.notifier).changeThemeInstant(target);
    _runRevealSegment(1);
  }

  void _handleActiveCircleTarget(
    int target, {
    required bool disableFollowSystem,
  }) {
    final RevealActiveTapBranch branch = classifyRevealActiveTap(
      tappedTarget: target,
      circleTargetMode: _revealTargetMode,
      circleFromMode: _revealFromMode,
    );
    _intentThemeMode = target;
    if (disableFollowSystem) {
      SpUtil.putBool(spThemeFollowSystem, false);
    }
    if (branch == RevealActiveTapBranch.queueS1) {
      // S1：异目标先快速回 A，到 A 后复用同一张快照无缝接力 A→C
      _queuedTarget = target;
      _queuedGlobalPosition = _lastPressPosition;
      if (target == modeWallpaper) {
        unawaited(WallpaperService.instance.ensureInitialized());
      }
      setState(() {});
      // 已在回收途中再点异目标也加速剩余回退，不被动等慢速回收播完
      _runRevealSegment(0, retreatCapMs: _revealSegmentTarget < 1 ? 160 : 200);
      return;
    }
    // 端点优先：当前圆扩只涉及 A 快照与 B 实时层，无论正在正向还是回收都立即掉头
    _queuedTarget = null;
    setState(() {});
    _runRevealSegment(
      branch == RevealActiveTapBranch.forwardEndpoint ? 1.0 : 0.0,
    );
  }

  Future<void> _startFreshReveal(
    int target, {
    required bool disableFollowSystem,
    bool? followSystemBefore,
  }) async {
    final ThemeViewModel model = ref.read(themeProvider.notifier);
    final int from = ref.read(themeProvider).themeMode;
    if (from == target) {
      _intentThemeMode = null;
      return;
    }
    final bool followBefore =
        followSystemBefore ??
        SpUtil.getBool(spThemeFollowSystem, defValue: false);

    _revealPreparing = true;
    _revealPreparingCancel = false;
    _preparingFromMode = from;
    _preparingDisableFollowSystem = disableFollowSystem;
    _preparingFollowSystemBefore = followBefore;
    _intentThemeMode = target;
    // 注意：这里故意不 setState。截图必须在任何改变开关显示/页面外观的重绘之前完成。

    _RevealSnapshot? snapshot;
    try {
      if (target == modeWallpaper) {
        // 切进壁纸模式前先就绪壁纸服务，避免实时层第一帧只能画默认渐变
        await WallpaperService.instance.ensureInitialized();
        if (!mounted) return;
      }
      snapshot = await _captureRootSnapshot();
    } catch (e) {
      debugPrint('主题扩散快照异常，回退普通过渡: $e');
    }

    final bool cancelled = _revealPreparingCancel;
    final int effective = _intentThemeMode ?? target;
    _revealPreparing = false;
    _revealPreparingCancel = false;

    if (!mounted) {
      snapshot?.image.dispose();
      return;
    }

    if (cancelled || effective == from || effective == model.themeMode) {
      snapshot?.image.dispose();
      _intentThemeMode = null;
      if (disableFollowSystem) {
        SpUtil.putBool(spThemeFollowSystem, followBefore);
      }
      setState(() {});
      return;
    }

    if (snapshot == null) {
      _intentThemeMode = null;
      if (disableFollowSystem) {
        SpUtil.putBool(spThemeFollowSystem, followBefore);
      }
      setState(() {});
      // 截图失败保底：走原有 600ms 平滑颜色过渡而非硬切
      model.changeTheme(effective);
      return;
    }

    final _RevealSnapshot snap = snapshot;
    final AnimationController controller = AnimationController(
      vsync: this,
      value: 0,
    );
    setState(() {
      _revealImage = snap.image;
      _revealImageSize = snap.size;
      _revealCaptureGlobalOrigin = snap.globalOrigin;
      _revealController = controller;
      _revealOrigin = snap.origin;
      _revealMaxR = snap.maxR;
      _revealFromMode = from;
      _revealTargetMode = effective;
      _revealSegmentTarget = 1;
      _revealTeardownPending = false;
      _queuedTarget = null;
      _queuedGlobalPosition = null;
      _intentThemeMode = effective;
      _revealFollowSystemBefore = followBefore;
      _revealDisableFollowSystem = disableFollowSystem;
    });
    if (disableFollowSystem) SpUtil.putBool(spThemeFollowSystem, false);
    _revealOwner = themeRevealOwners.acquire();
    // 主框架立即应用目标主题（duration=0），视觉过渡由遮罩完成
    ref.read(themeRevealActiveProvider.notifier).state = true;
    model.changeThemeInstant(effective);
    debugPrint(
      '[REVEAL] started from=$from target=$effective '
      'origin=$_revealOrigin maxR=$_revealMaxR',
    );
    _runRevealSegment(1);
  }

  Future<_RevealSnapshot?> _captureRootSnapshot() async {
    final RenderRepaintBoundary? boundary =
        rootThemeCaptureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null || !boundary.hasSize || boundary.size.isEmpty) {
      return null;
    }
    final Size size = boundary.size;
    final Offset globalOrigin = boundary.localToGlobal(Offset.zero);
    final Offset pressGlobal =
        _lastPressPosition ?? globalOrigin + size.center(Offset.zero);
    Offset local = pressGlobal - globalOrigin;
    local = Offset(
      local.dx.clamp(0.0, size.width),
      local.dy.clamp(0.0, size.height),
    );
    final double dx = math.max(local.dx, size.width - local.dx);
    final double dy = math.max(local.dy, size.height - local.dy);
    final double maxR = math.sqrt(dx * dx + dy * dy);
    final double ratio = MediaQuery.of(context).devicePixelRatio
        .clamp(1.0, 2.0);

    ui.Image? image;
    try {
      // 优先 toImageSync：UI 线程立即拿到句柄，raster 立即开始光栅化，不多等帧。
      // 仅在 debug 且边界脏标记未 paint 时先等一帧，且等待前后都不改页面主题。
      if (kDebugMode && boundary.debugNeedsPaint) {
        await SchedulerBinding.instance.endOfFrame;
        if (!mounted) return null;
      }
      image = boundary.toImageSync(pixelRatio: ratio);
    } catch (e) {
      debugPrint('主题扩散 toImageSync 失败，回退异步 toImage: $e');
      for (int attempt = 0; attempt < 3 && image == null; attempt++) {
        await SchedulerBinding.instance.endOfFrame;
        if (!mounted) return null;
        try {
          image = await boundary.toImage(pixelRatio: ratio);
        } catch (e2) {
          debugPrint('主题扩散异步快照第 ${attempt + 1} 次失败: $e2');
        }
      }
    }
    if (image == null || !mounted) {
      image?.dispose();
      return null;
    }
    return _RevealSnapshot(
      image: image,
      size: size,
      globalOrigin: globalOrigin,
      origin: local,
      maxR: maxR,
    );
  }

  (Offset, double) _originAndRadiusAt(Offset? globalPos) {
    final Offset originBase =
        _revealCaptureGlobalOrigin + _revealImageSize.center(Offset.zero);
    final Offset pos = globalPos ?? originBase;
    final Offset raw = pos - _revealCaptureGlobalOrigin;
    final double lx = raw.dx.clamp(0.0, _revealImageSize.width);
    final double ly = raw.dy.clamp(0.0, _revealImageSize.height);
    final double dx = math.max(lx, _revealImageSize.width - lx);
    final double dy = math.max(ly, _revealImageSize.height - ly);
    return (Offset(lx, ly), math.sqrt(dx * dx + dy * dy));
  }

  void _runRevealSegment(double target, {int? retreatCapMs}) {
    final AnimationController? controller = _revealController;
    if (controller == null || _revealImage == null) return;
    _revealSegmentTarget = target;
    _revealTeardownPending = false;
    final double travel = (target - controller.value).abs();
    if (travel < 0.0005) {
      _onRevealSegmentEnd(target);
      return;
    }
    int ms = (_revealDuration.inMilliseconds * travel).round();
    ms = retreatCapMs != null
        ? ms.clamp(80, retreatCapMs)
        : ms.clamp(120, _revealDuration.inMilliseconds);
    // 用 TickerFuture 判定自然结束：被打断的旧 animateTo 其 TickerFuture 永不完结，
    // 不会因 animateTo 方向恒为 forward 而把「反向到 0」误判成完成保留新主题。
    controller
        .animateTo(
          target,
          duration: Duration(milliseconds: ms),
          curve: Curves.linear,
        )
        .then((_) {
          if (!mounted || !identical(controller, _revealController)) return;
          _onRevealSegmentEnd(target);
        });
  }

  void _onRevealSegmentEnd(double at) {
    if (_revealController == null ||
        _revealImage == null ||
        _revealTeardownPending) {
      return;
    }

    if (at < 0.5) {
      // 反向回到 0：圆孔闭合、屏幕 100% 被源主题 A 快照覆盖
      final int? queued = _queuedTarget;
      if (queued != null && queued != _revealFromMode) {
        // S1 无缝接力：不拆遮罩、不重截图，在 controller=0 处直接换目标切实时层
        final Offset? queuedPos = _queuedGlobalPosition ?? _lastPressPosition;
        _queuedTarget = null;
        _queuedGlobalPosition = null;
        final AnimationController controller = _revealController!;
        controller.stop();
        controller.value = 0;
        final (Offset origin, double maxR) = _originAndRadiusAt(queuedPos);
        _revealOrigin = origin;
        _revealMaxR = maxR;
        _revealTargetMode = queued;
        _revealSegmentTarget = 1;
        _intentThemeMode = queued;
        if (queued == modeWallpaper) {
          unawaited(WallpaperService.instance.ensureInitialized());
        }
        setState(() {});
        ref.read(themeProvider.notifier).changeThemeInstant(queued);
        _runRevealSegment(1);
        return;
      }
      _queuedTarget = null;

      // 同目标反悔落定：先在快照盖满下恢复实时层源主题，确认两帧上屏后再撤快照
      _revealTeardownPending = true;
      _revealController!.stop();
      _intentThemeMode = _revealFromMode;
      if (_revealDisableFollowSystem) {
        SpUtil.putBool(spThemeFollowSystem, _revealFollowSystemBefore);
      }
      ref.read(themeProvider.notifier).changeThemeInstant(_revealFromMode);
      setState(() {});
      _teardownSnapshotAfterLiveReady();
      return;
    }

    // 正向到达 1：遮罩已 100% 透明，可直接撤掉（实时层本来就是目标主题，零跳变）
    final ui.Image? oldImage = _revealImage;
    final AnimationController? oldController = _revealController;
    oldController?.stop();
    _revealImage = null;
    _revealController = null;
    _revealTeardownPending = false;
    _intentThemeMode = null;
    _queuedTarget = null;
    _releaseRevealOwner();
    setState(() {});
    _retireImageAfterFrame(oldImage);
    _retireControllerAfterFrame(oldController);
  }

  Future<void> _teardownSnapshotAfterLiveReady() async {
    final int token = ++_teardownToken;
    // 等两帧让恢复后的实时层（含壁纸层/玻璃模糊）真实上屏，而非只数死计时器
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted || token != _teardownToken || !_revealTeardownPending) {
      return;
    }
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted || token != _teardownToken || !_revealTeardownPending) {
      return;
    }

    if (ref.read(themeProvider).themeMode != _revealFromMode) {
      ref.read(themeProvider.notifier).changeThemeInstant(_revealFromMode);
      await SchedulerBinding.instance.endOfFrame;
      if (!mounted || token != _teardownToken || !_revealTeardownPending) {
        return;
      }
    }

    final ui.Image? oldImage = _revealImage;
    final AnimationController? oldController = _revealController;
    oldController?.stop();
    _revealImage = null;
    _revealController = null;
    _revealTeardownPending = false;
    _intentThemeMode = null;
    _releaseRevealOwner();
    setState(() {});
    _retireImageAfterFrame(oldImage);
    _retireControllerAfterFrame(oldController);
  }

  void _releaseRevealOwner() {
    final int owner = _revealOwner;
    _revealOwner = 0;
    if (themeRevealOwners.release(owner)) {
      ref.read(themeRevealActiveProvider.notifier).state = false;
    }
  }

  void _retireImageAfterFrame(ui.Image? image) {
    if (image == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => image.dispose());
  }

  void _retireControllerAfterFrame(AnimationController? controller) {
    if (controller == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_revealController, controller)) controller.dispose();
    });
  }

  /// 羽化圆形遮罩：圆心透明（露出下层新主题）→ 向外渐层 → 完全不透明（旧主题快照）
  Widget _buildRevealMask() {
    final AnimationController? controller = _revealController;
    final ui.Image? image = _revealImage;
    if (controller == null || image == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        final double p = controller.value.clamp(0.0, 1.0);
        final double radius =
            (_revealMaxR + _revealFeather) * Curves.easeInOutCubic.transform(p);
        // 半径 0：整页仍由旧主题快照覆盖
        if (radius <= 0.5) return child!;
        final double core = math.max(0.0, radius - _revealFeather);
        final List<Color> colors;
        final List<double> stops;
        if (core <= 0.5) {
          colors = const <Color>[
            Color(0x00000000),
            Color(0x47000000),
            Color(0x9E000000),
            Color(0xE0000000),
            Color(0xFF000000),
          ];
          stops = const <double>[0, 0.35, 0.65, 0.85, 1];
        } else {
          final double span = radius - core;
          colors = const <Color>[
            Color(0x00000000),
            Color(0x00000000),
            Color(0x47000000),
            Color(0x9E000000),
            Color(0xE0000000),
            Color(0xFF000000),
          ];
          stops = <double>[
            0,
            (core / radius).clamp(0.0, 1.0),
            ((core + span * 0.35) / radius).clamp(0.0, 1.0),
            ((core + span * 0.65) / radius).clamp(0.0, 1.0),
            ((core + span * 0.85) / radius).clamp(0.0, 1.0),
            1,
          ];
        }
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect bounds) =>
              ui.Gradient.radial(_revealOrigin, radius, colors, stops),
          child: child,
        );
      },
      child: RawImage(image: image, fit: BoxFit.fill),
    );
  }

  @override
  void dispose() {
    _teardownToken++;
    final bool hadSession =
        _revealPreparing || _hasActiveReveal || _revealTeardownPending;
    final int owner = _revealOwner;
    _revealOwner = 0;

    // 退出页面时的归账意图（此时本页遮罩随页面销毁消失，露出的是实时层）：
    // - 仍在捕获准备期 → 实时层从未变过，保持来源主题并回滚跟随系统；
    // - 异目标 S1 排队中 → 归账到用户最新目标 _queuedTarget；
    // - 正向扩散中 → 归账到目标端点 _revealTargetMode（实时层已是它）；
    // - 反向回源途中 → 归账回来源 _revealFromMode（用户已反悔取消）。
    final int settleMode = _revealPreparing
        ? _preparingFromMode
        : (_queuedTarget ??
              (_revealSegmentTarget < 1 ? _revealFromMode : _revealTargetMode));
    final bool restoreFollowSystem = _revealPreparing
        ? _preparingDisableFollowSystem
        : (_revealDisableFollowSystem &&
              _queuedTarget == null &&
              _revealSegmentTarget < 1);
    final bool followBefore = _revealPreparing
        ? _preparingFollowSystemBefore
        : _revealFollowSystemBefore;

    // 在同步 dispose 阶段先取出全局 notifier 引用，微任务里不再访问已卸载的 ref
    final ThemeViewModel model = ref.read(themeProvider.notifier);
    final StateController<bool> revealFlag = ref.read(
      themeRevealActiveProvider.notifier,
    );

    _revealController?.dispose();
    _revealController = null;
    _revealImage?.dispose();
    _revealImage = null;
    _revealPreparing = false;
    _revealTeardownPending = false;
    _queuedTarget = null;

    if (hadSession || owner != 0) {
      Future.microtask(() {
        final bool canSettle = owner != 0
            ? themeRevealOwners.release(owner)
            : themeRevealOwners.activeOwner == 0;
        // 若已有新页面/新会话接管扩散标记，本旧实例绝不清它的 flag、不改它的主题
        if (!canSettle) return;
        if (restoreFollowSystem) {
          SpUtil.putBool(spThemeFollowSystem, followBefore);
        }
        if (owner != 0 && model.themeMode != settleMode) {
          // flag 仍为 true 时切色是瞬时的（duration=0），不会触发 600ms 插值
          model.changeThemeInstant(settleMode);
        }
        if (owner != 0) {
          revealFlag.state = false;
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _ = ref.watch(themeProvider);
    SystemBean? systemBean;

    try {
      systemBean = getIt<SystemBean>(
        instanceName: (SingleAccountPageState.of(context)?.index ?? 0)
            .toString(),
      );
    } catch (e) {
      systemBean = SystemBean(version: "2.10.13", fromAutoGet: false);
    }

    // 页面转场动画开关：开=经典右侧滑入，关=容器展开（从点击卡片展开/收回原处）；
    // 每次进页即时生效，无需重启。两版内容相同、只是位置不同：
    // 壁纸版排在「通用功能」第一行，主题版排在「日志内容自动滚动」之后，所以先建成变量再按包摆放。
    final Widget classicTransitionRow = SettingsSwitchRow(
      icon: CupertinoIcons.arrow_right_circle,
      title: "经典页面转场（右侧滑入）",
      value: SpUtil.getBool(spClassicPageTransition, defValue: false),
      onChanged: (open) async {
        await SpUtil.putBool(spClassicPageTransition, open);
        setState(() {});
      },
    );

    // 其它外观：赛博模式下背景透明，让 CyberBackground 的渐变透出，否则用主题底色；
    // 壁纸模式：恒透明，让全局壁纸层透过（壁纸版写法）
    final scaffold = Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: ref.watch(themeProvider).themeColor.pageBgClear(),
      appBar: QlAppBar(title: "系统设置"),
      body: SpringScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Visibility(
              visible:
                  Platform.isIOS ||
                  SpUtil.getInt(spVIP, defValue: typeNormal) != typeNormal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 15),
                  const SectionHeader(title: "VIP功能"),
                  const SizedBox(height: 10),
                  AppSettingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SettingsSwitchRow(
                          icon: CupertinoIcons.smiley,
                          title: "指纹 / 面容解锁",
                          value: SpUtil.getBool(spOpenAuth, defValue: false),
                          onChanged: (open) async {
                            await SpUtil.putBool(spOpenAuth, open);
                            setState(() {});
                          },
                        ),
                        settingsDivider,
                        SettingsSwitchRow(
                          icon: CupertinoIcons.wand_stars_inverse,
                          title: "单实例模式",
                          value: SpUtil.getBool(
                            spSingleInstance,
                            defValue: false,
                          ),
                          onChanged: (open) async {
                            SpUtil.putBool(spSingleInstance, open);
                            setState(() {});
                          },
                          trailing: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              showConfirmDialog(
                                context,
                                title: '温馨提示',
                                content: '开启后可关闭多容器同时在线功能，减少APP对系统内存的消耗，通过长按首页 我的 切换账号',
                                cancelLabel: '知道了',
                                confirmLabel: '确定',
                                danger: false,
                              );
                            },
                            child: const Icon(
                              CupertinoIcons.question_circle,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        // 外观开关：白色主题
                        settingsDivider,
                        // 指针按下位置作为扩散圆心（行内任意位置按下均可记录）
                        Listener(
                          onPointerDown: _onThemePointerDown,
                          child: SettingsSwitchRow(
                            icon: CupertinoIcons.sun_max,
                            title: "白色主题",
                            // 显示值跟随扩散分段目标：反向时开关立刻回位（按钮本身也可打断）
                            value: _displayThemeMode == modeWhite,
                            onChanged: (_) {
                              _switchThemeWithReveal(
                                _targetForToggleSwitch(
                                  isOn: (m) => m == modeWhite,
                                  onTarget: modeWhite,
                                  offTarget: modeLight,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            const SectionHeader(title: "通用功能"),
            const SizedBox(height: 10),
            AppSettingsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SettingsSwitchRow(
                    icon: CupertinoIcons.doc_text,
                    title: "任务自动弹出日志",
                    value: SpUtil.getBool(spAutoShowLog, defValue: true),
                    onChanged: (open) async {
                      await SpUtil.putBool(spAutoShowLog, open);
                      setState(() {});
                    },
                  ),
                  settingsDivider,
                  SettingsSwitchRow(
                    icon: Icons.abc_sharp,
                    title: "代码显示行号",
                    value: SpUtil.getBool(spShowLine, defValue: false),
                    onChanged: (open) async {
                      await SpUtil.putBool(spShowLine, open);
                      setState(() {});
                    },
                  ),
                  settingsDivider,
                  SettingsSwitchRow(
                    icon: CupertinoIcons.text_alignleft,
                    title: "代码自动换行",
                    value: SpUtil.getBool(spShowWrap, defValue: false),
                    onChanged: (open) async {
                      await SpUtil.putBool(spShowWrap, open);
                      setState(() {});
                    },
                  ),
                  settingsDivider,
                  SettingsSwitchRow(
                    icon: CupertinoIcons.arrow_down_doc,
                    title: "日志内容自动滚动",
                    value: SpUtil.getBool(
                      spLogAutoJump2Bottom,
                      defValue: false,
                    ),
                    onChanged: (open) async {
                      await SpUtil.putBool(spLogAutoJump2Bottom, open);
                      setState(() {});
                    },
                  ),
                  // 外观开关：「经典页面转场」「深色模式」「壁纸模式」「毛玻璃效果」「跟随系统」，
                  // 加上 VIP 卡片里的「白色主题」
                  ...[
                    settingsDivider,
                    classicTransitionRow,
                    settingsDivider,
                    // 指针按下位置作为扩散圆心；切换走羽化圆形扩散
                    Listener(
                      onPointerDown: _onThemePointerDown,
                      child: SettingsSwitchRow(
                        icon: CupertinoIcons.moon_circle,
                        title: "深色模式",
                        // 显示值跟随扩散分段目标：反向时开关立刻回位（按钮本身也可打断）。
                        // 壁纸模式属于深色（ADR-0008）：此时显示为开，关它去浅色
                        value: _isDarkSide(_displayThemeMode),
                        onChanged: (_) {
                          _switchThemeWithReveal(
                            _targetForToggleSwitch(
                              isOn: _isDarkSide,
                              onTarget: modeCyber,
                              offTarget: modeLight,
                            ),
                          );
                        },
                      ),
                    ),
                    settingsDivider,
                    // 壁纸模式（ADR-0008）：开 = 壁纸背景 + 玻璃外壳的深色外观，关 = 回到赛博深色。
                    // 「壁纸设置」「模糊调节」在「我的」页，随这个开关显示 / 隐藏
                    Listener(
                      onPointerDown: _onThemePointerDown,
                      child: SettingsSwitchRow(
                        icon: CupertinoIcons.photo,
                        title: "壁纸模式",
                        value: _displayThemeMode == modeWallpaper,
                        onChanged: (_) {
                          // 壁纸服务初始化已收口进扩散准备阶段，避免行回调 await 期连点竞态
                          _switchThemeWithReveal(
                            _targetForToggleSwitch(
                              isOn: (m) => m == modeWallpaper,
                              onTarget: modeWallpaper,
                              offTarget: modeCyber,
                            ),
                          );
                        },
                      ),
                    ),
                    settingsDivider,
                    // 毛玻璃效果开关
                    SettingsSwitchRow(
                      icon: CupertinoIcons.sparkles,
                      title: "毛玻璃效果",
                      value: SpUtil.getBool(spBlurEffect, defValue: true),
                      onChanged: (open) async {
                        await setBlurEffect(ref, open);
                        setState(() {});
                      },
                    ),
                    settingsDivider,
                    // 跟随系统也走同一套羽化圆形扩散（指针位置为圆心）
                    Listener(
                      onPointerDown: _onThemePointerDown,
                      child: SettingsSwitchRow(
                        icon:
                            SchedulerBinding
                                    .instance
                                    .platformDispatcher
                                    .platformBrightness ==
                                Brightness.dark
                            ? CupertinoIcons.moon_circle
                            : CupertinoIcons.sun_max,
                        title: "跟随系统",
                        value: SpUtil.getBool(
                          spThemeFollowSystem,
                          defValue: false,
                        ),
                        onChanged: (_) {
                          // 以真实开关状态取反，避免依赖可能滞后的回调值
                          final bool enable = !SpUtil.getBool(
                            spThemeFollowSystem,
                            defValue: false,
                          );
                          SpUtil.putBool(spThemeFollowSystem, enable);
                          if (enable) {
                            // 开启跟随系统：按系统亮度切主题，复用同一套扩散动画
                            final ThemeViewModel model = ref.read(
                              themeProvider.notifier,
                            );
                            final int target = model.systemThemeMode;
                            if (target != _displayThemeMode) {
                              _switchThemeWithReveal(
                                target,
                                disableFollowSystem: false,
                                followSystemBefore: false,
                              );
                            } else {
                              setState(() {});
                            }
                          } else if (_sessionActive) {
                            // 关闭跟随系统时正在扩散 → 反向取消回来源主题，跟随系统保持显式关闭
                            _switchThemeWithReveal(
                              _revealPreparing
                                  ? _preparingFromMode
                                  : _revealFromMode,
                              disableFollowSystem: false,
                            );
                          } else {
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ],
                  Visibility(
                    visible: !(systemBean.fromAutoGet ?? false),
                    child: settingsDivider,
                  ),
                  Visibility(
                    visible: !(systemBean.fromAutoGet ?? false),
                    child: SettingsTapRow(
                      icon: CupertinoIcons.paperplane,
                      title: "变更服务器版本号",
                      onTap: () => _updateVersion(context),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "(${systemBean.version})",
                            style: TextStyle(
                              color: ref
                                  .watch(themeProvider)
                                  .themeColor
                                  .descColor(),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: SizedBox(
                width: MediaQuery.of(context).size.width - 40,
                child: ButtonWidget(
                  title: "退出登录",
                  onTap: () {
                    showConfirmDialog(
                      context,
                      title: '确认退出登录吗?',
                      content: '',
                      danger: true,
                      confirmLabel: '退出',
                    ).then((confirmed) {
                      if (!context.mounted) return;
                      if (confirmed == true) {
                        SingleAccountPageState.ofUserInfo(context).updateToken(
                          SingleAccountPageState.of(context)?.index ?? 0,
                          SingleAccountPageState.ofUserInfo(context).host,
                          "",
                          false,
                          // 使用 rawAlias 避免退出登录时把 host 当作 alias 保存（壁纸版修复，两个包都要）
                          SingleAccountPageState.ofUserInfo(context).rawAlias,
                        );
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil(Routes.routeLogin, (p) {
                              return false;
                            });
                      }
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: SizedBox(
                width: MediaQuery.of(context).size.width - 40,
                child: ButtonWidget(
                  title: "退出登录并清空本地数据",
                  onTap: () {
                    showConfirmDialog(
                      context,
                      title: '确认退出登录并清空账号本地数据吗?',
                      content: '',
                      danger: true,
                      confirmLabel: '清空并退出',
                    ).then((confirmed) {
                      if (!context.mounted) return;
                      if (confirmed == true) {
                        clearData(context);
                        Navigator.of(context)
                            .pushNamedAndRemoveUntil(Routes.routeLogin, (p) {
                              return false;
                            });
                      }
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
    final Widget page = AppPage(child: scaffold);
    // 主题扩散：下层为实时页（新主题），上层为根边界源主题快照（含壁纸层）。
    // 快照尺寸与圆心都基于根边界坐标系，这里按两者全局原点差动态摆放并 1:1 对齐像素；
    // clipBehavior 置 none 防止状态栏等根区域被本页 Stack 裁掉。
    Offset maskOffset = Offset.zero;
    if (_revealImage != null) {
      final RenderBox? captureBox =
          rootThemeCaptureKey.currentContext?.findRenderObject() as RenderBox?;
      final RenderBox? stackBox = context.findRenderObject() as RenderBox?;
      if (captureBox != null && stackBox != null && stackBox.hasSize) {
        maskOffset =
            captureBox.localToGlobal(Offset.zero) -
            stackBox.localToGlobal(Offset.zero);
      }
    }
    return Stack(
      clipBehavior: _revealImage != null ? Clip.none : Clip.hardEdge,
      children: [
        page,
        if (_revealImage != null && _revealController != null)
          Positioned(
            left: maskOffset.dx,
            top: maskOffset.dy,
            width: _revealImageSize.width,
            height: _revealImageSize.height,
            child: IgnorePointer(child: _buildRevealMask()),
          ),
      ],
    );
  }

  void clearData(BuildContext context) {
    getIt<MultiAccountUserInfoViewModel>().removeHistoryAccount(
      SingleAccountPageState.ofUserInfo(context).host,
    );
    SingleAccountPageState.ofUserInfo(context)
        .clearCurrentInfo(SingleAccountPageState.of(context)?.index ?? 0);
  }

  void _updateVersion(BuildContext context) async {
    String? host = SingleAccountPageState.ofUserInfo(context).host;

    String currentVersion =
        getIt<SystemBean>(
          instanceName: (SingleAccountPageState.of(context)?.index ?? 0)
              .toString(),
        ).version ??
        '';

    final result = await showInputDialog(
      context,
      title: '请输入版本号',
      content: '当前版本: $currentVersion',
      hintText: '请输入版本号',
      initialValue: currentVersion,
    );

    if (result == null) return;
    final trimmed = result.trim();
    if (trimmed.isEmpty) return;
    if (!context.mounted) return;

    PanelVersionHistory.record(host, trimmed);
    SingleAccountPageState.of(context)?.registerSystemBean(trimmed, false);
    setState(() {});
  }

  void commitLogDel(int time) async {
    var response = await SingleAccountPageState.ofApi(context).logDelTime(time);
    if (response.success) {
      "修改成功".toast();
    } else {
      response.message?.toast();
    }
  }
}
