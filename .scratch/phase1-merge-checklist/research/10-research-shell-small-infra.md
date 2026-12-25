# 外壳差异·16 个基础设施文件：统一入口与存储键迁移

对应票：`issues/10-research-shell-small-infra.md`。取证日期 2026-12-26，只读两版源码与 git 历史得出（`git diff --no-index --unified=3`、`git log`、`git log -S`），未运行任何构建，未改动任何源码。
记号：`M` = 主题版（`merged/lib/`），`W` = 壁纸版（`wall_ref/lib/`）。`M:routes.dart:88` 指主题版该文件第 88 行，行号取自当前工作副本（主题版 HEAD `61eda81` 之后 `lib/` 未改，壁纸版 HEAD `4627e0c`）。

## 1. 总体印象

16 个文件里真正的外壳差异集中在三层：路由层（`routes.dart` 加 3 个转场文件：`ContainerPageRoute` 对 `WallpaperPageRoute`、二级页壁纸模糊参数、容器底色）、入口（根部壁纸层、系统栏、初始化顺序）和 6 个容器/输入组件（卡壳换成 `GlassCard` / `OptimizedFrostedGlass`，并在组件里直读 `spCardBlurSigma`）。有 3 个文件没有语义上的外壳差异：`capsule_glow_card.dart` 全部是 dart format 换行，`container_transform_route.dart` 只差注释和 `ContainerCollapseTracker` 所在的文件，`cyber_dialog.dart` 在两版都已是死代码。事实表的差异行数在这里明显虚高：`selector_card.dart` 的 174 行里只有 2 行语义差异，`capsule_glow_card.dart` 的 71 行全是换行。

与外壳无关的漂移是双向的，而且多是「一边有修复、另一边没有」：壁纸版带着主题版缺的经典转场源卡片门控（1a42231），主题版带着壁纸版缺的弹窗控制器释放（df84d79）、确认弹窗限高滚动（b489c98）、导入备份后清 AI 密钥缓存（295ff8d）、切换账号前的 `isRegistered<Http>` 守卫，以及页面路由的收回可打断续播（壁纸版 `WallpaperPageRoute` 没有）。`app_config_backup.dart` 是「同一功能两种写法」：两版在 12-05 / 12-06 各自把 AI 助手和京东助手纳入备份，主题版用 17 个键的显式清单，壁纸版用 `agent_` 前缀匹配。存储面比票面预期的小：两版同名键的类型和含义基本一致，真正要迁移的只有壁纸版的两个自定义字色键；但 `spThemeStyle` 是同名不同义（主题版 0–3 四种外观，壁纸版恒为 3 且启动时改写），单包形态下需要拍板。备份文件两版互相认得（同 `kind`、同 `v: 1`、按键名恢复、不做白名单过滤），不会错位，但字色不按键名映射就不会生效。

## 2. 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 缺口层 | 风险 |
|---|---|---|---|---|---|---|
| base/routes.dart | 外壳差异 | 外壳合并 | 路由类 `ContainerPageRoute` 对 `WallpaperPageRoute`，19 处二级页模糊参数，多 1 个路由 | 不能 | 转场路由 | 中：路由表外还有 68 / 69 处直接 new 路由的调用点要一起收口成一个路由工厂；二级页在非壁纸外观下的底色由路由类决定 |
| main.dart | 外壳差异 + 功能漂移（两边各有） | 两边合并 | 根部 Stack 垫 `WallpaperBackground`；系统栏样式与 edgeToEdge；初始化顺序 | 部分 | 基础设施实现差异 | 中：系统栏图标写死浅色，浅色/白两种外观下不可见；edgeToEdge 会改变主题版全部页面的 insets 行为，需实测 |
| base/sp_const.dart | 外壳差异（薄）+ 同一功能两种写法 | 两边合并 | 键集合：自定义字色 4 键对 2 键；壁纸版多 8 个常量 | 不能 | 壁纸专属设置；基础设施实现差异 | 高：升级后自定义字色会丢——壁纸版 `spPrimaryTextColor` / `spSecondaryTextColor` 必须改名迁移到 `spCyber*`；壁纸版启动时还会把 `spThemeStyle` 改写成 3 |
| utils/app_config_backup.dart | 同一功能两种写法 + 壁纸专属 | 两边合并 | 白名单多壁纸键；多 `wallpaper` 字段（内嵌壁纸文件） | 不能 | 壁纸专属设置；基础设施实现差异 | 高：备份/恢复涉及数据——跨版恢复时字色不映射就不生效；AI 会话记录是否入备份两版不同 |
| base/ui/card_transition_source.dart | 外壳差异 + 功能漂移（W 有修复） | 取壁纸版 | push 的路由类 + 模糊参数 + 经典转场门控 | 不能 | 转场路由 | 中：M 是 W 的子集；取 W 后模糊参数要按包关掉，经典转场门控是 M 缺的修复 |
| base/ui/container_transform_route.dart | 仅注释 + 同一功能两种写法（类位置） | 取主题版 | 无语义差异（`ContainerCollapseTracker` 所在文件不同） | — | — | 低：tracker 的内容要取主题版（同时跟踪两类路由） |
| base/ui/account_page_transition.dart | 外壳差异 | 外壳合并 | 容器底色：主题 scaffold 色对内嵌 `WallpaperBackground` + `0xFF080A0D` | 不能 | 转场路由 | 中：添加账号页转场在非壁纸外观下需要主题底色 |
| base/ui/capsule_glow_card.dart | 仅格式 | 取主题版 | 无（全部 dart format 换行） | — | — | 低 |
| base/ui/selector_card.dart | 仅格式 + 同一功能两种写法（圆角曲线） | 取主题版 | 裁剪：`ClipRRect` 对 `ClipPath` 连续曲率 | 能 | 无 | 低：圆角曲线是否带进主题包等票 09 |
| base/ui/settings_widgets.dart | 外壳差异 | 外壳合并 | `SettingsCard`：主题实色 Container 对 `GlassCard(sigma: 10)` | 能 | 无 | 低 |
| base/ui/tag_chip.dart | 外壳差异 | 外壳合并 | 外包 `OptimizedFrostedGlass`，组件内直读 `spCardBlurSigma` | 能 | 无 | 低 |
| base/ui/cyber/cyber_background.dart | 外壳差异 | 外壳合并 | 底色：`CyberColors.bg` + 底部青光对透明 | 能 | 无 | 低 |
| base/ui/cyber/cyber_dialog.dart | 功能漂移（两边各有）+ 死代码 | 取主题版 | 蒙版模糊 25 对 10；按钮圆角；MiSans | — | — | 低：两版都无调用方（M 仅 `CyberInputDecoration` 1 处） |
| base/ui/glass_text_field.dart | 外壳差异 + 功能漂移（两边各有） | 两边合并 | 输入框壳：实色（随毛玻璃开关）对毛玻璃 + 聚焦高亮 | 部分 | 壁纸专属设置 | 中：M 明确不用 BackdropFilter（高刷 GPU），W 全用毛玻璃；两版调用点 2 处对 19 处 |
| base/ui/selection_follow_text_field.dart | 外壳差异 | 外壳合并（以主题版为底） | 裸 `TextField` 对毛玻璃壳；W 丢弃调用方的 decoration | 部分 | 壁纸专属设置 | 低 |
| base/upload_script_widget.dart | 外壳差异 + 同一功能两种写法 | 外壳合并（以主题版为底） | 卡壳 `OtherPageCard` 对 `GlassCard`；3 处路由 | 部分 | 转场路由 | 低 |

