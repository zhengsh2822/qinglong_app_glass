# 04 令牌补全

Status: done（2026-12-27；取值类 isCyber 三目和 wallpaperMode 三目都已收敛，提交 09d3729 / 8edbb13 / d92de98）

依据：`../spec.md`、`../../docs/adr/0009-appearance-tokens.md`。

## Goal

令牌补全。

## Files

- lib/base/theme_tokens.dart（新，生成）
- lib/base/theme.dart（`resolve`、`onDarkPalette`、part 指令；删掉没人用的 `DartThemeColors`）
- lib/base/theme_scope.dart（新，`context.themeColors`）
- lib/main.dart（根部挂 `ThemeColorsScope`）
- tools/merge/token_table.py、apply_tokens.py、dart_scan.py、analyze_fix.py、fix_no_ref.py
- test/theme_tokens_test.dart（生成，240 条断言）

## Steps

1. [x] 统计页面里全部「赛博 : 非赛博」取色对，逐对定令牌；每个令牌在各外观下的取值与原分支逐一相同（外观不变）。
       288 处三目：260 处能映射（100 个令牌 + 45 处「青色就是主色」直接化简），28 处是外壳 / 整组样式（归统一入口）。
2. [x] 脚本把能精确匹配的三目替换成 `themeColor.xxx()`；没有 ref 的组件改 `context.themeColors`。
3. [x] 页面收敛时新冒出来的取值先登记进 token_table.py，不要在页面里写外观判断。
       页面收敛三步里新登记的令牌：wp() 一组（壁纸模式取甲、其它外观取乙）和页面私有令牌；
       `wallpaper_ternaries.py` 扫全项目，`apply_tokens.py --check` 列出没覆盖的三目——
       收尾时剩 9 处，都是有意的结构 / 行为分支（蒙版、下拉外壳、侧滑 key、删除中状态、账号页入口）。

## Acceptance

- analyze 0；全量测试 285 例过（新增 4 例令牌等价性测试，240 条断言）。
- 装机核对：release_19 四种外观逐页截图（壁纸 44 / 赛博 43 / 浅色 44 / 白色 44 张）全部看过。
