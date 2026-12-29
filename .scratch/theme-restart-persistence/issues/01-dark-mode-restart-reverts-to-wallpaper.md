# 深色模式下重启应用后自动回到壁纸模式

Status: done（已修复并真机验证通过）
Priority: 高（外观选择持久化被反复覆盖，直接影响用户核心设置）
Reported: 2026-12-29

## 问题类型

- **主题模式缺陷 / 外观持久化与启动迁移逻辑缺陷（运行时设置被启动迁移误覆盖）**。
- 属于状态持久化正确性 Bug：用户已主动选择并持久化的外观模式，在冷启动时被「一次性升级迁移逻辑」错误改写并重新写回存储。

## 复现条件

1. 设备本地已存在壁纸配置键 `wallpaper_config_v1`（`AppConfigBackup.wallpaperPrefKey`）。只要满足以下任一情况就会存在且切走壁纸模式后也不会删除：
   - 从原独立壁纸版安装/迁移到合并版；
   - 在壁纸模式下改过壁纸相关配置（如切换壁纸类型、纯色、预设渐变、背景模糊/蒙层、自动切换等，会触发 `WallpaperService._save()` 写入该键）；
   - 恢复过包含壁纸配置的 App 配置备份（备份恢复会写入 `wallpaperPrefKey`）。
2. 在系统设置中手动关闭壁纸模式、选择「深色模式」（代码对应 `modeCyber = 3`），当前界面已正常变为深色模式（赛博纯黑，非壁纸），且 `spThemeStyle` 已写入 `3`。
3. 彻底退出应用进程（杀后台/force-stop 后重新冷启动 App）。
4. **非必需要但注意**：若「跟随系统」开关打开，启动路径还有 `spThemeFollowSystem` 分支；本问题报告的核心场景为不跟随系统时手动选的深色模式重启后被改写（修复时也应一并核对跟随系统组合下不受影响）。

## 实际表现

- 每次冷启动重启后，应用**自动落回壁纸模式**（外观值 `modeWallpaper = 4`），而不是保持用户重启前选择的深色模式（`modeCyber = 3`）。
- 用户在系统设置里手动切回深色模式后，**只要本次运行不切其他外观、重启进程，下次冷启动仍然会再次变成壁纸模式**，形成「深色模式留不住、每次重启都被打回壁纸」的循环。
- 手动切换后当下界面是正常的，问题发生在重启/启动阶段，所以容易被误认为“主题设置没保存”。

## 期望行为

- 用户在系统设置中主动选择「深色模式」后，该选择被可靠持久化；重启应用后仍保持深色模式，不自动跳回壁纸模式。
- 「从原壁纸版迁移到壁纸模式」的兼容逻辑应当**只在真正属于首次升级迁移时执行一次**（执行后标记/清除迁移条件），不能每次冷启动都跑，更不能把「本地存在壁纸配置文件」当成「本机仍处于未迁移的原壁纸版」。
- 合并版用户在运行时手动切换的任何外观模式（浅色 / 白色主题 / 深色模式 / 壁纸模式）都应被原样记住并重启恢复。

## 代码线索与根因方向（只读分析，未改代码）

当前代码链路已经完全对上上述现象：

1. **每次冷启动都执行迁移，且无一次性标记**：`lib/main.dart:57` 在存储就绪后每次启动都会调用 `migrateAppearanceOnLaunch()`。
2. **用「壁纸配置文件是否存在」冒充「是否来自壁纸版」**：`lib/base/appearance.dart:26-36` 的 `migrateAppearanceOnLaunch()`：
   - 读取 `stored = SpUtil.getInt(spThemeStyle, defValue: modeCyber)`；
   - 传 `fromWallpaperEdition: SpUtil.getString(AppConfigBackup.wallpaperPrefKey).isNotEmpty`；
   - `wallpaperPrefKey` 定义在 `lib/utils/app_config_backup.dart:23`，值为 `"wallpaper_config_v1"`——**这正是合并版壁纸模式自己的配置键**（`WallpaperService._kPrefKey` 同值，见 `lib/base/services/wallpaper_service.dart:168`，`_save()` 在 `wallpaper_service.dart:448` 每次修改壁纸配置都会写入；切走壁纸模式时无任何清除逻辑）。
3. **把「深色模式值 3」误判为「壁纸版旧值 3」并改写成 4**：`lib/base/appearance_migration.dart:22-24`：
   `if (fromWallpaperEdition && storedMode == modeCyber) return modeWallpaper;`
   - ADR-0007 的背景是：原壁纸版把 `3` 表示壁纸模式，而主题版的 `3` 是赛博深色（合并版 `modeCyber = 3`、`modeWallpaper = 4`）。所以设计本意是“刚从壁纸版升级上来、存储值还是旧版 3”时迁到 `4`。
   - 但在合并版里，**用户主动切到「深色模式」写入的也是同一个值 `3`**，同时本机又有 `wallpaper_config_v1` 键 → 每次冷启动都被当成“还没迁移的旧壁纸版用户”，改写成 `modeWallpaper`。