「两边合并」= 两边各有与外壳无关、必须保留的功能点或修复；「外壳合并」= 没有漂移，或漂移只有一侧有且量很小。决定分布：取主题版 4、取壁纸版 1、两边合并 4、外壳合并 7。
## 3. 逐文件要点
### 3.1 lib/base/routes.dart（M 227 行 / W 285 行）
**① 外壳差异形态**：30 个 case 主题版全部 `ContainerPageRoute`（M:76-214），壁纸版全部 `WallpaperPageRoute`（W:77-278）；其中 18 个 case（19 处，任务日志两支各一处）壁纸版额外传 `blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50)`（写死的赛博色值，如 W:97-98、262-263），逐条见 4.2。壁纸版独有：`routeWallpaperSetting = "/wallpaper_setting"`（W:72，case 在 W:277-280，import 在 W:28）和 `app_colors.dart` 的 import（W:36-37）。纯 dart format：W:41 把 `routeHomePage` 和 `routeLogin` 挤在同一行、`routeTaskLog` 挪了位置（M:50 对 W:54），无语义，约 4 行。
**② 主题版一侧必须保留**：本文件内没有（只有一行注释 M:203）。但路由类本身有：页面路由的「收回可打断续播」只做在主题版（M:container_page_route.dart:59-94、335-351），壁纸版 `WallpaperPageRoute` 的构造函数没有这段（W:wallpaper_page_route.dart:48-62，全库 `_collapsing` / `_interrupted` 只出现在 container_transform_route.dart）。
**③ 壁纸版一侧独有**：二级页壁纸模糊参数；壁纸设置路由。
**④ 与外壳无关的漂移**：没有。30 个路由名常量和 `settings.arguments` 的取法两版逐字相同。
**⑤ 能否做成统一入口**：能，而且应该——路由表之外还有 68 处（M）/ 69 处（W）直接 new 路由的调用点，分散在 27 / 30 个文件，壁纸版其中 38 行带 `blurSigma:`（21 个文件）。做成一个路由工厂（按包/外观选路由类、集中模糊参数和经典转场门控）后页面不再各写一遍。两层封装覆盖不到，缺口层：转场路由。
### 3.2 lib/main.dart（M 534 行 / W 530 行）
**① 外壳差异形态**：根部：M:317 `child: child ?? Container()` 对 W:312-316 用 `Stack` 在 Navigator 之下垫一层 `Positioned.fill(WallpaperBackground())`（W:314）。初始化：壁纸版在 `SpUtil.getInstance()` 后多一句 `await WallpaperService.instance.init()`（W:50-51，内部再取一次 `SharedPreferences` 并读 `wallpaper_config_v1`，W:wallpaper_service.dart:196-210）。系统栏：M 在 `runApp` 之后、仅 Android、只把状态栏设透明（M:111-116）对 W 在 `runApp` 之前先 `setEnabledSystemUIMode(edgeToEdge)`（W:66-68）再设状态栏/导航栏/分隔线全透明、两栏图标恒 `Brightness.light`（W:69-77）。主题过渡时长：M 在圆形扩散期间为 0、否则 600ms（M:267、312-316）对 W 恒 800ms（W:310）。写死的 `Colors.transparent`：M:113 对 W:71、73、74。纯格式/注释：import 顺序、`_withGlobalFontWeight` 是否拆临时变量（M:264-266 对 W:270-273）、`viewInsets` 与 `child:` 三目换行、生物识别换行，约 40 行，无语义。
**② 主题版一侧必须保留**：主题圆形扩散期间 `AnimatedTheme` 时长归零（M:267、313-315；`themeRevealActiveProvider` 全库只在主题版：M:theme.dart:28、M:setting_page.dart:218/286/371）；切换账号前 `getIt.isRegistered<Http>` 守卫（M:382，W:381 直接取）；错误页「还原配置」里的 `context.mounted` 守卫和 `pop`（M:78、81，W:94 之后没有）；临时诊断 `QlDebugLog.releaseLogging = true`（M:39，注释自述定位后应移除）和 `[字体排查]` 调试输出（M:184-192）。
**③ 壁纸版一侧独有**：edgeToEdge + 完整系统栏样式（W:66-77）；`WallpaperService.init`（W:51）；根部壁纸层（W:312-316）；错误页还原按钮 `danger: true`（W:91 对 M:75，破坏性操作标红更合理，可取 W）。
**④ 与外壳无关的漂移**：主题过渡时长 600 对 800ms（参数漂移，M 的值和扩散特性绑定，取 M）；错误页细节 M 更全；`currentAccountIndex = 0` 从 M:415 挪到 W:425，无语义。
**⑤ 能否做成统一入口**：部分。根部背景层可以做成「主题层背景」入口（按外观模式决定垫什么），但 `runApp` 前的初始化顺序和系统栏样式不在两层封装范围内。缺口层：基础设施实现差异。对四种外观模式的影响见 4.3。
### 3.3 lib/base/sp_const.dart（M 67 行 / W 66 行）
**① 外壳差异形态**：自定义字色：主题版四个键 `spCyberPrimary/SecondaryTextColor`、`spThemePrimary/SecondaryTextColor`（M:31-35，赛博/非赛博各一对）对壁纸版两个键 `spPrimaryTextColor`、`spSecondaryTextColor`（W:29-30）；编码相同（int ARGB32，-1 = 未设：M:theme.dart:180、W:theme.dart:57）。壁纸版独有常量：`spBgBlurSigma`、`spCardBlurSigma`（W:36、38）、`spCardSolidOpacity`、`spCardSolidColor`（W:43-44）、`spGithubLastReleaseTime`、`spGithubLastReleaseNo`（W:45-46，全库无读取）。同名键只挪了位置：`spClassicPageTransition`（M:39 对 W:42）、`spBlurEffect`（M:48-53 对 W:37）。注释和空行差异约 20 行，无语义。
**② 主题版一侧必须保留**：四个字色键；`spThemeFollowSystem`（两版都定义，M:26 / W:26，但只有主题版读写，壁纸版全库没有 `SpUtil.*` 调用它）。
**③ 壁纸版一侧独有**：上面 8 个常量，外加不在本文件的 `wallpaper_config_v1`（W:app_config_backup.dart:22、W:wallpaper_service.dart:168）。
**④ 与外壳无关的漂移**：「同一功能两种写法」= 自定义字色的键（4 个对 2 个）。没有别的漂移。
**⑤ 能否做成统一入口**：能做成「令牌出口」：读取一律走 getter（票 01、02 已定 `app_colors.dart` 的令牌做 getter 按包分流），键名不出现在组件里，改名迁移只在启动时做一次。两层封装覆盖不到，缺口层：壁纸专属设置；基础设施实现差异。
### 3.4 lib/utils/app_config_backup.dart（M 260 行 / W 283 行）
**① 外壳差异形态**：不是页面外壳，和外壳有关的是白名单和文件内容：壁纸版白名单多 `spBgBlurSigma`、`spCardBlurSigma`、`spCardSolidOpacity`、`spCardSolidColor`（W:40-44）和 `wallpaperPrefKey`（W:55），字色两键对主题版四键（M:28-31 对 W:30-31）；备份多一个 `wallpaper: {path, data}` 字段，把本地壁纸文件 base64 进去（W:134-152、174-177），恢复时写回 documents（W:224-235）。全部是语义差异，没有格式差异。
**② 主题版一侧必须保留**：导入后 `AgentConfigStore.clearSecretCache()`（M:211-212，295ff8d；壁纸版没有——方法在 W:agent_config.dart:236 存在但恢复流程不调用，旧 API Key 缓存要等重启才换）；AI 配置用 17 个键的显式清单（M:57-75）。
**③ 壁纸版一侧独有**：壁纸文件内嵌（73af537）；`_isAgentKey` 前缀匹配（W:82、128，61237ea）。
**④ 与外壳无关的漂移**：「同一功能两种写法」——两版各自把 AI 助手和京东助手纳入备份（W 61237ea 12-05，M 295ff8d 12-06）。范围不同：主题版清单不含会话（M:25 注释写明不收 AI 会话），壁纸版 `agent_` 前缀会把会话分块 `agent_session_v5_*` 一起收进去（会话确实存在 SP：M:agent_session_store.dart:71、W:70）。
**⑤ 能否做成统一入口**：不能。缺口层：壁纸专属设置；基础设施实现差异。
### 3.5 lib/base/ui/card_transition_source.dart（M 97 行 / W 119 行）
**① 外壳差异形态**：主题版点击后无条件隐藏源卡片并 push `ContainerPageRoute(sourceRect, sourceChild, sourceRadius: 18, sourceHighlightOpacity: 0.06)`（M:61-62、66-72）对壁纸版先读 `spClassicPageTransition`（W:72-75），经典转场时不隐藏源卡片（W:78-80），push `WallpaperPageRoute` 并转交 `blurSigma` / `blurTintColor`（新参数 W:27-28、43-44、86-87），另传 `sourceBlurSigma: SpUtil.getDouble(spCardBlurSigma, defValue: 4)`（W:92）和写死的 `sourceBorderColor: CyberColors.cardStroke`（W:94）。其余约 10 行是注释，无语义。
**② 主题版一侧必须保留**：没有——本文件主题版是壁纸版的子集（75c5731 同步自壁纸版）。
**③ 壁纸版一侧独有**：经典转场门控（1a42231，2026-11-05「源卡片隐藏门控」），主题版没有回流：主题版经典模式下源卡片一直隐藏到返回结束（M:62、80、93），返回动画末尾卡片会突然出现。
**④ 与外壳无关的漂移**：没有。
**⑤ 能否做成统一入口**：能（卡片层 `AppCard` 的「打开页面」出口，内部调路由工厂）；两层封装覆盖不到路由部分。缺口层：转场路由。
### 3.6 lib/base/ui/container_transform_route.dart（M 174 行 / W 196 行）
**① 外壳差异形态**：没有语义上的外壳差异：三处注释措辞不同（M:20、84-85、155-157 对 W:20、83、155-157）；`ContainerCollapseTracker` 主题版放在 container_page_route.dart:335-351，壁纸版放在本文件 W:174-196（因为壁纸版没有 container_page_route.dart）。类本身两版相同，`background` 参数（M:44）和 `pageBackground` 默认值 `0xFF080808`（M:49）两边都有。
**② 主题版一侧必须保留**：主题版的 tracker 同时跟踪页面路由和账号页路由（M:container_page_route.dart:339-341、347-350）。
**③ 壁纸版一侧独有**：只有类的位置；壁纸版的 tracker 只跟踪 `ContainerTransformRoute`（W:186、192）。**④ 与外壳无关的漂移**：「同一功能两种写法」，只是位置。阶段 2 若用壁纸版路由类替掉 `container_page_route.dart`，tracker 内容要取主题版，位置可以随壁纸版。
**⑤ 能否做成统一入口**：—（非外壳差异文件）。
### 3.7 lib/base/ui/account_page_transition.dart（M 29 行 / W 30 行）
**① 外壳差异形态**：主题版容器底色取当前主题 `scaffoldBackgroundColor`（M:15、24）对壁纸版给容器内嵌 `background: const WallpaperBackground(cacheBlur: true)`（W:20）并把 `pageBackground` 写死成 `Color(0xFF080A0D)`（W:25，不随主题）；多一行 import（W:4）。
**② 主题版一侧必须保留**：跟随主题色的底色（三种非壁纸外观靠它）。
**③ 壁纸版一侧独有**：内嵌壁纸背景。**④ 与外壳无关的漂移**：没有（两版都来自 2026-10-25 的 75c5731 / a45aa8f）。
**⑤ 能否做成统一入口**：不能被两层封装覆盖。缺口层：转场路由。（`pushAccountPageFromTitle` 两版各 2 处调用。）
### 3.8 lib/base/ui/capsule_glow_card.dart（M 192 行 / W 193 行）
**① 外壳差异形态**：全部是 dart format 的三目嵌套换行（M:131-178 对 W:131-180，`borderColor`、`borderWidth`、`backgroundColor`、`shape`、`decoration` 五处），约 71 行，无语义。写法两版相同：赛博 `CyberColors.cyan` / `cardBg`，非赛博白边加 `#F7F7F7` / `#EDEDF2` 实色（M:131-152）。
**② 主题版一侧必须保留**：无。**③ 壁纸版一侧独有**：无（两边 2026-11-06 各自接入 G2 连续曲率：M 3521ae2、W 3f8a5af）。**④ 与外壳无关的漂移**：无。
**⑤ 能否做成统一入口**：—（非外壳差异文件）。调用点：主题版 31 处 / 19 个文件，壁纸版只有 3 处。
### 3.9 lib/base/ui/selector_card.dart（M 235 行 / W 243 行）
**① 外壳差异形态**：只有一处语义差异：M:83-84 `ClipRRect(borderRadius: BorderRadius.circular(18))` 对 W:84-85 `ClipPath(clipper: ShapeBorderClipper(shape: appCornerBorder(radius: 18)))`（连续曲率裁剪），加一行 import（W:6）。其余约 170 行是列表项三目嵌套的重新缩进（M:103-231 对 W:104-241），无语义。色值取法两版相同：`themeProvider.themeColor.titleColor()` / `descColor()`，勾选用 `isCyber ? CyberColors.cyan : primaryColor`。
**② 主题版一侧必须保留**：无。**③ 壁纸版一侧独有**：连续曲率裁剪。**④ 与外壳无关的漂移**：「同一功能两种写法」——圆角曲线，属于票 09 待确认的「连续曲率是否带进主题包」。
**⑤ 能否做成统一入口**：能（卡片层统一裁剪）。缺口层：无。
### 3.10 lib/base/ui/settings_widgets.dart（M 214 行 / W 212 行）
**① 外壳差异形态**：`SettingsCard`：主题版是 `Container` + `BoxDecoration(color: themeColor.settingBordorColor(), radius 18)`，margin / padding 类型 `EdgeInsetsGeometry?`（M:21-22、33-40）对壁纸版是 `GlassCard(margin, padding, radius: 18, sigma: 10)`，类型收窄成 `EdgeInsets?`（W:23-24、35-40，import W:5）。其余只有注释：`SettingsSwitchRow` 的说明（M:81-83 对 W:81），代码两版相同，都是 Material `Switch`（M:133 / W:131；两版 12-14 都换过：M c8116c8、W 1900804，壁纸版注释里还写着 CupertinoSwitch，已过时）。
**② 主题版一侧必须保留**：无——`SettingsCard(` 在主题版全库 0 个调用点（主题版里是死组件），文件里其余组件两版相同。
**③ 壁纸版一侧独有**：`SettingsCard` 在壁纸版有 17 处调用（icloud_page、about_page、wallpaper_setting_page、setting_page）。**④ 与外壳无关的漂移**：没有。
**⑤ 能否做成统一入口**：能（就是卡片层 `AppCard`）。缺口层：无。
### 3.11 lib/base/ui/tag_chip.dart（M 52 行 / W 65 行）
**① 外壳差异形态**：主题版 `Container` + `ShapeDecoration(appCornerBorder(radius 10)，主题色 0.4 描边、0.15 底色)`（M:31-41）对壁纸版在外面再包一层 `OptimizedFrostedGlass`，sigma 在组件里直读 `SpUtil.getDouble(spCardBlurSigma, defValue: 8)`（W:37、40-42），内层容器不变（W:43-62）。色值两版相同（都是 `primaryColor`）；壁纸版注释写的是 `CyberColors.titleWhite` 文字（W:20），和代码不符，已过时。import 三行（W:4、7-8）。
**② 主题版一侧必须保留**：无。**③ 壁纸版一侧独有**：毛玻璃包装（a21d616）。**④ 与外壳无关的漂移**：没有。
**⑤ 能否做成统一入口**：能——模糊容器和 SP 读取下沉到卡片层/共用毛玻璃入口后，标签组件不再读 SP。缺口层：无。
### 3.12 lib/base/ui/cyber/cyber_background.dart（M 99 行 / W 73 行）
**① 外壳差异形态**：主题版三层：纯黑底 `CyberColors.bg`（M:31）+ 底部 38% 高的青色渐变（M:34-55）+ 可选网格，带 `showGradient` 参数（M:17、23）对壁纸版底色写死 `Colors.transparent`（W:29）、删掉渐变层和 `showGradient`（W:16-21、32-33）。`CyberBackground` 两版都还在用：主题版 35 处、壁纸版 32 处页面写 `isCyber ? CyberBackground(child: scaffold) : scaffold`（如 W:setting_page.dart:280），壁纸版这层实际是透传给壁纸。
**② 主题版一侧必须保留**：黑底 + 底部青光 + `showGradient`（脚本详情页 M:317 传 false、脚本编辑页 M:357 传 true）。
**③ 壁纸版一侧独有**：透明底。**④ 与外壳无关的漂移**：没有。
**⑤ 能否做成统一入口**：能——它本身就是「主题层背景」的候选：壁纸外观透明，其余外观用主题版写法。缺口层：无。
### 3.13 lib/base/ui/cyber/cyber_dialog.dart（M 601 行 / W 615 行）
**① 外壳差异形态**：弹层蒙版模糊 `blurSigma` 25（M:12）对 10（W:14）；`CyberGhostButton` 主题版 `BoxDecoration` + `BorderRadius.circular(12)`（M:144-146）对壁纸版 `ShapeDecoration(appCornerBorder(radius: 12))`（W:146-153）；壁纸版 14 处 `TextStyle` 加 `fontFamily: 'MiSans'`（W:103、163、230 等），主题版本文件没有（主题版靠主题 `textTheme.apply(fontFamily: 'MiSans')`，M:theme.dart:318、478）。`KeyboardAvoidingView` 一段是纯换行（M:57-73 对 W:58-75）。
**② 主题版一侧必须保留**：4 个弹窗结束时释放控制器（M:294-298、442-444、507-509、598-600，df84d79）；确认弹窗限高 0.6 屏 + 超出滚动（M:322、343-344，b489c98）。
**③ 壁纸版一侧独有**：连续曲率按钮、MiSans、模糊降到 10（521c615）。
**④ 与外壳无关的漂移**：两边各有未回流的改动，但整个文件在两版都是死代码：壁纸版全库没有任何文件 import 它；主题版只有 push_setting_page.dart:12、201 用了 `CyberInputDecoration`。`showEditTaskDialog` / `showEditScriptDialog` / `showCyber*Dialog` / `CyberGhostButton` / `CyberDialog.show` 两版都是 0 处引用。
**⑤ 能否做成统一入口**：—（非外壳差异文件）。保留主题版文件供 `CyberInputDecoration` 用；其余死函数清不清另议。
### 3.14 lib/base/ui/glass_text_field.dart（M 107 行 / W 153 行）
**① 外壳差异形态**：主题版是无状态组件：底色 `isDark ? (blurEnabled ? CyberColors.cardBg 0.5 : CyberColors.cardBg) : AppleColors.bgSecondary`，`blurEnabled` 来自 `blurEffectProvider`（M:16、57、70-78），文件头写明「不使用 BackdropFilter，避免高刷新率屏幕 GPU 过载」（M:15）对壁纸版是有状态组件：`OptimizedFrostedGlass(sigma: SpUtil.getDouble(spCardBlurSigma, defValue: 4), …)` 不给底色（W:18、117-124），并加聚焦高亮——聚焦时描边变主题色/青色、宽 1（W:106、111-113），自带 FocusNode 生命周期（W:60-91）。
**② 主题版一侧必须保留**：毛玻璃开关关闭时退成实色（ac09a8f；主题版设置页的「毛玻璃效果」开关仍生效）。
**③ 壁纸版一侧独有**：聚焦高亮（5765cab；主题版本文件从未出现过 `hasFocus`）；毛玻璃壳（a21d616、dec84c1）。
**④ 与外壳无关的漂移**：没有别的。调用点数量差很多：主题版 2 处（dependency_setting_page.dart:437、two_factor_sheet.dart:188），壁纸版 19 处 / 11 个文件（票 02 已记）。
**⑤ 能否做成统一入口**：部分——输入框壳需要一个共用的「毛玻璃输入框」入口并把 SP 读取收进去，两层封装不含输入层。缺口层：壁纸专属设置。
### 3.15 lib/base/ui/selection_follow_text_field.dart（M 1170 行 / W 1210 行）
**① 外壳差异形态**：主题版是裸 `TextField`，`decoration` 原样用调用方传入的（M:44、360-373，注释写「恢复主项目普通输入框视觉」M:355）对壁纸版改成 `ConsumerStatefulWidget` 读 `themeMode`（W:53、368），外包 G2 圆角 14 + 0.5 描边的 `OptimizedFrostedGlass`，sigma 直读 `spCardBlurSigma`（W:382-387），并把 `decoration` 重建为只带 `hintText` 的 `InputDecoration`（W:403-404，调用方传的其它字段被丢掉）。import 增 7 行（W:9-16）。
**② 主题版一侧必须保留**：`decoration` 透传（目前唯一调用方只传了 hintText：M:add_env_page.dart:135，暂无实际损失）。
**③ 壁纸版一侧独有**：毛玻璃壳。**④ 与外壳无关的漂移**：没有。
**⑤ 能否做成统一入口**：部分，同 3.14。缺口层：壁纸专属设置。
### 3.16 lib/base/upload_script_widget.dart（M 370 行 / W 395 行）
**① 外壳差异形态**：两处卡壳：主题版 `OtherPageCard(margin: zero, padding: zero)` 包 `SelectorCard`（M:118）和 `Container(height: 80)`（M:172-174）对壁纸版都是 `GlassCard`（W:118、169-172）；3 处路由 M:225、256、269 `ContainerPageRoute` 对 W:250、281、294 `WallpaperPageRoute`；import 对应增减。
**② 主题版一侧必须保留**：「上传脚本文件」用 `UploadPillButton`（M:183；主题版独有组件 base/ui/upload_pill_button.dart，另在 M:add_config_page.dart:130 使用）。
**③ 壁纸版一侧独有**：同一按钮写成内联的 `GestureDetector` + 图标 + 文字（W:182-225）。**④ 与外壳无关的漂移**：「同一功能两种写法」——添加文件按钮；按 ADR-0003 以主题版为准。
**⑤ 能否做成统一入口**：部分——两处卡壳可由 `AppCard` 覆盖，3 处路由覆盖不到。缺口层：转场路由。
## 4. 三个特别关注点的结论
### 4.1 存储键迁移（ADR-0004）
- 壁纸版独有 9 个键：`spPrimaryTextColor`、`spSecondaryTextColor`（字色），`spBgBlurSigma`、`spCardBlurSigma`、`spCardSolidOpacity`、`spCardSolidColor`（模糊与纯色），`wallpaper_config_v1`（壁纸配置，JSON 字符串，含 `type` / `localPath` 等，W:wallpaper_service.dart:168、W:app_config_backup.dart:141-142），`spGithubLastReleaseTime`、`spGithubLastReleaseNo`（只定义未使用，W:sp_const.dart:45-46）。主题版独有 4 个键：`spCyberPrimaryTextColor`、`spCyberSecondaryTextColor`、`spThemePrimaryTextColor`、`spThemeSecondaryTextColor`（两版 `SpUtil.xxx(键)` 的标识符集合相减得出）。
- 同名但含义或用法不同：`spThemeStyle`（主题版 0–3 四种外观，M:theme.dart:34-37；壁纸版恒为 3，启动时把非 3 的值改写成 3，W:theme.dart:35-36、73-78）；`spThemeFollowSystem`（壁纸版只定义不读写）；`spBlurEffect`（主题版是真实开关，M:blur_effect.dart:14-21；壁纸版只留了定义和 provider，W:blur_effect.dart:15-22，组件里没有读取方）；`spClassicPageTransition`（含义相同，经典模式的实现不同，见 4.2）。没有同名不同类型的键。其余全局键、账号与 WebDAV 键、`agent_*_v1`、`jdck_*` 两版同名同义。

