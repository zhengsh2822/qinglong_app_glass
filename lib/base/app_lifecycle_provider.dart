import 'dart:async';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as widgets;
import 'package:qinglong_app/base/http/http_cache.dart';

/// 应用前后台生命周期状态
enum AppLifecycleState {
  /// 应用在前台
  foreground,
  /// 应用在后台
  background,
}

/// 同步判断当前是否可执行前台周期任务：同时校验引擎生命周期与进程级前后台状态。
bool isAppForegroundNow() {
  final ws = widgets.WidgetsBinding.instance.lifecycleState;
  final engineForeground =
      ws == null || ws == widgets.AppLifecycleState.resumed;
  return engineForeground && AppLifecycleProvider.instance.isForeground;
}

/// 金标联盟公平运行内存机制：内存事件类型
enum MemoryEvent {
  /// 系统内存压力（onTrimMemory 回调）
  pressure,
  /// 金标联盟内存预警（itgsa.intent.action.TRIM）
  trim,
  /// 金标联盟应用查杀（itgsa.intent.action.KILL）
  kill,
}

/// 金标联盟公平调度：应用前后台生命周期感知 Provider
///
/// 通过 EventChannel 监听 Kotlin 端 ProcessLifecycleOwner 的前后台切换事件，
/// 暴露为 [Stream] 供 Flutter 端订阅。
///
/// 核心用途：让 [Timer.periodic] 轮询类页面（如 intime_log 每 2 秒刷新日志）
/// 在应用进入后台时立即暂停轮询，避免无意义地占用 CPU 和网络资源。
///
/// 与 Flutter 自带 [WidgetsBindingObserver.didChangeAppLifecycleState] 的区别：
/// - Flutter 自带的生命周期回调基于 Activity 优先级，对单 Activity 应用足够
/// - 但本组件通过 ProcessLifecycleOwner 直接监听进程级前后台切换，更准确，
///   并复用同一个 channel 推送内存压力事件，便于未来扩展
class AppLifecycleProvider {
  static const _channel = EventChannel('com.qlapp.qinglong_app/lifecycle');

  static AppLifecycleProvider? _instance;

  static AppLifecycleProvider get instance {
    _instance ??= AppLifecycleProvider._();
    return _instance!;
  }

  AppLifecycleProvider._();

  StreamController<AppLifecycleState>? _controller;
  StreamController<MemoryEvent>? _memoryController;
  StreamSubscription? _platformSub;
  AppLifecycleState _currentState =
      widgets.WidgetsBinding.instance.lifecycleState ==
              widgets.AppLifecycleState.paused
          ? AppLifecycleState.background
          : AppLifecycleState.foreground;

  /// 当前应用前后台状态（读取前确保已订阅事件流）
  AppLifecycleState get currentState {
    _ensureInitialized();
    return _currentState;
  }

  /// 应用是否在前台（读取前确保已订阅事件流）
  bool get isForeground {
    _ensureInitialized();
    return _currentState == AppLifecycleState.foreground;
  }

  /// 应用前后台状态变化流
  ///
  /// 订阅后会立即收到当前状态，之后每次切换都会推送新状态。
  Stream<AppLifecycleState> get stream {
    _ensureInitialized();
    return _controller!.stream;
  }

  /// 内存事件流
  ///
  /// 金标联盟公平运行内存机制：
  /// - [MemoryEvent.pressure]：系统内存压力（onTrimMemory），应释放缓存
  /// - [MemoryEvent.trim]：金标联盟内存预警（itgsa.intent.action.TRIM），应释放图片/HTTP 缓存
  /// - [MemoryEvent.kill]：金标联盟应用查杀（itgsa.intent.action.KILL），应立即释放所有资源
  ///
  /// 订阅后本 Provider 会自动执行默认的内存清理（清空图片缓存和 HTTP 缓存），
  /// 订阅者可额外响应（如清空业务缓存、保存未提交数据等）。
  Stream<MemoryEvent> get memoryEventStream {
    _ensureInitialized();
    return _memoryController!.stream;
  }

