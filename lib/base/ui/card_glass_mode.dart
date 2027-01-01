import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 壁纸卡片样式开关（取代旧卡片模糊数值滑块）：
/// - `true`（默认）：毛玻璃卡（prism 清透棱镜，无青色外描边）；
/// - `false`：纯色卡（原 `cardSolidColor` 纯色样式 + 原 `cardStroke` 描边）。
///
/// 背景：旧卡片模糊数值调节是为当年高斯模糊卡顿设计的；prism 玻璃已足够流畅省电，
/// 故去掉数值滑块，仅保留「毛玻璃卡 / 纯色卡」二态开关，并立即驱动所有卡片响应切换。
final cardGlassEnabledProvider = StateProvider<bool>((ref) {
  return SpUtil.getBool(spCardGlassEnabled, defValue: true);
});

/// 项目其余仍用高斯模糊的组件固定默认模糊值（统一为 4，不再读 `spCardBlurSigma` 滑块）。
const double kFixedGlassBlurSigma = 4.0;

/// 同步读取当前卡片是否为毛玻璃模式（供非 Widget 同步路径如 `isCardSolidMode()` 使用）。
bool isCardGlassModeEnabledSync() {
  return SpUtil.getBool(spCardGlassEnabled, defValue: true);
}

/// 切换卡片样式并持久化，同时刷新 `cardGlassEnabledProvider` 让所有监听卡片立即重建。
Future<void> setCardGlassEnabled(WidgetRef ref, bool enabled) async {
  await SpUtil.putBool(spCardGlassEnabled, enabled);
  ref.read(cardGlassEnabledProvider.notifier).state = enabled;
}