从主题版升级到合并版：

| 主题版的键 | 合并版的键 | 处理 | 理由 |
|---|---|---|---|
| `spCyberPrimary/SecondaryTextColor`、`spThemePrimary/SecondaryTextColor` | 同名 | 不迁移 | 合并版以主题版的键为准（票 01 已定 theme.dart 以主题版为底） |
| 其余全部键；壁纸版的 5 个键主题版没有 | 同名；`spBgBlurSigma`、`spCardBlurSigma`、`spCardSolidOpacity`、`spCardSolidColor`、`wallpaper_config_v1` | 不迁移 | 同名同义同类型；主题版从未写过壁纸键，缺省有兜底（W:wallpaper_background.dart:72-75、136-140） |

从壁纸版升级到合并版：

| 壁纸版的键 | 合并版的键 | 处理 | 理由 |
|---|---|---|---|
| `spPrimaryTextColor` | `spCyberPrimaryTextColor` | 迁移：目标未设（缺失或 -1）时拷贝 | 同编码 int ARGB32、-1 = 未设（W:theme.dart:57 / M:theme.dart:180）；壁纸模式即深色赛博配色 |
| `spSecondaryTextColor` | `spCyberSecondaryTextColor` | 迁移：同上 | W:theme.dart:63 / M:theme.dart:184 |
| `spBgBlurSigma`、`spCardBlurSigma`、`spCardSolidOpacity`、`spCardSolidColor`、`wallpaper_config_v1` | 同名 | 不迁移 | 同名同义，只被壁纸模式代码读取 |
| `spThemeStyle`（已是 3） | `spThemeStyle` | 不改写；合并版不要照搬壁纸版的强制改写 | 单包形态下 3 的含义见第 6 节第 1 条 |
| `spBlurEffect`、`spClassicPageTransition`、`spTextFontWeight`、其余全局键、`agent_*`、`jdck_*`、账号与 WebDAV 键 | 同名 | 不迁移 | 同名同义 |
| `spGithubLastReleaseTime`、`spGithubLastReleaseNo` | — | 不迁移 | 壁纸版自己也不读 |

