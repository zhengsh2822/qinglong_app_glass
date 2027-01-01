import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/glow_sheet.dart';
import 'package:qinglong_app/base/ui/keyboard_inset.dart';
import 'package:qinglong_app/main.dart' show navigatorState;

/// 全局统一的主题轻提示卡片（取代原先原生灰胶囊、描边胶囊等样式）。
///
/// 视觉与底部弹窗 / 高光卡片完全一致：
/// - 外壳直接复用底部弹层组件 [GlowSheetContainer]（G2 圆角 18、细软内发光高光边框、
///   浅色 `#F7F7F7` 白边浅灰高光 / 深色 cardBg 青色系柔光），不再自绘生硬粗描边；
/// - 文字读 `themeProvider` 的 `titleColor()` 与全局 `textWeightProvider` 字重，图标用主色。
///
/// 位置：统一在屏幕下方 [kAppToastBottom]（原 AgentToast 的底部高度 84），
/// 水平居中且不遮挡底部导航栏；键盘弹起由 [KeyboardAvoidingView] 自动顶到键盘上方。
///
/// 挂载：优先挂根 `Navigator`（`navigatorState`）的 Overlay；拿不到根 Overlay 时
/// （启动早期、未挂 `navigatorState` 的独立测试等）自动回退原生底部 Toast。
class AppToast {
  AppToast._();

  /// 底部提示卡片距屏幕底边的基准高度（保留原底部提示高度）。
  static const double kAppToastBottom = 84;

  static OverlayEntry? _entry;
  static VoidCallback? _dismiss;

  static bool get isShowing => _entry != null;

  static void show(
    String message, {
    BuildContext? context,
    IconData? icon,
    Duration duration = const Duration(seconds: 2),
  }) {
    if (message.isEmpty) return;
    hide();

    final OverlayState? overlay = _resolveOverlay(context);
    if (overlay == null || !overlay.mounted) {
      _fallbackNative(message, duration);
      return;
    }

    late final AnimationController controller;
    controller = AnimationController(
      vsync: _ToastTicker(),
      duration: const Duration(milliseconds: 150),
      reverseDuration: const Duration(milliseconds: 120),
    );

    late final OverlayEntry entry;
    bool removed = false;

    void remove() {
      // 身份守卫：只允许当前这一条移除自己；旧 toast 的延时回调绝不能清掉新 toast。
      if (removed || !identical(_entry, entry)) return;
      removed = true;
      _entry = null;
      _dismiss = null;
      controller.reverse().whenComplete(() {
        entry.remove();
        controller.dispose();
      });
    }

    _dismiss = remove;

    entry = OverlayEntry(
      builder: (ctx) => _AppToastCard(
        message: message,
        icon: icon,
        animation: controller,
      ),
    );

    _entry = entry;
    overlay.insert(entry);
    controller.forward();

    Future<void>.delayed(duration, remove);
  }

  /// 提前关闭当前正在显示的提示（若正处回退原生 Toast 则无操作）。
  static void hide() => _dismiss?.call();

  static OverlayState? _resolveOverlay(BuildContext? context) {
    final OverlayState? rootOverlay = navigatorState.currentState?.overlay;
    if (rootOverlay != null) return rootOverlay;
    if (context != null && context.mounted) {
      return Overlay.maybeOf(context, rootOverlay: true) ??
          Overlay.maybeOf(context);
    }
    return null;
  }

  static void _fallbackNative(String message, Duration duration) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: duration.inSeconds >= 3 ? Toast.LENGTH_LONG : Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
    );
  }
}

class _AppToastCard extends ConsumerWidget {
  final String message;
  final IconData? icon;
  final Animation<double> animation;

  const _AppToastCard({
    required this.message,
    required this.icon,
    required this.animation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final Color textColor = theme.themeColor.titleColor();
    final Color accent = theme.primaryColor;
    final FontWeight fw = FontWeight(ref.watch(textWeightProvider));

    final Widget card = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: ThemeColorsScope(
          colors: theme.themeColor,
          child: GlowSheetContainer(
            key: const Key('app-toast-capsule'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 16, color: accent),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: fw,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Positioned(
      left: 0,
      right: 0,
      bottom: AppToast.kAppToastBottom,
      child: KeyboardAvoidingView(
        child: Align(
          alignment: Alignment.center,
          child: Material(
            color: Colors.transparent,
            child: IgnorePointer(
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ),
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 供 Overlay 内动画使用的极简 ticker。
class _ToastTicker implements TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}
