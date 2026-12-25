# 无外壳标记、两侧各有实质内容的其余 25 个文件：逐个判定取舍

Type: research
Status: claimed
Blocked by: 01

## Question

与「大文件」那张票同样的问题，对象是剩下 25 个差异较小的文件。逐个给出决定和依据。

- base/http/http.dart（59）、base/http/api.dart（36）
- base/ql_app_bar.dart（64）、base/cupertino_sheet.dart（27）、base/app_colors.dart（34）
- base/ui/blur_effect.dart（54）、base/ui/notify.dart 之外的基础组件：animated_edit_mode_overlay（12）、cyber/cyber_slidable（62）、elastic_reorder_list（16）、enable_widget（13）、highlight/selectable_code_view（90）、log_ascii_art_preview_page（8）、log_image_preview_page（7）、log_text_view（33）、radar_scan_view（7）、running_widget（61）、selectable_chip（50）、tree/utilities（5）
- module/code_editor/codemirror/io.dart（7）、module/config/config_edit_page.dart（69）
- module/others/dependencies/dependency_bean.dart（28）、module/others/scripts/script_add_page.dart（34）、script_code_detail_page.dart（39）
- module/task/add_task_page.dart（57）、utils/icloud_utils.dart（49）

（以上都在 `lib/` 下；基础组件一行里省略了公共前缀 `base/ui/`。）

特别关注：`base/http/http.dart` 的 `put` 方法在壁纸版多一个 `rawResponse` 形参，要查清它被谁调用、主题版没有它是否意味着壁纸版有主题版没有的功能。