判断设备原来装的是哪一版：`wallpaper_config_v1` 或 `spBgBlurSigma` / `spCardBlurSigma` / `spPrimaryTextColor` 任一存在即壁纸版来源（与 ADR-0004「以壁纸版配置键是否存在为依据」一致）。两版可以先后覆盖安装，同一份 SP 里两套字色键可能同时存在，谁优先见第 6 节第 2 条。包名与命名空间：两版正式包都是 `com.qlapp.qinglong_app`（W:build.gradle.kts:46、prod 渠道无后缀 W:81-84；ADR-0004 写明包名签名相同），SharedPreferences 文件同名，覆盖安装后两套键共存于一份文件，迁移按「目标键未设才拷贝」做即可，不改变上面的结论；但本仓库的 release 实验包带 `.exp` 后缀（M:build.gradle.kts:58），是独立命名空间，迁移代码在实验包里遇不到旧键。

备份与恢复：
- 格式两版一致、互相认得：`kind = "qinglong_app_config"`、`v = 1`（M:19-20 / W:19-20），字段 `createdAt`、`accounts{history, tokens}`、`settings{键: {t, v}}`（M:159-165 / W:171-173）；壁纸版多 `wallpaper: {path, data}` 或 null（W:174-177）。恢复按键名逐条写回、不做白名单过滤（M:201-209 / W:213-220），不会错位，不认识的键写进去也不生效。
- 主题版备份恢复到合并版：全部键同名，直接生效；文件里本来就没有壁纸。壁纸版备份恢复到合并版：`spPrimary*` 两个字色键恢复后不会被读（除非导入时也做改名映射）；`wallpaper_config_v1` 和 4 个模糊键原样写回；`wallpaper` 里的文件只有壁纸模式的代码会写回磁盘（W:224-235），主题外观下忽略。不会丢键，只有字色不映射就不生效。
- 两版各自独有的逻辑合并时都要留：主题版「导入后清 AI 密钥缓存」（M:211-212），壁纸版「壁纸文件内嵌」（W:134-152、224-235，按包分流）。AI 会话记录入不入备份见第 6 节第 4 条。
### 4.2 路由对照（`base/routes.dart`）
M 列全部是 `ContainerPageRoute`，W 列全部是 `WallpaperPageRoute`；「模糊」= 带 `blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50)`。