  void _ensureInitialized() {
    if (_controller != null) return;
    _controller = StreamController<AppLifecycleState>.broadcast();
    _memoryController = StreamController<MemoryEvent>.broadcast();
    // 仅 Android 平台需要监听（iOS 不适用 ProcessLifecycleOwner）
    if (Platform.isAndroid) {
      _platformSub = _channel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event is String) {
            switch (event) {
              case 'foreground':
                _currentState = AppLifecycleState.foreground;
                _controller!.add(_currentState);
                break;
              case 'background':
                _currentState = AppLifecycleState.background;
                _controller!.add(_currentState);
                break;
              case 'memory_pressure_light':
                // TRIM_MEMORY_RUNNING_LOW：轻度压力，只收缩未在屏 LRU，不清可见图片与全部 HTTP 缓存
                _handleMemoryEvent(MemoryEvent.pressure, aggressive: false);
                break;
              case 'memory_pressure':
                // TRIM_MEMORY_COMPLETE：极度紧张，彻底清理
                _handleMemoryEvent(MemoryEvent.pressure, aggressive: true);
                break;
              case 'memory_trim':
                // itgsa TRIM 内存预警：做温和收缩，避免误伤壁纸与业务缓存
                _handleMemoryEvent(MemoryEvent.trim, aggressive: false);
                break;
              case 'memory_kill':
                _handleMemoryEvent(MemoryEvent.kill, aggressive: true);
                break;
            }
          }
        },
        onError: (Object error) {
          // EventChannel 错误静默处理，避免影响订阅者
        },
      );
    }
  }

  /// 处理内存事件：执行分级默认清理 + 推送给订阅者
  void _handleMemoryEvent(MemoryEvent event, {required bool aggressive}) {
    _performDefaultCleanup(event, aggressive: aggressive);
    _memoryController?.add(event);
  }

  /// 默认内存分级清理（纯逻辑见 [cleanMemoryForLevel]，抽出便于单元测试直接验证）。
  void _performDefaultCleanup(MemoryEvent event, {required bool aggressive}) {
    try {
      cleanMemoryForLevel(
        aggressive: aggressive,
        clearLiveImagesOnKill: event == MemoryEvent.kill,
        onClearImages: () => PaintingBinding.instance.imageCache.clear(),
        onClearLiveImages: () =>
            PaintingBinding.instance.imageCache.clearLiveImages(),
        onShrinkImageCache: () {
          final cache = PaintingBinding.instance.imageCache;
          final int originalBytes = cache.maximumSizeBytes;
          if (originalBytes > 1024) {
            // 临时减半上限触发未引用 LRU 条目立即淘汰（保留可见图片），随后恢复原上限
            cache.maximumSizeBytes = originalBytes ~/ 2;
            cache.maximumSizeBytes = originalBytes;
          }
        },
      );
    } catch (_) {
      // 清理过程中任何异常都忽略，避免影响订阅者
    }
  }

  /// 分级内存清理纯逻辑（供单元测试注入计数回调直接断言）：
  /// - 轻度/预警（[aggressive] = false）：收缩未在屏图片 LRU + 按保留上限裁剪 HTTP 缓存（保留热数据与实例）；
  /// - 重度（pressure COMPLETE）：清空图片缓存与全部 HTTP 缓存；
  /// - KILL（[clearLiveImagesOnKill] = true）：额外清理 live 图片引用。
  static void cleanMemoryForLevel({
    required bool aggressive,
    bool clearLiveImagesOnKill = false,
    required void Function() onClearImages,
    required void Function() onClearLiveImages,
    required void Function() onShrinkImageCache,
    void Function(int keepEntriesPerAccount)? onPruneHttp,
  }) {
    if (aggressive) {
      onClearImages();
      HttpCache.clearAll();
      if (clearLiveImagesOnKill) onClearLiveImages();
    } else {
      onShrinkImageCache();
      if (onPruneHttp != null) {
        onPruneHttp(100);
      } else {
        HttpCache.pruneForMemoryPressure(keepEntriesPerAccount: 100);
      }
    }
  }

  /// 释放资源（仅在应用退出时调用，通常不需要手动调用）
  void dispose() {
    _platformSub?.cancel();
    _platformSub = null;
    _controller?.close();
    _controller = null;
    _memoryController?.close();
    _memoryController = null;
  }
}
