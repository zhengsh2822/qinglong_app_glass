# 05 页面收敛（子代理分批）

Status: open

依据：`../spec.md`。

## Goal

页面收敛（子代理分批）。

## Files

- 103 个含 isCyber 或 kWallpaperEdition 的文件，按批分给子代理

## Steps

1. 每批不超过 5 个文件；去掉页面里的 `isCyber` 与外壳三目，改走统一入口与令牌；每批跑 analyze 并抽页装机核对。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