| 页面 | M 行 | W 行 | 页面 | M 行 | W 行 |
|---|---|---|---|---|---|
| 首页 HomePage | 75-76 | 76-77，无模糊 | 依赖 DependencyPage | 152-153 | 187-188，无模糊 |
| 登录 LoginPage | 77-78 | 78-79，无模糊 | 脚本详情 ScriptDetailPage | 154-155 | 189-198，模糊 |
| IcloudPage | 84-85 | 85-86，无模糊 | 任务详情 TaskDetailPage | 162-163 | 199-204，模糊 |
| 订阅列表 SubscribePage | 86-87 | 87-88，无模糊 | 订阅详情 SubscribeDetailPage | 166-167 | 205-213，模糊 |
| 仪表盘 DashboardPage | 88-89 | 89-90，无模糊 | 环境变量详情 EnvDetailPage | 173-174 | 214-219，模糊 |
| 任务结果 DashboardTaskResultPage | 90-91 | 91-99，模糊 | 改密码 UpdatePasswordPage | 177-178 | 220-223，无模糊 |
| 设置 SettingPage | 97-98 | 100-101，无模糊 | 关于 AboutPage | 181-182 | 224-227，无模糊 |
| IcloudFilePage | 99-100 | 102-103，无模糊 | 脚本编辑 ScriptEditPage | 183-184 | 228-237，模糊 |
| 新增依赖 AddDependencyPage | 102-103 | 105-110，模糊 | 新增脚本 ScriptAddPage | 192-193 | 239-248，模糊 |
| 新增/编辑环境变量 AddEnvPage | 106-113 | 111-118，无模糊 | 京东助手 JdckPage | 200-201 | 249-250，无模糊 |
| 编辑配置 ConfigEditPage | 115-116 | 120-129，模糊 | AI 助手 AgentPage | 202-204 | 251-264，模糊 |
| 配置详情 ConfigDetailPage | 123-124 | 130-139，模糊 | AI 设置 AgentSettingsPage | 213-214 | 265-276，模糊 |
| 登录日志 LoginLogPage | 131-132 | 140-145，模糊 | 壁纸设置 WallpaperSettingPage | — | 277-280，无模糊 |
| 通知日志 NotifyLogPage | 133-134 | 146-151，模糊 | | | |
| 备份 BackupHubPage | 135-136 | 152-157，模糊 | | | |
| WebDavPage | 137-138 | 158-163，模糊 | | | |
| 任务日志 TaskLogPage | 139-148 | 164-180，模糊（两支） | | | |
| 脚本 ScriptPage | 150-151 | 181-186，模糊 | | | |

