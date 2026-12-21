# qinglong_app_glass

基于 Flutter 的青龙面板第三方客户端，二改自 [ayoulx/qinglong-app](https://github.com/ayoulx/qinglong-app)。

## 相关项目

- [qinglong_app_glass_Wallpaper](https://github.com/zhengsh2822/qinglong_app_glass_Wallpaper) — 支持更换壁纸的版本

## 功能

- 仪表盘对齐 Web 端：任务概览、7 日趋势、耗时/次数 Top5、实时运行态、系统资源
- 任务、环境变量、配置、脚本、订阅、依赖、日志、通知完整管理
- AI 助手：内置服务 / 远程服务双接入，支持 MCP Server；会话按账号 + 面板隔离
- 脚本历史版本（青龙 2.23+）、一任务多定时规则（青龙 2.24+）
- 备份：本地三件套、面板 .tgz、WebDAV 加密备份、iCloud（iOS）
- 指纹 / 面容解锁；京东助手独立模块
- 赛博 / Apple / 白色三主题，液态玻璃导航栏、胶囊 Tab、G2 连续曲率卡片
- 安卓小白条 / 状态栏沉浸适配，金标联盟公平运行内存机制
- 代码视图惰性分块，超长脚本 / 大配置文件流畅打开与滚动

## 技术栈

- Flutter 3.50.3 / Dart 3.14.3（material_ui / cupertino_ui）
- Gradle 9.9.1 / AGP 9.5.1 / Kotlin 2.4.21 / compileSdk 37（JDK 17）
- 液态玻璃组件 liquid_glass_easy 5.2.0（vendored 于 packages/liquid_glass_easy）
- iOS 15+

## 构建

需要 Flutter 3.50.3（Dart 3.14.3）与 Android SDK 37，Gradle Wrapper 会自动下载 Gradle 9.9.1。

```powershell
# Release 打包（arm64-v8a）
.\build_apk.ps1

# Debug 打包
.\build_apk.ps1 -DebugMode
```

## 致谢

- [whyour/qinglong](https://github.com/whyour/qinglong) — 青龙面板服务端
- [ayoulx/qinglong-app](https://github.com/ayoulx/qinglong-app) — 原客户端项目
- [yclown/ql_jd_cookie](https://github.com/yclown/ql_jd_cookie)@XanderYe — 原版京东助手作者
- [yclown/jdck-android](https://github.com/yclown/jdck-android)@yclown — 原版修改者

## License

AGPL-3.0
