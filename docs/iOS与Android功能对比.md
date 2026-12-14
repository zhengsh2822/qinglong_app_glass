# iOS 版与 Android 版功能对比

> 生成日期：2026-08-15
> 依据：通读 Android 原生层（MainActivity.kt / NativeWebViewActivity.kt / WebViewActivity.kt）、全部 `Platform.isAndroid/isIOS` 分支、各 MethodChannel 调用点后整理的对比。
> iOS 端基础版：GitHub Actions 云构建未签名 IPA（Flutter 3.29.3），AppDelegate.swift 为默认实现。

## 结论速览

- **核心业务功能 100% 一致**（登录、任务、环境变量、脚本、依赖、订阅、日志、仪表盘、扫描、主题/字体设置等）。
- **完全缺失 2 项**：悬浮时钟、京东助手短信验证码填充（均为 iOS 系统级限制，不可实现）。
- **降级/差异 4 项**：前后台轮询暂停、内存预警清理、删除备份方式、备份存储位置。
- **代码层 Android-only 但无实际差异 2 项**：高刷新率、系统栏样式控制。
- 多数缺失源于 **iOS 系统级安全限制**（悬浮窗、读短信、系统悬浮层为 iOS 根本不允许），不属于可修复的缺陷。
- **2026-12-14 更新**：京东助手 Cookie 自动获取、文件选择器已在 iOS 补齐（详见文末「修复记录」）。

---

## 一、核心业务功能（两平台完全一致）✅

| 功能 | 说明 |
|---|---|
| 青龙全部业务 | 登录 / 多账号 / HTTP 缓存隔离 / 任务 / 环境变量 / 脚本 / 依赖 / 订阅 / 日志 / 仪表盘 / 扫描依赖 / 账号排序 |
| 代码编辑器 | CodeMirror + webview_flutter，iOS 用 WKWebView，功能一致 |
| 主题切换 / 字体大小 / 字体颜色 | 纯 Dart，三主题一致 |
| Face ID / 指纹解锁 | local_auth 跨平台，iOS 走 Face ID（已加 NSFaceIDUsageDescription） |
| 分享 | share_plus 跨平台 |
| 推送 / 通知设置 | 配置服务端 webhook（企业微信 / PushPlus 等），App 不直接收推送 |
| 文本选择放大镜 / 代码高亮 / 剪贴板识别 | 纯 Dart，一致 |
| 备份（经 iCloud / 文档目录） | iOS 保存后额外自动同步 iCloud |

## 二、完全缺失（Android 有，iOS 无）❌

| # | 功能 | 受影响入口 | iOS 原因 |
|---|---|---|---|
| 1 | **悬浮时钟**（系统级悬浮窗） | "我的 → 悬浮时间" | iOS 禁止第三方 App 创建系统悬浮窗（**系统级限制，无法实现**）；iOS 侧已隐藏该入口（`other_page.dart` 用 `if (!Platform.isIOS)` 包住） |
| 2 | **京东助手-短信验证码自动填充** | 京东助手短信登录 | iOS 禁止第三方 App 读短信（**系统级限制，无法实现**），只能手动输入 |

> 代码位置：
> - 悬浮时钟：`lib/utils/floating_clock_service.dart` + `MainActivity.kt` `floating_clock` 通道
> - 短信：`lib/module/others/jdck/jdck_page.dart:36` `_smsChannel`
>
> 已补齐（原属本节）：
> - 京东 Cookie 提取：`lib/module/others/jdck/jdck_page.dart` `_getCookies`，改用 `WebViewCookieManager.getCookies`，双端通用
> - 文件选择：`lib/utils/file_picker_utils.dart`（被 `upload_script_widget.dart:256`、`backup_page.dart:333` 调用），iOS 侧由 `ios/Runner/AppDelegate.swift` 的 `UIDocumentPickerViewController` 实现

## 三、降级/差异（有替代或行为不同）⚠️

| # | 功能 | Android | iOS |
|---|---|---|---|
| 5 | 前后台轮询暂停（金标联盟公平调度） | ProcessLifecycleOwner 主动暂停 Timer | 无此机制（`AppLifecycleProvider` 仅 Android 订阅）；但 iOS 系统会直接挂起后台应用，实际影响很小 |
| 6 | 内存预警/查杀自动清缓存（金标联盟内存机制） | 监听系统内存广播（TRIM/KILL） | 无对应机制；iOS 内存由系统管理，影响小 |
| 7 | 删除备份 | 应用内"删除备份"按钮 | 只能去"文件"App 手动删 |
| 8 | 备份存储位置 | 应用私有目录（`/data/user/0/...`，非 root 看不到） | 应用文档目录 + iCloud 同步（反而多 iCloud 能力） |

## 四、仅代码层面 Android-only（无实际功能差异）⚪

| 功能 | 说明 |
|---|---|
| 高刷新率显示（FlutterDisplayMode） | Android 手动开高刷；iOS 系统自动（ProMotion），无需操作 |
| 状态栏 / 导航栏颜色控制（SystemUiOverlayStyle） | Android 专属 API；iOS 系统自动适配小白条 / 状态栏沉浸 |

## 五、无差异的特殊项

- **VIP / 内购**：当前"APP功能介绍"页只是功能说明，无实际支付 SDK（无微信 / 支付宝 / Google Play 内购代码）；"支持我"页是微信 / 支付宝打赏二维码（静态图）→ 两平台一致。
- **App 内消息推送**：两平台均已移除。
- **原生 WebView 编辑器**：`NativeEditorUtils`（`com.qlapp.qinglong_app/webview`）已是死代码，无调用点；编辑器本体跨平台可用 → 无影响。

---

## 附：iOS 端可补齐方向（如需）

1. 短信验证码、系统悬浮窗受 iOS 系统限制，**无法实现**。

## 六、修复记录

### 2026-12-14 京东助手 Cookie 自动获取（iOS 已补齐）

- 原实现：`jdck_page.dart` 调 MethodChannel `com.qlapp.qinglong_app/cookies` → 仅 `MainActivity.kt` 用 `android.webkit.CookieManager` 实现；iOS 无该通道，`invokeMethod` 抛 `MissingPluginException` 被 catch 吞掉，表现为「能正常登录京东，但点获取提示未获取到 Cookie」。
- 现实现：改用 `WebViewCookieManager().getCookies(domain:)`（webview_flutter 4.14.1）——Android 落到 `CookieManager.getCookie(url)`，iOS 落到 `WKHTTPCookieStore.getAllCookies`，能读到 HttpOnly 的 `pt_key` / `pt_pin`（`document.cookie` 读不到），无需任何原生 Swift 代码。
- 影响：双端同一份逻辑，Android 行为不变（返回的 `name=value` 拼接串仍是 `_formatCookies` 能解析的格式）。
- iOS 仍受系统限制的两项：短信验证码自动填充、悬浮时钟。

### 2026-12-14 iOS 隐藏「悬浮时间」入口

- 现象：`lib/module/others/other_page.dart` 的「悬浮时间」按钮在 iOS 上照常显示，但 `FloatingClockService.toggleFloating()` 只捕获 `PlatformException`，iOS 抛的是 `MissingPluginException`，导致点击后无任何反应也无提示。
- 处理：该按钮改为 `if (!Platform.isIOS)` 条件渲染，iOS 不再出现（Android 不变）。悬浮窗为 iOS 系统级禁止能力，不做 iOS 实现。
- 说明：京东助手的短信识别按钮（AppBar 的 sms 图标）在 iOS 上同样无效，属同类系统限制，暂未隐藏（如需可一并处理）。
