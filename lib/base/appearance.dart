import 'package:flutter/foundation.dart';
import 'package:qinglong_app/base/appearance_migration.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/utils/app_config_backup.dart' show AppConfigBackup;
import 'package:qinglong_app/utils/sp_utils.dart';

export 'package:qinglong_app/base/appearance_migration.dart'
    show modeWallpaper, resolveAppearanceOnLaunch;

/// 当前外观值的全局只读镜像（阶段 3：取代阶段 2 的构建期版本常量，一份源码只出一个包）。
///
/// [ThemeViewModel] 每次切换外观时同步它。只给拿不到 `ref` / `context` 的代码读：
/// 路由工厂（`appPageRoute`）、`ThemeData` 构造、`CyberColors` 的字色 getter、`AppleColors.radiusInput`。
/// 组件里一律读 `themeProvider`（`themeMode` / `isWallpaper`），这样才会随切换重建。
/// 除 [ThemeViewModel] 和启动流程外，不要写它。
final ValueNotifier<int> appearanceMode = ValueNotifier<int>(modeLight);

/// 当前是否壁纸模式（读 [appearanceMode]）。组件里用 `ref.watch(themeProvider).isWallpaper`。
bool get wallpaperMode => appearanceMode.value == modeWallpaper;

/// 启动时的一次性外观迁移（ADR-0004 / 0007）：在存储就绪后、主题层建立前调用。
///
/// 返回迁移后的外观值。只有「这台设备装过壁纸版（壁纸配置键存在）且外观值还是赛博值」时，
/// 把外观值改写成壁纸模式并写回存储；其余情况原样返回、不改写外观存储。
///
/// 一次性保护（修复深色模式重启回壁纸）：迁移标记一旦为 true，后续启动直接返回存储里的
/// 外观值。原因：wallpaper_config_v1 是壁纸模式自己的配置键（合并版设置过壁纸就会留下且
/// 切走不删），而深色模式与旧壁纸模式共用历史值 3（modeCyber）；若没有一次性标记，每次
/// 冷启动都会把用户手选的深色模式误判成旧壁纸版未迁移的 3 并改写回壁纸模式。
int migrateAppearanceOnLaunch() {
  final int stored = SpUtil.getInt(spThemeStyle, defValue: modeCyber);
  if (SpUtil.getBool(spAppearanceLaunchMigrated, defValue: false)) {
    return stored;
  }
  final int? migrated = resolveAppearanceOnLaunch(
    storedMode: stored,
    fromWallpaperEdition: SpUtil.getString(AppConfigBackup.wallpaperPrefKey)
        .isNotEmpty,
  );
  SpUtil.putBool(spAppearanceLaunchMigrated, true);
  if (migrated != null && migrated != stored) {
    SpUtil.putInt(spThemeStyle, migrated);
  }
  return migrated ?? stored;
}
