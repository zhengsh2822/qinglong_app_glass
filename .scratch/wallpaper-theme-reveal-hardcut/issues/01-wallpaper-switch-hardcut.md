# 壁纸模式切换到其他主题先硬切再播动画（圆形扩散方案定型移植）

Status: done（已修复并真机验证通过）
Priority: 高（壁纸外观切换核心过渡体验破损，且原打断状态机存在多项分支缺陷）
Reported: 2026-12-28

## 问题类型

- **主题切换视觉过渡缺陷 / 快照边界与打断状态机设计缺陷**。
- 壁纸模式切到其他主题时，快照边界不含根部壁纸层，导致新主题先瞬间露出（硬切）再播放圆扩动画。

## 复现条件

1. 在系统设置开启「壁纸模式」（`modeWallpaper = 4`）。
2. 点击「深色模式」（切浅色）或其他非壁纸主题开关。
3. 观察动画起始阶段。

## 实际表现（修复前）

- 切出壁纸时先全屏硬切成新主题底色，再在硬切后的画面上播圆形扩散，壁纸像被瞬间抽掉。
- 原状态机只按 `_revealSegmentTarget` 翻转，异目标 `target` 被静默丢弃；`_displayThemeMode` 反推在异目标连点下出错；捕获阶段快速连点直接取消/硬切；`dispose()` 的 `Future.microtask` 无 owner 校验会误清新实例的全局 `themeRevealActiveProvider`。

## 期望行为

- 壁纸模式切到浅色/白色/赛博深色与任意主题互切一样，直接播放羽化圆形扩散动画，动画开始前与圆外区域完整保留原壁纸视觉，无预硬切。
- 正向途中点源/点目标端点立即实时掉头；点第三主题按 S1 先快速回源再无缝复用快照接力；反向落定恢复源主题确认上屏后再撤快照，零跳变、无残留遮罩。

## 根因摘要

1. **快照边界只包 SettingPage 的 `AppPage`**：壁纸模式下 `Scaffold` 与 `AppPage` 底色透明，根部 `WallpaperBackground` 在 `main.dart` 根 `Stack` 里、不在 `_captureKey` 边界内 → 截出的快照壁纸区域是透明的，挂载遮罩后下层已立即 `changeThemeInstant` 成新主题不透明底色，于是圆外壁纸直接消失（先硬切）。
2. **`MaterialApp` 内部还有一层默认 `themeAnimationDuration`（200ms）的 `AnimatedTheme`**：仅外层手写 `AnimatedTheme(duration: 0)` 不足以保证整棵树零插值。
3. **旧打断逻辑按段翻转而非按目标端点判断**：连点同一开关在非 A/B 两值间反推目标，`dispose` 无 owner 保护。

## 修复方案（经独立包名 demo `com.qlapp.theme_reveal_lab` 真机验证定型）

