# 02 批量替换：构建期开关 → 运行时（检查点 1）

Status: done（检查点 1 已装机核对）

依据：`../spec.md`。

## Goal

批量替换：构建期开关 → 运行时（检查点 1）。

## Files

- 82 个含 kWallpaperEdition 的文件（清单由脚本给出）

## Steps

1. 脚本把 `kWallpaperEdition` 换成运行时判断；`themeMode == modeCyber` 换成含壁纸模式的判断。
2. 手工收尾：版本专属内容并成一份或按外观取；常量上下文、字段初始化、initState 里读开关的地方。
3. 检查点 1：analyze 0、测试全过、出一个包装机，四种外观来回切换冒烟。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