- 壁纸版独有两个路由的位置：`wallpaper_setting_page` 进了路由表（常量 W:72，case W:277-280，import W:28），入口是「我的」页的 `pushNamed(Routes.routeWallpaperSetting)`（W:other_page.dart:809）；`blur_settings_page` 没进路由表，是「我的」页「模糊调节」按钮直接 push（W:other_page.dart:816-820，`WallpaperPageRoute(builder: BlurSettingsPage())`）。
- 路由名和参数没有不一致：30 个路由名常量与 `settings.arguments` 的取法两版逐字相同，壁纸版只多一个常量。
- 行为上同一开关两种表现：`spClassicPageTransition` 为 true 时，主题版页面路由在下垫主题底色（M:container_page_route.dart:162-165）、壁纸版垫壁纸层（W:wallpaper_page_route.dart:122-132）；且只有壁纸版 `CardTransitionSource` 在经典模式下不隐藏源卡片（W:78-80，M:62）。容器展开模式下壁纸版路由直接返回 `builder(context)` 不垫底（W:wallpaper_page_route.dart:134），背景全靠根部那一层。
### 4.3 入口初始化对照（`main.dart`）

| 步骤 | M | W |
|---|---|---|
| ensureInitialized、QlDebugLog.init、预编译液态玻璃 shader | M:35-47 | W:38-48（相同） |
| `QlDebugLog.releaseLogging = true`（临时诊断） | M:39 | 无 |
| `SpUtil.getInstance()` 之后 | 直接往下（M:48） | 多 `await WallpaperService.instance.init()`（W:50-51） |
| 注册账号 VM、VIP、openAuth、MCP 恢复、屏幕方向 | M:49-61 | W:52-64（相同） |
| `setEnabledSystemUIMode(edgeToEdge)`（Android） | 无 | W:66-68 |
| `SystemUiOverlayStyle` | runApp 之后、仅 Android、只设状态栏透明（M:111-116） | runApp 之前、状态栏/导航栏/分隔线透明 + 两栏图标恒浅色（W:69-77） |
| `runApp` 及 `MaterialApp.builder` 的 child | M:62；`child ?? Container()`（M:317） | W:78；`Stack[WallpaperBackground, child]`（W:312-316） |

