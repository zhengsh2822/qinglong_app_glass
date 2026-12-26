import 'package:qinglong_app/base/theme.dart' show modeCyber;

/// 壁纸外观值（ADR-0007）：合并版给「壁纸模式」分配的新外观值，不改赛博值（3）的含义。
///
/// 单包形态由启动流程调用（`migrateAppearanceOnLaunch()`，见 appearance.dart）把它接上线。
const int modeWallpaper = 4;

/// 首次启动时的外观值迁移（纯函数，不碰存储）。
///
/// 两版的外观值在存储里同值不同义：主题版的 3 是赛博黑底，壁纸版的 3 是壁纸模式（壁纸版启动时
/// 会把别的值强制改写成 3）。所以只有「来自壁纸版」且外观值是赛博值时才改写成 [modeWallpaper]；
/// 其余情况原样返回（存储里没有值时传入 null，也返回 null，由调用方取默认值）。
///
/// 不保留壁纸版的无条件强制改写：主题版赛博用户升级后还是赛博；主题版用户装过壁纸版后，
/// 原来的外观选择也还在。
///
/// [fromWallpaperEdition]：这台设备是否装过壁纸版（由调用方按壁纸版独有的存储键判断）。
int? resolveAppearanceOnLaunch({
  required int? storedMode,
  required bool fromWallpaperEdition,
}) {
  if (fromWallpaperEdition && storedMode == modeCyber) {
    return modeWallpaper;
  }
  return storedMode;
}
