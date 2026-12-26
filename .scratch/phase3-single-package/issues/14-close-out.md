# 14 收口（检查点 2）

Status: open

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
