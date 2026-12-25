# 无外壳标记、两侧各有实质内容的大文件（10 个）：逐个判定取舍

Type: research
Status: claimed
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
