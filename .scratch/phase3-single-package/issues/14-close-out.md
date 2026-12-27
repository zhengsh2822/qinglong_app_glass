# 14 收口（检查点 2）

Status: done（2026-12-28）

依据：`../spec.md`。

## Goal

收口（检查点 2）。

## Files

- lib/base/edition.dart
- android/app/build.gradle.kts
- build_apk.ps1
- .github/workflows/build_ios_ipa.yml
- docs/adr/
- GLOSSARY.md

## Steps

1. 删除构建期常量和 --dart-define；安卓、脚本、iOS 云构建单包化；全项目搜不到 kWallpaperEdition / WALLPAPER_EDITION。
2. 全量测试；release 包装机；四种外观逐页核对；文档与会话记忆。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
- 没做的一步：票面「文档与会话记忆」里的 `docs/合并清单.md` 在仓库里不存在，没更新。

## 结果

1. 构建期开关删除。`build_apk.ps1` 没有 `-Edition` 参数、不传 `--dart-define=WALLPAPER_EDITION`，产物名 `qinglong_app_glass_v<版本>_release_N.apk`；`android/app/build.gradle.kts` 不再从 dart-defines 解析版本，包名回到 `com.qlapp.qinglong_app`（demo 渠道 `.demo`），实验期仍带 `.exp` 后缀；`.github/workflows/build_ios_ipa.yml` 没有版本输入，应用名「青龙客户端」，产物名不带 `_Wallpaper`。lib、构建脚本、云构建里搜不到 `kWallpaperEdition` / `WALLPAPER_EDITION`（`.scratch/` 里是历史记录）。
2. `lib/base/edition.dart` 只剩按外观取仓库地址（ADR-0008），两个页面路由类保留（ADR-0010）。
3. 文档：新增 ADR-0010；`GLOSSARY.md` 按做完后的状态改（单包 / 双包形态、外观模式、壁纸模式、统一入口、令牌、实验包、装机核对，新增 外观值、深色配色 / 浅色配色、主题包 / 壁纸包）；`lib/base/appearance.dart` 的注释改口。
4. 脚本进仓库：令牌流水线和装机核对脚本从实验区 `tools/merge` 移到仓库 `tools/merge`，路径按脚本自己的位置推。

顺手修的三处（不是阶段 3 引入的）：iOS 云构建 workflow 里 sed 的反向引用原来是坏字节 0x01，版本号取不出来；`add_config_page.dart` 的一句提示文案是乱码；`multi_account_userinfo_viewmodel.dart` 一行注释是乱码。

验证：`flutter analyze` 0 问题；`flutter test` 312 个全过（基线 267）。release_19 四种外观逐页核对（壁纸 44 / 赛博 43 / 浅色 44 / 白色 44 张）全部看过；release_20（去掉 -Edition 后的第一次单包构建）装机成功，四种外观都核对过：壁纸、赛博各看我的 / 系统设置 / 字号 / 定时任务 / 配置 / 账号，浅色、白色各看我的 / 系统设置 / 字号 / 定时任务，无异常。

留给后续：「浅色下开壁纸再关落到赛博」（ADR-0008）维护者指示暂不改，后续完善时再考虑；`.exp` 后缀在合并收尾时去掉；覆盖安装到正式 App 的真机验证、iOS 真机验证不在本阶段范围。
