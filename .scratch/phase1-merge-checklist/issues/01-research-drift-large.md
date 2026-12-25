# 无外壳标记、两侧各有实质内容的大文件（10 个）：逐个判定取舍

Type: research
Status: resolved
Blocked by: —

## Question

下面 10 个文件在两版里都有、内容不同，但按标记扫描没发现外壳类名。它们的差异到底是功能漂移、同一功能的两种写法，还是没被标记扫到的外壳相关代码？逐个给出决定和依据。

- base/theme.dart（差异 724 行）
- base/single_account_page.dart（272）
- module/home/home_page.dart（261）
- module/others/two_factor_sheet.dart（162）
- base/ui/scope_picker.dart（142）
- base/ui/search_cell.dart（127）
- module/others/dependencies/dependency_viewmodel.dart（115）
- base/ui/log_line_renderers.dart（110）
- base/ui/notify.dart（107）
- module/env/add_env_page.dart（100）

特别关注：`base/theme.dart` 是外观与配色的核心，要分清哪些差异是「壁纸版恒为深色」带来的、哪些是主题版后来的功能（跟随系统、白色主题、自定义文字颜色等）；`base/http/http.dart`、`api.dart` 不在本票，但若发现本票文件依赖它们的差异（例如 `rawResponse` 形参），请记录。

## Answer

结论全文：[`research/01-research-drift-large.md`](../research/01-research-drift-large.md)。

- 决定分布：外壳合并 2（`theme.dart`、`search_cell.dart`）；两边合并 2（`home_page.dart`、`add_env_page.dart`）；取壁纸版 1（`dependency_viewmodel.dart`，壁纸版另有 600ms 保底）；取主题版 5（`single_account_page`、`two_factor_sheet`、`scope_picker`、`log_line_renderers`、`notify`）。其中 `single_account_page`、`two_factor_sheet`、`scope_picker`、`log_line_renderers` 的差异其实只是注释或格式。
- 对规则的修正：`theme.dart` 在壁纸版里是主题版功能的子集加「恒深色透明化」。整体取壁纸版会丢掉跟随系统、白色主题、分外观的字体色、主题切换动画。所以它不能套「外壳文件先整体取壁纸版写法」的通则，要以主题版为底、反向叠加壁纸特有的部分（四套 ThemeData 与 ThemeColors 背景全透明、系统栏恒透明、强制 modeCyber）。
- 标记扫描漏了四类外壳写法：透明色替换、直写 `BackdropFilter`、`GlassTextField`、具名参数的 `isCyber` 三目。后续各票按这四类补看。
- 跨票线索：`CyberColors.titleWhite` / `descColor` 在壁纸版是读 SharedPreferences 的 getter、在主题版是常量；`api.dart` 的 `delDependency` 回退分支仅主题版带 10 分钟超时；壁纸版 `Http.put` 多一个 `rawResponse` 形参。
- 需要人工确认的疑点在结论文件里逐条列出（例如主题版非赛博模式的默认次字体色与壁纸版不同）。