4. **错误结果还会写回存储**：`lib/base/appearance.dart:33-35` `if (migrated != null && migrated != stored) SpUtil.putInt(spThemeStyle, migrated);` 把 `4` 持久化写回 `spThemeStyle`，随后 `ThemeViewModel` 启动读到 `4` 落在壁纸模式。下次手动改回 `3` 后，下次启动再被写回 `4`，死循环复现。
5. **文档/设计契约冲突**：`appearance_migration.dart` 注释明确写「首次启动时的外观值迁移」「主题版赛博用户升级后还是赛博；主题版用户装过壁纸版后，原来的外观选择也还在」——当前实现违反了它自己的设计契约（正是“装过/用过壁纸的用户之后选深色模式，原来的外观选择保不住”）。

## 影响范围与同类排查（规则 #3 全局索引）

- 受影响用户面很广：所有**用过壁纸功能（存有 `wallpaper_config_v1`）后又切到「深色模式」**的用户，冷启动都会被打回壁纸模式——包括合并版新用户试用过壁纸再切深色，也包含原壁纸版升级用户。
- 同类数据流需一并核对（后续实施时）：
  - **备份恢复**：`app_config_backup.dart` 备份键列表里包含 `wallpaperPrefKey`（`wallpaper_config_v1`），从包含壁纸配置的备份恢复后，若当前外观选的是深色模式，重启同样会被误改写。
  - **跟随系统分支**：核对开启 `spThemeFollowSystem` 且系统为深色时，`initialThemeMode()`（`theme.dart:120-124`）与 `ThemeViewModel` 构造/`changeThemeWithSystemStatus` 读取的是否也是 `spThemeStyle` 被改写后的值（改写发生在 `ThemeViewModel` 创建之前的 `main()` 里，需一起验证）。
  - **已有单元测试覆盖盲区**：`test/appearance_migration_test.dart` 目前只测了纯函数 `resolveAppearanceOnLaunch(storedMode, fromWallpaperEdition)` 的几个静态入参组合，没有覆盖「迁移执行一次之后用户再改选深色模式并二次启动」的时序场景，所以漏测了这个问题。后续修复需补充持久化层/二次启动回归测试，不能只测单次纯函数。

## 后续修复方向建议（仅供评审参考，本次不实施）

- 核心原则：迁移条件必须是**真正的一次性迁移标记**（例如独立的 `spAppearanceMigratedToWallpaper` 布尔键，执行一次后置位并不再执行），而不是每次看 `wallpaper_config_v1` 是否非空；
- 或者由老壁纸版独有、合并版运行时不会新增的状态来判定来源，并配合一次性标记；同时保证 `spThemeStyle` 已是用户明确写入的值时，后续启动绝不再自动改写；
- 迁移写回 `spThemeStyle` 时同步核对全局镜像 `appearanceMode` 与 `ThemeViewModel` 启动值一致，避免一次性标记加了以后镜像与存储不同步。

## Acceptance（未来实施验收建议）

- 设备已存在 `wallpaper_config_v1` 的情况下，手动切到深色模式 → 连续冷启动 3 次，每次都保持深色模式，`spThemeStyle` 始终为 `3`。
- 四种外观（浅色 / 白色主题 / 深色模式 / 壁纸模式）分别选择后重启，均保持所选外观。
- 模拟「真正首次从原壁纸版升级」场景（首次带迁移前状态启动）：能正确迁移到壁纸模式一次；之后用户再手动改深色模式，后续重启保持深色模式不被二次改写。
- App 配置备份恢复（含壁纸配置）后重启，外观与备份恢复结果一致、不被二次迁移覆盖。
- `flutter analyze` 0 问题，补充的回归单测通过。

## Comments

- 2026-12-29：用户报告新增问题记录，明确要求**暂不修改任何代码**。以上根因链路为只读代码核对结果，未修改任何源码、未构建安装。已同步记录到实验区根目录 `SESSION_MEMORY.md`（纯追加）及本仓库 issue tracker。
- 2026-12-29（实施记录）：已新增一次性迁移键 `spAppearanceLaunchMigrated`（`sp_const.dart`），`migrateAppearanceOnLaunch` 首次执行后置 true，之后一律按存储外观值返回、绝不改写；`app_config_backup.dart` `_globalKeys` 纳入该标记且 `restoreFromFile` 结束后强制置 true（兼容不含该键的旧备份）。已补多次二次启动保持深色的回归测试（`test/appearance_test.dart`），`flutter analyze` 0 问题、`flutter test` 334 全过。已打入 `release_22` 覆盖安装到 `ee054345`、复制桌面。注意：从旧版升级到新包的**第一次**冷启动若本地当前值恰为 3 且壁纸键存在会做最后一次迁移并落标记，之后手动切到深色模式重启即永久保持。手机休眠暂停自动核对，待用户真机确认。代码未 commit。
- 2026-12-29 22:25（验收通过）：用户真机测试反馈「四项测试全部通过」，深色模式重启保持深色已验收。Status 更新为 `done`；代码按约定未主动 commit。
