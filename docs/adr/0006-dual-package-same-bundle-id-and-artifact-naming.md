# 双包形态下两个包用同一个 Bundle ID，靠桌面名称、图标和产物文件名区分

主题版和壁纸版现在在 iOS 上是同一个身份：Bundle ID 都是 `com.qlapp.qinglongApp`，桌面名称都是「青龙客户端」，图标相同，CI 产物都叫 `qinglong_app_ios_unsigned.ipa`。**双包形态**保留同一个 Bundle ID，只在桌面名称、图标和产物文件名上区分。用户没有 Mac，iOS 全靠云构建，所以产物文件名必须在构建流程里就区分开。

产物命名（版本号照 pubspec，不改；构建序号各包自己计数；安卓正式包的名字和现在完全一样）：

| | 正式（prod） | demo 渠道 |
|---|---|---|
| 安卓·主题包 | `qinglong_app_glass_v3.0.0_release_N.apk` | `qinglong_app_glass_v3.0.0_demo_N.apk` |
| 安卓·壁纸包 | `qinglong_app_glass_Wallpaper_v3.0.0_release_N.apk` | `qinglong_app_glass_Wallpaper_v3.0.0_demo_N.apk` |
| iOS·主题包 | `qinglong_app_glass_v3.0.0_ios_unsigned.ipa` | `qinglong_app_glass_v3.0.0_demo_ios_unsigned.ipa` |
| iOS·壁纸包 | `qinglong_app_glass_Wallpaper_v3.0.0_ios_unsigned.ipa` | `qinglong_app_glass_Wallpaper_v3.0.0_demo_ios_unsigned.ipa` |

## Considered Options

- **壁纸包用独立的 Bundle ID**：两个包能在设备上并存。但 iOS 上不同 Bundle ID 的数据完全隔离，现网壁纸版用户升级后旧数据读不到，违反 ADR-0004；而且 IPA 是未签名的，用户自己签名时 Bundle ID 还可能被签名工具改写，这个区分并不可靠。
- **产物名保持现状**：两版的 CI 产物同名，靠「在哪个仓库」区分。合并成一个工程后一个仓库会同时出两个包，同名产物在 Actions 里会冲突，下载后也分不清。

## Consequences

- 设备上只能装其中一个包，装另一个就是覆盖，数据互通。想同时装两个版本来对比，用 demo 渠道（demo 包带后缀、不承接旧数据）。
- 应用内更新检测是在 Release 的附件里找 `.apk`，两个包的附件不要放进同一个 Release，以免拿错安装包。双包形态下两个包各发各的仓库，关于页和分享链接里的地址按 `kWallpaperEdition` 分开，和现在一样。
- iOS 的桌面名称和图标用 flavor（scheme 加 xcconfig）区分；安卓用 productFlavors，已经有了。

## 2026-12-27 备注

单包形态下仓库地址改为按外观取（壁纸模式用壁纸版仓库，其余用主题版仓库），见 ADR-0008；不再有构建期常量。