- 根部壁纸层挂在 `MaterialApp.builder` 里、Navigator 之下（W:312-316），全 App 只有一份。壁纸版页面 Scaffold 透明（`backgroundColor: Colors.transparent` 壁纸版 55 处 / 46 个文件，主题版 16 处 / 15 个文件），二级页在容器展开模式下也不垫底，所以「页面背景」完全由这一层负责。
- 原样带进合并版的话，浅色、白、深色三种外观下，要么这一层被主题版页面的实色盖住（白解码一张壁纸，首页这层还是实时模糊，W:wallpaper_background.dart:16-19），要么从壁纸版带过来的透明页面里透出一张恒为深色的壁纸。所以根部这一层必须按外观模式切换：壁纸模式垫 `WallpaperBackground`，其它外观垫主题底色或不垫——这正是「页面不写死背景，由主题层决定」（票 02）的落点，也和 ADR-0002「壁纸是恒为深色的第四种外观」一致。
- 配套要跟着变：`CyberBackground` 在壁纸模式下要透明（3.12）；经典转场下的底色由路由工厂给（3.1）；`WallpaperService.init` 只在壁纸包需要 await，它多一次 `SharedPreferences.getInstance()` 和读配置，放在 `runApp` 之前会增加冷启动时间。
- 系统栏：壁纸版把两栏图标写死成浅色（W:72、75），只有深色外观下可见，合并版浅色/白两种外观要按主题取图标明暗；edgeToEdge（W:66-68）不是壁纸专属，但带进主题包会改变全部页面的 insets 行为，需实测（第 6 节第 3 条）。
## 5. 给「继续或停在双包」判断的证据
两层封装（AppPage / AppCard）覆盖不到的部分：
1. 转场路由：`routes.dart` 的 30 个 case 加路由表外 68 / 69 处直接调用，`CardTransitionSource`、`pushAccountPageFromTitle`、`ContainerTransformRoute` 的底色来源，`upload_script_widget.dart` 的 3 处 push。可做成一个统一入口（路由工厂），前提是页面路由类同时具备主题版的收回续播（M:container_page_route.dart:59-94）和壁纸版的模糊参数与经典转场门控。
2. 根部背景层与 `CyberBackground` 底色：可做成「主题层背景」入口，按外观模式给底色（main.dart、cyber_background.dart）。
3. 输入框壳和标签里直读 `spCardBlurSigma`（W:glass_text_field.dart:117、W:selection_follow_text_field.dart:382、W:tag_chip.dart:37、W:card_transition_source.dart:92）：需要一个共用的毛玻璃容器入口把 SP 读取收进去；两个输入框只能算「部分」。
4. 令牌出口与一次性迁移：字色和模糊键只从 getter 出，改名迁移和「导入备份时映射旧键名」是启动/导入逻辑，不在任何 UI 封装范围内（sp_const.dart、app_config_backup.dart）。
5. 无法封装、只能按包分流或择优合并的纯基础设施：`runApp` 前初始化顺序、系统栏样式、备份文件内容（`wallpaper` 字段、AI 键范围）。

