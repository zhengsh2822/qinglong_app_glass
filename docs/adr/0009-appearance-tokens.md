# 0009 外观令牌：取值写在一处，页面不判断外观

日期：2026-12-27　状态：已采用

## 背景

阶段 3 决定「页面里不再出现 `isCyber ? 甲 : 乙`，颜色一律走 themeColor 取值」。开工前统计：
`isCyber ?` 三目 288 处、154 组不同操作数对（取色 209 处 / 114 组，另有字号、间距、透明度等数值三目约 38 组，
以及 22 处页面外壳三目）。

## 决定

1. **令牌是数据，不是散落在各个配色类里的方法。** `lib/base/theme_tokens.dart`（`theme.dart` 的 part）
   定义 `AppToken<T>`：同一个角色在浅色 / 白色 / 赛博 / 壁纸模式下的取值并排写在一处；`AppTokens` 是全部令牌，
   `extension ThemeTokenX on ThemeColors` 给页面提供 `themeColor.xxx()`。`ThemeColors` 只新增一个
   `resolve(token)`（各外观取自己那一列，过渡动画期间 `_LerpThemeColors` 对颜色按帧插值）。
2. **外观不变。** 每个令牌的赛博列 = 旧三目的赛博分支，浅色 / 白色列 = 另一分支，壁纸列 = 壁纸包当时的显示
   （多数同赛博，不同的单独写 `wallpaper`）。不借收敛扩大或缩小「自定义字色」的生效范围：
   原来赛博分支跟自定义字色、浅色分支写死的，令牌也各列照旧（如 `titleText` / `descText`）。
3. **带参数的令牌**（取值依赖运行时变量，如状态色）写成方法：`themeColor.stateText(statusColor)`，
   内部只用 `ThemeColors.onDarkPalette` 区分配色；页面不要拿 `onDarkPalette` 做判断。
4. **两分支同值的直接化简**，不建令牌：赛博 / 壁纸模式的主色本来就是青色，所以
   `isCyber ? CyberColors.cyan : primaryColor` 一律换成主色本身（共 45 处）；`0xFFA356D6 : AppColors.purple` 等同理。
5. **取值方式。** 有 `ref` 的地方 `ref.watch(themeProvider).themeColor.xxx()`；没有 `ref` 的地方
   （无状态组件、静态弹层函数）用 `context.themeColors.xxx()`——`ThemeColorsScope` 挂在应用根部
   （`QlApp` 里 watch），过渡动画期间逐帧更新，和用 ref 的组件看到同一份插值色。
   画笔（CustomPainter）里没有 context，由外面把 `ThemeColors` 传进去。
6. **脚本维护。** `tools/merge/token_table.py` 是令牌目录的唯一事实来源；`apply_tokens.py --check/--write/--apply`
   分别做校验、生成代码与测试、替换页面三目。`--check` 会把每个令牌的两列和旧三目原文逐处比对，对不上就报。

## 后果

- `test/theme_tokens_test.dart`（由脚本生成）把常量令牌在四种外观下的取值固定下来；改令牌只改目录一处再重跑。
- 页面里的 `isCyber` 从 780 个标识符降到 503 个：剩下的不是取值，而是结构分支——22 处页面外壳
  （`isCyber ? CyberBackground(child: scaffold) : scaffold`）、`if (isCyber)` 块、把 `isCyber` 当参数传给组件（98 处）。
  这些由「统一入口」（AppPage / AppCard 等）和页面收敛（任务 05～13）解决。
- 新增令牌先在 `token_table.py` 登记（全局令牌进 `TOKENS`，带参数的进 `PARAM_TOKENS`，把旧三目对到 `PAIRS`），
  再跑 `--write`。只有单个页面用的复杂取值可以在页面里定义私有 `AppToken`，用 `themeColor.resolve(…)` 取。
