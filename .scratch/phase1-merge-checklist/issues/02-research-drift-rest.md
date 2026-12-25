# 无外壳标记、两侧各有实质内容的其余 25 个文件：逐个判定取舍

Type: research
Status: resolved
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

## Answer

2026-12-26 由子代理只读两版源码与 git 历史得出，未运行任何构建。完整结论（25 个文件逐条带 `文件:行号` 证据）见 [research/02-research-drift-rest.md](../research/02-research-drift-rest.md)。

决定分布：取主题版 10、取壁纸版 4、两边合并 4、外壳合并 7（其中 5 个是「以主题版为底」）。25 个里真正的外壳差异只有 7 个，而且都是「一层背景」或「一种控件」级别的薄差异，封装覆盖全部为「能」；其余 18 个是漂移或格式。

| 决定 | 文件 |
|---|---|
| 取壁纸版 | `base/ui/blur_effect.dart`、`log_ascii_art_preview_page.dart`、`log_image_preview_page.dart`（这三个是壁纸版把圆角换成连续曲率）、`module/others/dependencies/dependency_bean.dart`（壁纸版 `fromJson` 判空更严） |
| 两边合并 | `base/http/http.dart`、`base/http/api.dart`、`base/ui/elastic_reorder_list.dart`、`base/ui/selectable_chip.dart` |
| 外壳合并 | `base/ql_app_bar.dart`、`base/app_colors.dart`、`base/ui/highlight/selectable_code_view.dart`（以主题版为底）、`module/config/config_edit_page.dart`（以主题版为底）、`module/others/scripts/script_add_page.dart`（以主题版为底）、`script_code_detail_page.dart`（以主题版为底）、`module/task/add_task_page.dart`（以主题版为底） |
| 取主题版 | 其余 10 个：`cupertino_sheet`、`animated_edit_mode_overlay`、`cyber_slidable`、`log_text_view`、`icloud_utils`（这 5 个去掉注释、空白、引号和尾逗号后正文逐字相同）；`enable_widget`、`radar_scan_view`、`running_widget`、`tree/utilities`、`codemirror/io` |

要点：

- **`rawResponse` 的答案**：它不是壁纸版独有的功能，而是壁纸版 2026-08-04 的修复（提交 b885a84，切换 Node / Linux 镜像源时流式响应被当成 JSON 解码而报保存失败）。全工程只有 `api.dart` 的 `updateNodeMirror`、`updateLinuxMirror` 两处传它；主题版有同样的接口和依赖设置页，只是没拿到这次修复。主题版的「删除依赖 10 分钟超时」也没进壁纸版。所以 `http.dart`、`api.dart` 都是两边合并。主题版这两个接口是否真的会保存失败没有真机验证过，合并后要实测一次。
- **`app_colors.dart` 是令牌来源的差异**：`CyberColors.titleWhite` / `descColor` 壁纸版是读 SP 的 getter（键 `spPrimaryTextColor` / `spSecondaryTextColor`，未设置时回落 FFFFFF / 9A9A9A），主题版是常量 F0F0F0 / 8D8D8D（自定义字色另走 themeProvider 的四个键）。两边互相不是子集：壁纸版多 `cardStroke`，主题版多 `bgPage`；`radiusInput` 壁纸版 24.0、主题版 14.0。合并版必须做成 getter 按包分流；主题版 `cyber_dialog.dart` 有 4 处在 `const TextStyle` 里引用它，改成 getter 后要去掉 `const`，否则编译失败。
- **标记扫描又漏了四类外壳写法**：页面写死 `backgroundColor: Colors.transparent`；`GlassTextField` 换掉裸 `TextField`；主题版一侧「跟随主题色的实色背景」（`themeColor.codeBgColor()`、`themeColor.appBarBg()`）；壁纸版独有的 `GlassAppBarContainer` 和读 SP 的令牌 getter。
- **壁纸版的「透明」写在页面里而不是主题里**（本票 3 个页面里有 2 个写死 `Colors.transparent`）。单包形态下如果保留这些行，切到浅色外观时页面仍是透明的，所以建议阶段 2 约定「页面不写死背景，由主题层决定」。
- **留给票 09 请用户确认的两件事**：① 壁纸版把 4 个组件的圆角改成了连续曲率（`elastic_reorder_list`、`log_ascii_art_preview_page`、`log_image_preview_page`、`selectable_chip`；主题版 2026-11-06 自己也做过全项目 G2 连续曲率，只是漏了这几个），无条件带进主题包会让这 4 处圆角曲线略有变化，或者也按 `kWallpaperEdition` 分流保持主题包外观不变；② 状态徽章取主题版的新设计后，壁纸包依赖页的徽章会比现在大一圈。另：`blur_effect.dart` 里的 `GlassContainer` 两版都没有调用方，是否顺带删掉不在本次合并范围，默认不动。
