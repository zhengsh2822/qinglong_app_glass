# qinglong_app_glass

基于 Flutter 的青龙面板第三方客户端，二改自 [ayoulx/qinglong-app](https://github.com/ayoulx/qinglong-app)。

本仓库为**合并版**：原主题版与壁纸版合并为单一安装包，外观（浅色 / 白色 / 深色 / 壁纸）在 App 内一键切换，无需分别安装。

## 界面预览

### 各外观模式

| 浅色模式 | 白色主题 |
| :---: | :---: |
| ![浅色模式](screenshots/mode_light.jpg) | ![白色主题](screenshots/mode_white.jpg) |

| 深色模式 | 壁纸模式 |
| :---: | :---: |
| ![深色模式](screenshots/mode_dark.jpg) | ![壁纸模式](screenshots/mode_wallpaper.jpg) |

### 底部导航四个页面（壁纸模式）

| 定时任务 | 环境变量 |
| :---: | :---: |
| ![定时任务](screenshots/tab_tasks.jpg) | ![环境变量](screenshots/tab_env.jpg) |

| 配置文件 | 我的 |
| :---: | :---: |
| ![配置文件](screenshots/tab_config.jpg) | ![我的](screenshots/tab_profile.jpg) |

> 注：环境变量预览图中的变量值已做打码脱敏处理。

## 功能

- 仪表盘对齐 Web 端：任务概览、7 日趋势、耗时/次数 Top5、实时运行态、系统资源
- 任务、环境变量、配置、脚本、订阅、依赖、日志、通知完整管理
- 四种外观模式：浅色、白色、深色、壁纸模式；液态玻璃卡片与底部导航、分段 Tab
- 多账号管理：多账号免重登切换、排序保存即生效，单实例模式可选
- 备份与恢复：本地三件套、面板 .tgz、WebDAV 加密备份、iCloud（iOS）；配置导入后外观与账号立即生效
- AI 助手：内置服务 / 远程服务双接入，支持 MCP Server；会话按账号 + 面板隔离
- 脚本历史版本（青龙 2.23+）、一任务多定时规则（青龙 2.24+）
- 指纹 / 面容解锁；京东助手独立模块
- 安卓状态栏与小白条沉浸适配，滑动流畅省电
- 代码视图惰性分块，超长脚本 / 大配置文件流畅打开与滚动

## 技术栈

- Flutter 3.50.3 / Dart 3.14.3（material_ui / cupertino_ui）
- 液态玻璃渲染：内置 `prism_ui`（vendored 于 `packages/prism_ui`）
- Gradle / AGP / Kotlin，Android arm64-v8a
- iOS 15+

## 构建

需要 Flutter 3.50.3（Dart 3.14.3）。项目路径无关，`build_apk.ps1` 按脚本所在目录自动定位工程。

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
- `prism_ui` 液态玻璃组件作者（见 `packages/prism_ui/NOTICE` 与 `LICENSE`）

## License

AGPL-3.0
