# 外壳差异·16 个基础设施文件：功能点与可封装性

Type: research
Status: resolved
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

## Answer

2026-12-26 由子代理只读两版源码与 git 历史得出，未运行任何构建。完整结论（16 个文件逐条带 `文件:行号` 证据，含路由对照表 30 条、入口初始化对照表）见 [research/10-research-shell-small-infra.md](../research/10-research-shell-small-infra.md)。

决定：取主题版 4（`container_transform_route`、`capsule_glow_card`、`cyber_dialog`、`selector_card`）、取壁纸版 1（`card_transition_source`，主题版是它的子集）、两边合并 4（`main.dart`、`sp_const`、`app_config_backup`、`glass_text_field`）、外壳合并 7（`routes`、`account_page_transition`、`settings_widgets`、`tag_chip`、`cyber_background`、`selection_follow_text_field` 与 `upload_script_widget` 以主题版为底）。封装覆盖：不能 5、部分 4、能 4、非外壳 3。

三个特别关注点的结论：

- **存储键迁移**（ADR-0004）：从主题版升级不需要迁移任何键。从壁纸版升级，真正要处理的只有壁纸版的两个自定义字色键 `spPrimaryTextColor` / `spSecondaryTextColor`（主题版全库没有）和外观值 `spThemeStyle`；其余键同名同义同类型，壁纸独有的模糊键和 `wallpaper_config_v1` 主题版从未写过、缺省有兜底。备份文件两版格式一致、互相认得（同 `kind`、同 `v: 1`、按键名恢复、不做白名单），不会错位。**`spThemeStyle` 同名不同义**：主题版的 3 是赛博黑底，壁纸版的 3 是壁纸模式，而且壁纸版启动时会把非 3 的值强制改写成 3（`W:theme.dart:73-78`）。
- **路由**：30 个路由名和参数两版逐字相同，只是 `ContainerPageRoute` 全换成 `WallpaperPageRoute`，其中 18 个 case 多了 `blurSigma: 6`。壁纸设置页进了路由表，模糊调节页没进，是「我的」页直接 push。路由表之外还有 68 / 69 处直接 new 路由的调用点，分散在 27 / 30 个文件，要和路由表一起收口成一个路由工厂。
- **入口**：壁纸版多三样——`runApp` 前 await `WallpaperService.init`、edgeToEdge 加系统栏图标写死浅色、根部 Stack 在 Navigator 之下垫壁纸。根部壁纸层必须按外观模式切换，否则浅色 / 白 / 深色外观下要么白解码一张壁纸，要么从透明页面透出深色壁纸。

对后续设计有直接影响的三个事实：

- **页面路由的「收回可打断续播」只在主题版**（`M:container_page_route.dart:59-94`），壁纸版 `WallpaperPageRoute` 没有这段。路由工厂不能拿壁纸版路由类当底，要用主题版的页面路由类加上壁纸版的模糊参数和经典转场门控；`ContainerCollapseTracker` 也取主题版（它同时跟踪页面路由和账号页路由）。
- 壁纸版的经典转场门控（`card_transition_source.dart`，经典模式下不隐藏源卡片，1a42231）主题版没有回流：主题版经典模式下源卡片一直隐藏到返回结束，返回动画末尾卡片会突然出现。
- `cyber_dialog.dart` 两版都是死代码（壁纸版零导入，主题版只有 `push_setting_page.dart:201` 用了一个 `CyberInputDecoration`）；`capsule_glow_card.dart` 的 71 行全是 dart format，`selector_card.dart` 的 174 行里只有 2 行语义差异。事实表的差异行数在这几个文件上明显虚高。

**留给票 09 请用户拍板或实测的 6 件事**（见结论文件第 6 节和清单第 6 节）：`spThemeStyle = 3` 的含义与强制改写是否保留；两套字色键同时存在时谁优先；edgeToEdge 和系统栏样式是否也带进主题包（要真机回归）；备份是否包含 AI 会话记录；验证覆盖安装迁移需要不带 `.exp` 后缀的同签名测试包和装过旧版的设备（由用户决定）；主题版 `main.dart:39` 的临时诊断 `QlDebugLog.releaseLogging = true` 去不去。
- 2026-12-26 用户拍板后更新：连续曲率圆角带进主题包，`selector_card.dart` 由「取主题版」改为「取壁纸版」。壁纸模式用新的外观值、字色沿用壁纸版键名（ADR-0007）；备份不含 AI 会话；edgeToEdge 两个包都启用；iOS 两个包用同一个 Bundle ID（ADR-0006）。
