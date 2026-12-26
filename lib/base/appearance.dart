import 'package:flutter/foundation.dart';
import 'package:qinglong_app/base/appearance_migration.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/utils/app_config_backup.dart' show AppConfigBackup;
import 'package:qinglong_app/utils/sp_utils.dart';

export 'package:qinglong_app/base/appearance_migration.dart'
    show modeWallpaper, resolveAppearanceOnLaunch;

/// 当前外观值的全局只读镜像（阶段 3：取代构建期常量 `kWallpaperEdition`）。
///
/// [ThemeViewModel] 每次切换外观时同步它。只给拿不到 `ref` / `context` 的代码读：
/// 路由工厂（`appPageRoute`）、`ThemeData` 构造、`CyberColors` 的字色 getter、`AppleColors.radiusInput`。
/// 组件里一律读 `themeProvider`（`themeMode` / `isWallpaper`），这样才会随切换重建。
/// 除 [ThemeViewModel] 和启动流程外，不要写它。
final ValueNotifier<int> appearanceMode = ValueNotifier<int>(modeLight);

/// 当前是否壁纸模式（读 [appearanceMode]）。组件里用 `ref.watch(themeProvider).isWallpaper`。
bool get wallpaperMode => appearanceMode.value == modeWallpaper;

/// 启动时的一次性外观迁移（ADR-0004 / 0007）：在存储就绪后、主题层建立前调用一次。
///
/// 返回迁移后的外观值。只有「这台设备装过壁纸版（壁纸配置键存在）且外观值还是赛博值」时，
/// 把外观值改写成壁纸模式并写回存储；其余情况原样返回、不写存储。
int migrateAppearanceOnLaunch() {
  final int stored = SpUtil.getInt(spThemeStyle, defValue: modeCyber);
  final int? migrated = resolveAppearanceOnLaunch(
    storedMode: stored,
    fromWallpaperEdition:
        SpUtil.getString(AppConfigBackup.wallpaperPrefKey).isNotEmpty,
  );
  if (migrated != null && migrated != stored) {
    SpUtil.putInt(spThemeStyle, migrated);
  }
  return migrated ?? stored;
}
