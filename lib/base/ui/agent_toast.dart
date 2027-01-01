import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/ui/app_toast.dart';

/// 轻量浮动提示（保留原 API，内部统一收口到 [AppToast] 高光卡片）。
///
/// - 外观复用底部弹窗同款 [GlowSheetContainer] 高光卡片外壳，文字跟随当前主题；
/// - 保持原底部高度 bottom: 84，键盘弹起由 [KeyboardAvoidingView] 上移；
/// - `IgnorePointer` 不拦截点击，支持外部组件手动调 [hide] 关闭。
class AgentToast {
  AgentToast._();

  static bool get isShowing => AppToast.isShowing;

  static void show(
    BuildContext context,
    String message, {
    IconData? icon = Icons.check_circle_outline,
    Duration duration = const Duration(seconds: 2),
  }) {
    AppToast.show(
      message,
      context: context,
      icon: icon,
      duration: duration,
    );
  }

  /// 提前关闭当前提示。
  static void hide() => AppToast.hide();
}
