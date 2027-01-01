
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/ui/app_toast.dart';

import '../main.dart';

extension ContextExt on BuildContext {
  T read<T>(ProviderBase<T> provider) {
    return ProviderScope.containerOf(this, listen: false).read(provider);
  }
}

extension StringExt on String {
  /// 短提示：统一走 [AppToast] 底部弹窗同款高光卡片（底部高度 84，键盘自动避让）。
  /// 无根 Overlay 时由 [AppToast] 自动回退原生底部 Toast，调用签名不变。
  void toast() {
    if (isEmpty) return;
    AppToast.show(this, duration: const Duration(seconds: 2));
  }

  /// 长提示：同一底部高光卡片，展示约 3.5 秒。
  void toast2() {
    if (isEmpty) return;
    AppToast.show(this, duration: const Duration(milliseconds: 3500));
  }

  void log() {
    logger.i(this);
  }
}
