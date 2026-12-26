# 01 地基：运行时外观

Status: done（检查点 1 已装机核对）

依据：`../spec.md`。

## Goal

地基：运行时外观。

## Files

- lib/base/appearance.dart（新，取代 edition.dart 里的构建期常量）
- lib/base/appearance_migration.dart
- lib/base/theme.dart
- lib/base/app_colors.dart
- lib/main.dart
- lib/base/ui/app_page_route.dart
- lib/base/ui/cyber/cyber_background.dart
- lib/base/ql_app_bar.dart
- lib/base/ui/card_transition_source.dart
- lib/base/ui/account_page_transition.dart
- lib/base/ui/container_reveal.dart
- lib/base/services/wallpaper_service.dart
- lib/base/sp_const.dart
- test/appearance_migration_test.dart
- test/theme_view_model_test.dart（新）

## Steps

1. 新增全局外观镜像 `appearanceMode` 和顶层 getter `wallpaperMode`；`ThemeViewModel` 每次切换外观时同步。
2. `ThemeViewModel`：支持 `modeWallpaper`；新增 `isWallpaper`；`WallpaperThemeColors` 与 `getWallpaperTheme()`；`CyberThemeColors` / `getCyberTheme()` 恢复主题版取值；字色键按外观选；跟随系统不覆盖壁纸模式。
3. `migrateAppearanceOnLaunch()`：`main()` 里存储就绪后调用一次；`initialThemeMode()` 同步。
4. `WallpaperService.ensureInitialized()`（幂等）；`main()` 按启动外观决定等待还是异步；根部壁纸层按运行时外观显示，导航器带 key。
5. 路由工厂、`CyberBackground`、`QlAppBar`、卡片转场、容器转场、`CyberColors` 字色 getter 改为运行时判断。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
