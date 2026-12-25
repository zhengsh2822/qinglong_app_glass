# 外壳差异·中等的 13 个文件：功能点与可封装性

Type: research
Status: resolved
Blocked by: —

## Question

与「最大的 4 个页面」那张票相同的 5 个问题，对象是下面 13 个文件（括号里是差异行数，都在 `lib/` 下）：

- module/subscribe/subscribe_page.dart（465）
- module/backup/backup_restore_page.dart（460）
- module/others/task_log/task_log_page.dart（428）
- module/others/text_size_page.dart（361）
- module/appkey/appkey_page.dart（331）
- base/ui/glass_segmented_tab.dart（327）——基础设施
- module/subscribe/subscribe_detail_page.dart（325）
- module/appkey/add_appkey_page.dart（324）
- module/others/about_page.dart（318）
- module/push_setting_page.dart（314）
- module/others/update_password_page.dart（287）
- base/ui/selector_sheet.dart（265）——基础设施
- module/config/add_config_page.dart（228）

## Answer

2026-12-26 由子代理只读两版源码与 git 历史得出，未运行任何构建。完整结论（13 个文件逐条带 `文件:行号` 证据）见 [research/06-research-shell-medium.md](../research/06-research-shell-medium.md)。

| 路径 | 决定 | 能否被统一封装覆盖 | 风险 |
|---|---|---|---|
| module/subscribe/subscribe_page.dart | 外壳合并 | 部分 | 中 |
| module/backup/backup_restore_page.dart | 外壳合并 | 部分 | 中 |
| module/others/task_log/task_log_page.dart | 两边合并 | 部分 | 高：搜索大小写、防抖、首帧预取两版行为不同 |
| module/others/text_size_page.dart | 两边合并 | 部分 | 高：颜色分组与存储键不同 |
| module/appkey/appkey_page.dart | 外壳合并 | 部分 | 低 |
| base/ui/glass_segmented_tab.dart | 外壳合并 | 不能 | 中 |
| module/subscribe/subscribe_detail_page.dart | 两边合并 | 部分 | 高：删除后是否返回列表两版不同 |
| module/appkey/add_appkey_page.dart | 外壳合并 | 部分 | 低 |
| module/others/about_page.dart | 外壳合并 | 部分 | 高：更新检测地址是两版各自的仓库 |
| module/push_setting_page.dart | 外壳合并 | 部分 | 高：「通知设置」小节标题仅主题版有 |
| module/others/update_password_page.dart | 外壳合并 | 能 | 中 |
| base/ui/selector_sheet.dart | 外壳合并 | 不能 | 中 |
| module/config/add_config_page.dart | 外壳合并 | 部分 | 低 |

要点：

- **主题版一侧也有必须保留的东西，不只是壁纸版有修复**：任务日志搜索忽略大小写（`task_log_page.dart:138-141`，476f516）；订阅详情删除后返回列表（`subscribe_detail_page.dart:305-306`，壁纸版迁移弹窗时把这行 `pop` 丢了，现在删完留在详情页）；备份页「处理中」蒙层（`backup_restore_page.dart:186-196`）；配置页 `_nameController.dispose()`。阶段 2 整体取壁纸版写法时，这些都要按结论文件各节 ② 留下。
- **关于页带着版本专属内容，阶段 2 会直接带走**：3 处仓库地址（`qinglong_app_glass` 对 `qinglong_app_glass_Wallpaper`）、1 处介绍文案。必须用 `kWallpaperEdition` 分开，否则主题包会去壁纸版仓库检查更新。
- **字体设置页是功能分叉，不是外壳差异**：主题版是「浅色 / 深色」两组颜色加页内私有取色弹层（79be444），壁纸版是单组加共享 `ColorPickerSheet`，存储键不同（壁纸版 `spPrimaryTextColor` / `spSecondaryTextColor`，主题版全库没有这两个键）。壁纸版用户存过的自定义颜色要做一次键迁移才读得到。
- 两个基础设施组件（`glass_segmented_tab`、`selector_sheet`）对外接口两版完全一致，差别全在内部外观，可以各做成一个组件。
- 外壳形态：转场路由 7 页 14 处，壁纸版路由带 `blurSigma` / `blurTintColor`，不是换类名就行；滑动卡 3 页；输入框容器 3 页；壁纸版「卡片模糊值」键 `spCardBlurSigma` 被 19 个文件引用。
- 壁纸版任务日志页有 6 处临时诊断日志，且 `QlDebugLog.releaseLogging = true`（注释写「临时诊断」），主题版是 false。
- **留给票 09 请用户拍板的 7 件事**（选项与后果见结论文件第 5 节和清单第 6 节）：字体设置页怎么合；任务日志搜索行为；订阅详情删除后是否返回列表；通知设置页小节标题留不留；订阅页赛博下的取色；改密页滚动容器；临时诊断日志带不带。
