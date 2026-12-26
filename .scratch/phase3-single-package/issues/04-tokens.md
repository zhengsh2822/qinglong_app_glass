# 04 令牌补全

Status: open

依据：`../spec.md`。

## Goal

令牌补全。

## Files

- lib/base/theme.dart
- lib/base/app_colors.dart

## Steps

1. 统计页面里全部「赛博 : 非赛博」取色对，逐对定令牌；每个令牌在各外观下的取值与原分支逐一相同（外观不变）。
2. 提供脚本把能精确匹配的取色三目替换成 `themeColor.xxx()`。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
