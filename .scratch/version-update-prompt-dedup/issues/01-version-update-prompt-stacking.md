# 软件页面版本号刷新触发新版本提示弹窗卡片重复叠加

Status: fixed（已修复，门禁与新增自动化测试通过，已出 release_25 装机待用户真机验收）
Priority: 中（交互叠层缺陷：双击/连点叠加多个弹窗卡片，关闭一个底下还压一个）
Reported: 2026-12-30

## 问题类型

- **异步触发重入与弹窗路由生命周期无保护导致的重复叠层缺陷**。

## 复现条件

1. 进入「关于软件」页面（`AboutPage`）。
2. 快速双击或连续点击第一行「版本」（显示版本号与刷新小图标）入口；或在冷启动 5 秒自动检查与手动点击并发、或多个账号槽位自动提醒并发时触发。

## 实际表现（修复前）

- 每次点击各自并发发起一次 GitHub `releases/latest` 网络请求，请求返回后各自调用 `showConfirmDialog(title: "发现新版安装包", ...)`（内部 `showGeneralDialog`，默认 `useRootNavigator: true`）。
- 弹窗 Future 未被用于占用状态管理（`.then` 后直接返回），也无任何单例守卫 → 同一时间在根导航器叠上多张「发现新版安装包」卡片（点关闭/遮罩后底下还压着相同卡片）。

## 期望行为

- 同一时间最多只显示一个新版提示弹窗卡片；连续点击、双击、重复刷新均不得创建多个弹窗。
- 保留版本号刷新和新版本提示的原有正常行为（手动刷新有新版本时每次提醒；冷启动自动提醒按 `spGithubLastRemindTime`/`spGithubLastRemindNo` 同版本只提醒一次）。
- 不影响关闭后按既有规则再次提示（手动关闭弹窗、完全退场后再次手动点击「版本」行可正常再次弹窗；弹窗退场动画未播完期间不得叠新卡片）。

## 根因与关键 SDK 细节

1. 入口无重入保护：`checkGithubUpdate` 与 `_checkUpdate`（同页「青龙服务端」行的同类新版本卡片弹窗，规则 #3 一并修复）都在 async 网络完成后直接 `showConfirmDialog`。
2. `showGeneralDialog` 默认 `useRootNavigator: true`：手动入口（AboutPage 上下文）与自动入口（HomePage 上下文）即便上下文不同，也都 push 到同一个根导航器上互相叠加。
3. `showGeneralDialog` 返回的 Future 在 `pop` 瞬间（`didComplete`）即完成，而卡片退场动画（400ms）仍在播放；若只靠 `await Future` 释放锁，会在退场期留下重叠窗口。
4. Flutter 3.50 中正常 `pop` 只通知 `NavigatorObserver.didPop`（pop 开始），**不回调 `didRemove`**（`didRemove` 用于 `removeRoute` 等直接移除路径）——初版仅监听 `didRemove` 会导致锁不释放，已通过 SDK 源码与测试日志实证并改为监听弹窗 `ModalRoute.animation` 的 `AnimationStatus.dismissed` 状态精确释放。

## 修复方案（改动点）

1. **新建 `lib/base/ui/version_prompt_guard.dart`（可复用守卫 `VersionPromptGuard` + 纯规则 `shouldAutoRemindForVersion`）**：
   - 进程级共享单例 `VersionPromptGuard.instance`：锁覆盖「检测请求进行中」到「弹窗完全退场消失（`ModalRoute.animation` 进入 `dismissed` 状态）」，另外兼容 `didRemove`/`didReplace`（`removeRoute` 直接移除或替换）清理并解绑监听。
   - 占用期间（`isBusy`）任何 `runExclusive` 直接忽略并返回 false（不执行回调、不发起多余网络请求）；任务抛异常时 `finally` 保证释放检测锁；关闭后锁释放，后续触发正常放行。
   - `shouldAutoRemindForVersion` 将 `checkGithubUpdate` 里原有 `autoRemind` 已提醒判断抽成等价纯函数（SP 写入时机与逻辑完全未动），供单测固化原契约。
2. **`lib/base/ui/confirm_dialog.dart`**：`showConfirmDialog` 新增可选命名参数 `String? routeTag`（默认 `null` 时 `routeSettings` 传 `null`，与原先行为 100% 一致，不影响其它任何弹窗调用点）。
3. **`lib/main.dart`**：根 `MaterialApp.navigatorObservers` 追加 `VersionPromptGuard.instance.navigatorObserver`。
4. **`lib/module/others/about_page.dart`**：
   - `checkGithubUpdate`（「版本」行手动刷新 + `home_page.dart` 冷启动 5 秒自动提醒共用入口）：整体包入 `VersionPromptGuard.instance.runExclusive`，弹窗传 `routeTag: VersionPromptGuard.githubDialogRouteName` 并用 `await` 等待结果（确认后 `openGithub()` 逻辑不变）。
   - `_checkUpdate`（「青龙服务端」行面板版本提示弹窗）：同类弹窗也纳入同一守卫（`routeTag: VersionPromptGuard.panelDialogRouteName`），避免不同版本弹窗之间或双击叠层。
5. **新增测试 `test/version_prompt_guard_test.dart`**：9 项用例（提醒规则 3 项、并发互斥/异常释放/移除释放/普通路由隔离 4 项、真实 `showConfirmDialog` 集成测试 2 项——验证并发只弹 1 张、弹窗期拒绝、退场中途拒绝、退场后释放、关闭后手动再弹、两类版本卡片互不叠层）。

## 门禁与构建装机

- `flutter analyze`：No issues found!（0 问题）。
- `flutter test`：**361 passed**（原 352 + 新增 9）。
- 配色终检：改动文件无旧紫字面量残留。
- 正式包 **`release_25`**（`flutter clean` 后按 `build_apk.ps1` 参数构建，`3.0.0+300` 不变，`LOCAL_BUILD_NO=25`），SHA-256 `286c327bc7a72b8e9ed99b3361ca5cba2d0ccd9389f34a61ad9185d99dc55b83`，已复制到 `apk_output/` 与桌面，并 `adb install -r -d` 安装到当前连接的红米 Note12 Turbo（`ee054345`）Success（未卸载）。
- 未 git commit（上次本地提交 `ab8743e` 之后的未提交改动即本次修复）。

## Comments

- 2026-12-30 00:58 完成定位、守卫实现、测试与 `release_25` 装机，未自动操作用户手机（交由用户按验证场景手动确认）。
