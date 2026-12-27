# 13 私有包装函数并入公共组件

Status: done（2026-12-27）

各页私有外壳包装函数并进的公共组件：`AppPage`、`AppCard`（含 `AppCard.listItem`）、`AppSettingsCard`、
`AppPageBackground`、`SwipeGlassCard`、`OtherPageCard.continuous`、`AppTextField`；
`GlassListItemCard` 作为 `GlassCard` 的子类去重。

没并的两类（有意保留）：
- 其它外观用普通圆角 `OtherPageCard`、壁纸模式用连续曲率 `GlassCard` 的两处
  （`SelectorFieldCard`、上传脚本的脚本目录卡）——圆角曲线按外观不同，AppCard 表达不了。
- 两个页面路由类（`WallpaperPageRoute` / `ContainerPageRoute`）是两种转场设计，不是重复实现；
  页面一律经 `appPageRoute` 拿路由（ADR-0010）。

依据：`../spec.md`。

## Goal

私有包装函数并入公共组件。

## Files

- 各页的 _shellCard / _editionCard / _pageBackground / _selectorShell 等

## Steps

1. 统一入口定稿后，把各页私有的外壳包装函数换成公共组件（规则 11：两处及以上的同功能实现要做成可复用）。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