- 策略：用户选定的 **S1**（同目标圆扩实时正反向掉头；异目标快速回源 ≤200ms 后在 `controller=0` 处复用同一张快照无缝接力，不重截图、不拆遮罩）。
- 截图：**根边界快照**（`main.dart` 根部 `Stack` 外包 `RepaintBoundary(key: rootThemeCaptureKey)`，包含 `WallpaperBackground` 与导航器，卡片 `BackdropFilter` 在边界内正常采到壁纸）+ **优先 `toImageSync`**（`debugNeedsPaint` 时才等一帧；异常回退异步 `toImage` 3 次，再失败回退原 `changeTheme` 600ms 平滑过渡而非硬切）。
- 遮罩对位：快照按根边界逻辑尺寸与全局原点差动态摆放在 `SettingPage` 外层 `Stack`（`clipBehavior: Clip.none`），`RawImage` 与 `ShaderMask` 圆心严格 1:1。
- 主题三态分离：逻辑意图 `_intentThemeMode`（开关显示立即响应）/ 实时下层 `themeProvider`（反向途中保持目标 B 不变，圆孔闭合到 0 才恢复源 A）/ 持久化 `spThemeStyle` 随 `changeThemeInstant` 同步。
- 反向到 0：先 `changeThemeInstant(_revealFromMode)` 在 100% 快照覆盖下恢复实时源主题，再等两次 `endOfFrame` 确认上屏后撤快照并释放 `themeRevealActiveProvider`；用 `_teardownToken` 作废过期收尾。收尾窗口再点其它目标可直接复用仍全屏盖满的快照续切。
- 扩散期间 `MaterialApp.themeAnimationDuration = Duration.zero`（平时恢复 200ms），外层 `AnimatedTheme` 同步 `Duration.zero`；状态栏图标不做延迟切（HyperOS 实测系统自身有过渡、差别小）。
- 退出归账与防误清：`theme.dart` 新增 `themeRevealOwners`（`ThemeRevealOwnerRegistry` 单调递增 owner 编号），仅当前持有者可释放 flag；`SettingPage.dispose` 在微任务里按最终意图（排队目标 / 正向目标 / 反向源 / 捕获期源）归账主题与跟随系统设置，若 owner 已被新会话接管则完全不动。

## 影响范围与同类排查（规则 #3 全局索引）

- 全局索引 `themeProvider.notifier` / `spThemeStyle` / `changeTheme`：用户主动切主题只有 `SettingPage` 一个入口（另一处为系统亮度跟随 `changeThemeWithSystemStatus`），无第二份主题扩散实现需要重复改。
- 纯决策与所有权抽取到可复用组件 `lib/utils/theme_reveal_policy.dart`（`resolveThemeSwitchToggleTarget` / `classifyRevealActiveTap` / `ThemeRevealOwnerRegistry`），单测覆盖。

## 验证与门禁

- `flutter analyze`：No issues found!（0 问题）。
- `flutter test`：347 全过（第一批 334 + 新增 `test/theme_reveal_policy_test.dart` 13 项）。
- 配色终检：改动文件与全库代码无旧紫 `#0A0A0F`/`#12121A`/`#E0E0FF` 等字面量残留（`#E0E0FF` 仅出现在 `app_colors.dart` 历史说明注释里）。
- 正式包 `release_23`（版本 `3.0.0+300`，`--flavor prod` release arm64 no-shrink no-tree-shake-icons，`LOCAL_BUILD_NO=23`），SHA-256 `1d2b49fe8f31ee9d0429ea5d47bf382df3169381249e33758dfc1c1843193034`，`adb install -r -d` 安装到 `ee054345`（红米 Note12 Turbo）Success（未卸载旧包），已复制到桌面 `qinglong_app_glass_v3.0.0_release_23.apk` 与 `apk_output/`。

## Comments

- 2026-12-29 23:20 完成主工程移植与 `release_23` 构建装机，并由助手在用户授权的只读核对范围内操作 `ee054345` 实测（手机已亮屏且约 3 分钟无用户触摸；只切外观开关，未触碰保存/删除/运行/退出登录，测完恢复原深色模式）：
  1. 深色→壁纸开启正常，壁纸与玻璃模糊透底正常；
  2. **壁纸→浅色**：抽帧确认圆孔外完整保留蜡笔小新壁纸与玻璃卡片、圆孔内才是浅色页，无先硬切，扩散落定干净；
  3. **浅色→壁纸正向途中 0.35s 连点同一壁纸开关**：圆孔立即原地掉头缩回闭合，落定纯浅色，无跳变、无残留遮罩；
  4. **S1 异目标（壁纸→浅色途中再点深色去赛博）**：先快速缩回源壁纸（≤200ms），在 `controller=0` 处复用同一张快照无缝接力扩散到赛博，最终落赛博深色（`壁纸 OFF / 深色 ON / 跟随系统 OFF`，与测试前用户原外观一致）。
