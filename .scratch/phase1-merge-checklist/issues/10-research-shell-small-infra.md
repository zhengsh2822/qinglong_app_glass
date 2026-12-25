# 外壳差异·16 个基础设施文件：功能点与可封装性

Type: research
Status: claimed
Blocked by: —

## Question

与「最大的 4 个页面」那张票相同的 5 个问题，对象是 16 个带外壳差异的非页面文件（差异行数从 174 到 11，都在 `lib/` 下）。它们是路由、转场、卡片容器、输入框和存储键，各票指出的「两层封装覆盖不到」多半落在这一层，所以除了 5 个问题，每个文件还要回答「它是不是可以做成一个统一入口（路由工厂、滑动卡变体、令牌出口），让页面不用再各写一遍」。

从票 07 拆出（2026-12-26）。文件（括号里是差异行数）：

| 路径 | 差异行 | 类别 | 它管什么 |
|---|---|---|---|
| base/routes.dart | 134 | B | 路由表：`ContainerPageRoute` 对 `WallpaperPageRoute`，壁纸版多出的两个路由 |
| main.dart | 120 | B | 入口：壁纸版无条件铺 `WallpaperBackground`、系统栏样式、初始化 |
| base/sp_const.dart | 37 | D | SP 键常量 |
| utils/app_config_backup.dart | 95 | D | 配置备份与恢复的键集合 |
| base/ui/card_transition_source.dart | 40 | B | 卡片展开转场的来源（经典右滑分支） |
| base/ui/container_transform_route.dart | 34 | E | 容器展开转场路由（壁纸版内嵌 `WallpaperBackground`） |
| base/ui/account_page_transition.dart | 11 | E | 账号页切换转场 |
| base/ui/capsule_glow_card.dart | 71 | C | 赛博胶囊卡片 |
| base/ui/selector_card.dart | 174 | C | 选择卡 |
| base/ui/settings_widgets.dart | 28 | D | 设置页卡片（壁纸版内部是 `GlassCard`） |
| base/ui/tag_chip.dart | 67 | D | 标签 |
| base/ui/cyber/cyber_background.dart | 44 | C | 赛博背景 |
| base/ui/cyber/cyber_dialog.dart | 132 | C | 赛博弹窗 |
| base/ui/glass_text_field.dart | 130 | D | 毛玻璃输入框 |
| base/ui/selection_follow_text_field.dart | 86 | D | 选区跟随输入框 |
| base/upload_script_widget.dart | 63 | B | 上传脚本弹层 |

特别关注：

- **存储键迁移**（ADR-0004：合并版要能覆盖安装任一版并保留数据）：`sp_const.dart` 和 `utils/app_config_backup.dart` 里，壁纸版独有的键有哪些（如 `spCardBlurSigma`、`spCardSolidColor`、`wallpaper_config_v1`）、自定义字体色的键两边是否同名不同数量（票 01 发现壁纸版一对、主题版四个）、备份文件的格式两版是否互相认得。要给出「从主题版升级」「从壁纸版升级」两种情况下各需要迁移哪些键、映射到合并版的哪个键。
- **路由**：`routes.dart` 里逐条列出两版分别用哪种页面路由的页面；壁纸版独有两个路由（`wallpaper_setting_page`、`blur_settings_page`）的注册位置。
- **入口**：`main.dart` 两版的初始化顺序差异，壁纸版全局铺 `WallpaperBackground` 对合并版四种外观模式意味着什么（票 04 记录 `W:main.dart:314`）。