各文件能否做成一个统一入口：路由 4 个文件（routes、card_transition_source、account_page_transition、container_transform_route）能，合成一个路由工厂；主题层背景 2 个（main.dart 的根部层、cyber_background）能；卡片层 4 个（settings_widgets、selector_card、tag_chip、capsule_glow_card）能，其中 tag_chip 的 SP 读取要下沉；令牌出口 2 个（sp_const、app_config_backup）能，但迁移本身不在封装内；main.dart 的初始化与系统栏不能封装，只能按包分流；cyber_dialog 是死代码，不构成缺口。
## 6. 需人工确认的疑点
1. `spThemeStyle = 3` 在单包形态下的含义。问题：主题版的 3 是赛博（黑底 + 底部青光），壁纸版的 3 是壁纸模式，两版的 3 不是同一个外观。选项 A：合并版把 3 当作「赛博 = 壁纸模式」——实现最省，但主题版赛博用户升级后背景会从黑底变成默认渐变壁纸（外观变化）。选项 B：给壁纸模式分配新值，壁纸版升级时把 3 改写成新值——两版用户都保持原样，符合 ADR-0004，代价是多一次迁移和一个外观选项。连带要定：壁纸版「启动时把 `spThemeStyle` 强制改写成 3」（W:theme.dart:73-78）是否保留——保留意味着主题版用户装过壁纸包后原外观选择被永久覆盖。
2. 两套字色键同时存在时谁优先（设备先后装过两版）。选项 A：检测到壁纸配置就以壁纸版的两键为准——壁纸版用户看到的是最后一次设置，但目标键已有的值会被覆盖。选项 B：目标键已设就不覆盖——绝不丢现有设置，但可能读到更早的主题版设置。
3. 系统栏与 edgeToEdge 是否也带进主题包（必须真机回归）。选项 A：两包一致，都走 edgeToEdge 并按主题取图标明暗——符合「新项目都要适配小白条和状态栏沉浸」，但主题版全部页面的 insets 行为会变。选项 B：只在壁纸包启用——主题包零风险，两包行为不一致，且主题版浅色/白外观下状态栏图标明暗仍需单独处理。
4. 备份是否包含 AI 会话记录。选项 A：取壁纸版前缀匹配——换机后会话也恢复，备份变大、带着对话内容。选项 B：取主题版显式清单——只备份配置，会话不随备份走。无论选哪个，都应补上主题版的「导入后清 AI 密钥缓存」（M:211-212）。
5. 迁移只能在覆盖安装上验证，而本仓库 release 实验包带 `.exp` 后缀（M:build.gradle.kts:58），是全新命名空间，遇不到旧键。要验证 ADR-0004，需要一个不带后缀、同签名的测试包，分别在装过主题版和装过壁纸版的设备上覆盖安装——是否打这种包、用哪台设备，由用户决定。
6. （小）主题版 M:main.dart:39 的临时诊断 `QlDebugLog.releaseLogging = true`：保留则 release 继续把错误落盘（注释写的是「定位后移除」），去掉则回归只在 debug 落盘。
