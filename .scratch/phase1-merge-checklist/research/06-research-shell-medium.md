# 外壳差异·中等的 13 个文件：功能点与可封装性

对应票：`issues/06-research-shell-medium.md`。取证日期 2026-12-26，只读两版源码与 git 历史得出，未运行任何构建，未写入本文件以外的任何文件。两个仓库 HEAD：主题版 `61eda81`、壁纸版 `4627e0c`。

记号：`M` = 主题版（`merged/lib/`），`W` = 壁纸版（`wall_ref/lib/`）。`M:subscribe_page.dart:99` 指主题版该文件第 99 行，行号取自当前工作副本。路径均相对 `lib/`。事实表「最近提交」三列未使用。

## 1. 总体印象

13 个文件分三类。3 个列表页（订阅、任务日志、应用）的差别集中在滑动卡和路由；7 个表单 / 详情 / 关于页的差别集中在卡片容器、输入框和个别路由；2 个基础设施组件对外接口一致，差别全在内部外观；字体设置页不是外壳差异，是功能分叉。页面骨架两版几乎同一副样子：主题版写「赛博时透明底色并包 CyberBackground」，壁纸版写「恒透明底色」且 7 个页面仍保留同一句 `isCyber ? CyberBackground(child: scaffold) : scaffold`（壁纸版这是死分支）；壁纸版另有 4 页给 body 包 `GlassPageBackground`。

与外壳无关的漂移量不大，但双向都有，主题版一侧也有必须保留的东西：任务日志搜索忽略大小写、订阅详情删除后返回列表、备份页「处理中」蒙层、配置页 `_nameController.dispose()`，壁纸版都没有；壁纸版一侧是关于页 `mounted` 守卫、改密页 `rawAlias`、任务日志的防抖 / 预取 / 防重入。决定分布：外壳合并 10、两边合并 3，没有可以整文件单取一边的。真正要用户拍板的是字体设置页（主题版两组颜色对壁纸版一组，存储键不同）和任务日志（搜索大小写、防抖）。

封装覆盖：能 1、部分 10、不能 2。两个基础设施组件是组件本身的实现差异，两层封装包不到；其余页面的缺口从前两票的「路由 + 滑动卡」扩到输入框组件（GlassTextField 对裸 TextField，3 页）、圆角连续曲率写法（3 页）和版本专属内容（关于页仓库地址）。壁纸版的 GlassCard、SwipeGlassCard、GlassPageBackground、WallpaperPageRoute、OptimizedFrostedGlass、ColorPickerSheet 主题版全都没有；主题版的 OtherPageCard、ContainerPageRoute、UploadPillButton 壁纸版也都没有。

## 2. 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 风险 |
|---|---|---|---|---|---|
| module/subscribe/subscribe_page.dart | 外壳差异 | 外壳合并 | 背景同构；滑动卡（CapsuleGlowCard + ClipPath + Slidable 对 SwipeGlassCard）；2 处路由 + 转场源模糊参数；色值三目 + MiSans | 部分 | 中：赛博下标题与定时规则行取色两版不同 |
| module/backup/backup_restore_page.dart | 外壳差异 + 主题版独有功能 | 外壳合并 | 背景相同；7 处 OtherPageCard.continuous 对 GlassCard；1 处路由；按钮圆角写法不同 | 部分 | 中：主题版独有的「处理中」蒙层须保留 |
| module/others/task_log/task_log_page.dart | 外壳差异 + 双向功能漂移 | 两边合并 | body 包 GlassPageBackground；滑动卡；路由 | 部分 | 高：搜索大小写、防抖、首帧预取两版行为不同 |
| module/others/text_size_page.dart | 功能分叉 + 外壳差异 | 两边合并 | 底色 bg2Color 对透明；分段控件仅主题版；4 张卡；取色弹层页内私有对共享组件 | 部分 | 高：颜色分组与存储键不同 |
| module/appkey/appkey_page.dart | 外壳差异 | 外壳合并 | 背景同构；滑动卡（壁纸版写死 isCyber: true）；3 处路由 | 部分 | 低：逻辑两版一致 |
| base/ui/glass_segmented_tab.dart | 基础设施外观差异 | 外壳合并 | 毛玻璃开关 + BackdropFilter 对 OptimizedFrostedGlass；配色、边框、滑块参数不同 | 不能 | 中：外观参数双向不同 |
| module/subscribe/subscribe_detail_page.dart | 外壳差异 + 双向漂移 | 两边合并 | body 包 GlassPageBackground；2 处路由；约 150 行仅缩进 | 部分 | 高：详情页删除后是否返回列表两版不同 |
| module/appkey/add_appkey_page.dart | 仅格式 + 外壳差异 | 外壳合并 | body 包 GlassPageBackground；GlassTextField 对 TextField；留白 15 对 16 | 部分 | 低：逻辑一致 |
| module/others/about_page.dart | 外壳差异 + 壁纸版独有修复 + 版本专属内容 | 外壳合并 | 底色三目对透明；OtherPageCard.continuous 对 SettingsCard；1 处路由 | 部分 | 高：更新检测地址是两版各自的仓库，套错版就查错 |
| module/push_setting_page.dart | 外壳差异 + 主题版独有内容 | 外壳合并 | body 包 GlassPageBackground；选择卡 OtherPageCard 对 OptimizedFrostedGlass；GlassTextField 对 TextField | 部分 | 高：「通知设置」小节标题仅主题版有 |
| module/others/update_password_page.dart | 外壳差异 + 壁纸版独有修复 | 外壳合并 | ListView 对 SingleChildScrollView；2 张 OtherPageCard.continuous 对 GlassCard | 能 | 中：rawAlias 修复并入后主题版历史账号的别名变化 |
| base/ui/selector_sheet.dart | 基础设施外观差异 | 外壳合并 | 弹层容器相同；选中行圆点 + 分隔线对无；触发卡 OtherPageCard 对 GlassCard；字色写死 | 不能 | 中：选中行样式、最大高度两版不同 |
| module/config/add_config_page.dart | 外壳差异 + 同一功能两种写法 | 外壳合并 | 上传区 Container 对 GlassCard；UploadPillButton 对页内内联；GlassTextField；3 处路由 | 部分 | 低：逻辑一致 |

「两边合并」= 两边各有与外壳无关、必须保留的功能点或修复；「外壳合并」= 没有漂移，或漂移只有一侧有且量很小。阶段 2 整体取壁纸版写法时，各节 ② 就是需要留下的东西。

## 3. 逐文件要点

### 3.1 module/subscribe/subscribe_page.dart（M 692 行 / W 571 行）
**① 外壳差异形态**
- 骨架同构：底色 `isCyber ? Colors.transparent : null`（M:99）对恒透明（W:96）；外层两版都是 `isCyber ? CyberBackground(child: scaffold) : scaffold`（M:163 / W:166）。进场动画是同一个 `ContentEntrance`（默认 offsetY 14，M:content_entrance.dart:17），壁纸版传 `offsetY: 0` 改成纯淡入（M:148-152 / W:150-151）。
- 滑动卡：主题版按 isCyber 拆成 `_buildCyber` / `_buildNormal` 两个近乎重复的方法（M:267-270、278-395、402-518），都是 `CapsuleGlowCard.continuous` + `ClipPath(appCornerBorder)` + `Slidable` + 5 个 `AppSlideButton`；壁纸版是一个 `SwipeGlassCard(radius: 18)` + 5 个带 `normalColor` 的 `SwipeActionSpec`（W:271-362）。卡片内容主题版多包 `Material > ClipRRect(18) > Container(width: 屏宽)`（M:525-536），壁纸版只剩 `Padding > SizedBox(width: infinity)`（W:378-384）。
- 路由：`ContainerPageRoute`（M:122、656）对 `WallpaperPageRoute(blurSigma: 6, blurTintColor: CyberColors.bg@0.5)`（W:119-124、512-514）；转场源 `CardTransitionSource` 壁纸版多传 `blurSigma` / `blurTintColor`（W:376-377）。
- 色值：标题 `themeColor.titleColor()`（M:574）对 `isCyber ? CyberColors.titleWhite : …`（W:415-421）；定时规则行 `themeColor.descColor()`（M:604）对 `isCyber ? CyberColors.cyan@0.7 : …`（W:452-455）；链接行同理（M:618 / W:470-473）。字体：壁纸版三处写死 `fontFamily: 'MiSans'`（W:423、457、475），主题版不写（全局主题已设，M:theme.dart:318）。
**② 主题版一侧必须保留**
- 非赛博整套：Scaffold 默认底色（M:99）；滑出按钮色（编辑 0xff5D5E70、启用 0xffA356D6、删除 0xffEA4D3E、运行 0xffD25535、日志 0xff606467，M:416-510；壁纸版以 `normalColor` 留着，W:285、298、312、342、354）。赛博下三处文字色仍走 themeProvider（M:574、604、618），跟随用户自定义字色，壁纸版写死常量。
**③ 壁纸版一侧独有**：没有与外壳无关的功能。`_delSubscribe` 在赛博下重复一份确认弹窗分支后 `return`（W:523-543），后面的旧分支是死代码，逻辑与 M:664-681 等价。
**④ 与外壳无关的漂移**：没有。「两个方法对一个组件」「isCyber 三目对 normalColor」是同一功能两种写法。
**⑤ 能否被统一封装覆盖**：部分。背景能覆盖；缺滑动卡、转场路由、色值出口、字体字重、其它（进场动画 offsetY）。

### 3.2 module/backup/backup_restore_page.dart（M 1203 行 / W 1175 行）
**① 外壳差异形态**
- 骨架两版相同：Scaffold 恒透明（M:82 / W:82），外层 `isCyber ? CyberBackground(child: scaffold) : scaffold`（M:200 / W:189）。
- 卡片 7 处 `OtherPageCard.continuous` 对 `GlassCard`（M:140、206、246、288、335、466、531 / W:139、195、245、288、335、458、521）；路由 1 处（M:430 / W:422）；两个按钮的圆角 `BoxDecoration(borderRadius: BorderRadius.circular(radiusButton))` 对 `ShapeDecoration(shape: appCornerBorder(radius: radiusButton))`（M:445-447、970-972 / W:437-439、950-952）。
- 纯格式约 370 行（估算）、无语义：文件选择弹层整段缩进少两级（M:1042-1200 / W:1021-1170）、`onReceiveProgress` 等换行（M:589-593、705-709）、十余处 `color:` 三目换行（M:794-1009）。`catch (_) {}` 对 `catch (e) { /* ignore */ }`（M:276、366、416、1200 / W:264、354、406、1170）语义相同。
**② 主题版一侧必须保留**
- 「处理中」蒙层：`_processing` 时叠 `Positioned.fill > AbsorbPointer > LoadingWidget(primaryColor, 30)` 挡住整页触摸（M:186-196，import M:19），由 233f95f（2026-11-01）引入。壁纸版从未有过（W 该文件 `LoadingWidget(` 的 pickaxe 无命中），处理期间只有按钮置灰（两版相同，M:439-442）。
**③ 壁纸版一侧独有**：没有。
**④ 与外壳无关的漂移**：只有 ②，方向 M → W 缺。
**⑤ 能否被统一封装覆盖**：部分。背景和卡片能覆盖；缺转场路由、其它（按钮圆角的连续曲率写法）。

### 3.3 module/others/task_log/task_log_page.dart（M 583 行 / W 503 行）
**① 外壳差异形态**
- 底色 `isCyber ? Colors.transparent : null`（M:99）对恒透明（W:130），壁纸版 body 多包 `GlassPageBackground`（W:149）；外层包法相同（M:377 / W:276）。
- 滑动卡：主题版按「赛博 / 非赛博 × 文件夹 / 文件」写了四支（赛博 `CapsuleGlowCard.continuous + CyberSlidable`，M:147-184、241-296；非赛博 `CapsuleGlowCard.continuous + ClipPath + Slidable + AppSlideButton`，M:186-239、298-367）；壁纸版两支 `SwipeGlassCard(radius: 18)` + `SwipeActionSpec`（W:176-265）。
- 路由：`ContainerPageRoute`（M:274、345 是同一入口的赛博 / 非赛博两支，M:525）对 `WallpaperPageRoute(blurSigma: 6, …)`（W:241-245、441-443）。
**② 主题版一侧必须保留**
- 搜索忽略大小写：`item.name?.toLowerCase().contains(searchText.text.toLowerCase())`（M:138-141，476f516 2026-10-26）；壁纸版是 `item.name?.contains(searchText.text)`，区分大小写（W:169-171，a45aa8f 2026-10-25）。
**③ 壁纸版一侧独有**
- 搜索输入 300ms 防抖（W:54、77-82，dispose 取消 W:458）；首帧后提前 `loadData()` 与路由动画并行（W:83-89）；`loadData` 加 `_loading` 防重入（W:279-283、293、337）。
- 6 处 `QlDebugLog.write` 诊断日志（W:72-75、110-123、284-286、313-316、329-332、466；import W:25）。壁纸版 `QlDebugLog.releaseLogging = true`（W:utils/ql_debug_log.dart:17，注释写「临时诊断」），主题版是 false（M:utils/ql_debug_log.dart:17）。
**④ 与外壳无关的漂移**：双向。M → W 缺：大小写；W → M 缺：防抖、预取、防重入、日志。
**⑤ 能否被统一封装覆盖**：部分。背景（含 GlassPageBackground）能覆盖；缺滑动卡、转场路由。

### 3.4 module/others/text_size_page.dart（M 669 行 / W 414 行）
**① 外壳差异形态**
- 底色 `theme.themeColor.bg2Color()`（M:160）对恒透明（W:116）；两版都不包 CyberBackground，壁纸版也没包 GlassPageBackground。卡片 4 处 `OtherPageCard.continuous` 对 `GlassCard`（M:208、278、330、377 / W:154、224、276、323）。
- 取色弹层：主题版页内私有 `_ColorPickerSheet`（`OtherPageCard.continuous` + 弹层安全区 + 标题字重跟全局，M:476-626，调用 M:137-150）；壁纸版用共享组件 `ColorPickerSheet` 并多传 `title` / `subtitle`（W:91-104；该文件仅壁纸版有）。两边色盘都是 `HslColorPicker`（M:556 / W:color_picker_sheet.dart:145）。
- 色值：主题版分隔线和边框走 `theme.themeColor.settingBordorColor()`（M:406-408、455），壁纸版写死 `Color(0x33FFFFFF)`（W:352、398）。
**② 主题版一侧必须保留**
- 「浅色 / 深色」两组字体颜色独立设置：分段控件 `GlassSegmentedTab`（M:27-28、37-47、51-59、201-204，import M:9），读写按组走 `setThemePrimaryTextColor` / `setCyberPrimaryTextColor`（M:89-107；键 `spThemePrimaryTextColor` / `spCyberPrimaryTextColor`，M:theme.dart:174-200），预览默认色与卡片标题按组变（M:71-87、132-135、386）。来自 79be444（2026-08-15），壁纸版从未有过（W 该文件 `GlassSegmentedTab(` 的 pickaxe 无命中）。
**③ 壁纸版一侧独有**：单组颜色，键 `spPrimaryTextColor` / `spSecondaryTextColor`（W:41-59；W:sp_const.dart:29-30）；共享取色组件在壁纸版有 2 个使用方（本页、blur_settings_page.dart）。
**④ 与外壳无关的漂移**
- 是功能分叉：主题版两组包含壁纸版一组，但存储键不同。主题版全库没有 `spPrimaryTextColor`（M:sp_const.dart 无此常量），壁纸版用户存过的自定义颜色不会被主题版代码读到。
- 「页内私有取色弹层对共享组件」是同一功能两种写法。重置逻辑两版相同（M:110-119 / W:62-70）。
**⑤ 能否被统一封装覆盖**：部分。背景和卡片能覆盖；缺页面内容随外观模式变化（分段控件）、色值出口、弹层蒙版（取色弹层）、其它（取色器页内私有对共享组件）。

### 3.5 module/appkey/appkey_page.dart（M 415 行 / W 432 行）
**① 外壳差异形态**
- 底色三目对恒透明（M:84 / W:81），包法相同（M:144 / W:145）；进场动画同 3.1（M:128-132 / W:128-133）。
- 滑动卡：主题版单路径 `CapsuleGlowCard.continuous(isCyber:)` + `ClipPath(appCornerBorder(radius: AppleColors.radiusCard))` + `Slidable` + 3 个 `AppSlideButton`，按钮色 isCyber 三目（M:273-361）；壁纸版 `SwipeGlassCard(isCyber: true, margin: 16, radius: 18)` + 3 个 `SwipeActionSpec`，只有赛博色（W:226-289）。路由 3 处：`ContainerPageRoute`（M:104、232、324）对 `WallpaperPageRoute(blurSigma: 6, …)`（W:101-103、240、296-298）。
**② 主题版一侧必须保留**：非赛博分支，即默认底色（M:84）、滑出按钮色（编辑 M:291-293、删除 M:345-347）、圆角 `AppleColors.radiusCard`（M:229、279）。
**③ 壁纸版一侧独有**：没有与外壳无关的功能。`_del` / `_reset` 各在赛博下重复一份分支后 `return`（W:348-368、388-408），后面的旧分支是死代码。
**④ 与外壳无关的漂移**：没有。文字样式两版都跟 `textWeightProvider` 与 `themeColor.titleColor()`（M:246-251 / W:325-331）。
**⑤ 能否被统一封装覆盖**：部分。背景能覆盖；缺滑动卡、转场路由、其它（进场动画 offsetY）。

### 3.6 base/ui/glass_segmented_tab.dart（M 866 行 / W 859 行，基础设施）
**① 外壳差异形态**
- 对外接口一致：`GlassSegmentedTab({key, required tabs, required tabController, editMode = false, travelListenable})`（M:37-53 / W:33-49）。私有 `_LiquidTabBarSlider` 不一致：主题版多 `blurEnabled`（M:158、173）；`travelListenable` 主题版必填（M:163）、壁纸版可选（W:151）；主题版 `shouldRebuild` 多比较一项 `travelListenable`（M:865 / W:857）。
- 大胶囊底：主题版读「毛玻璃开关」`blurEffectProvider`，开时 `ClipRRect > BackdropFilter(sigma 10)` + 底色 alpha 0.45，关时纯色（M:11、16、75-76、693-696、774-786）；壁纸版恒 `OptimizedFrostedGlass(sigma: 0, forceOpaqueSolid: true)`（W:10、709-712）。
- 配色：主题版底色 `isCyber ? CyberColors.surfaceRaised : 白`、1px 边框、滑块 0x2EAEAEB2 无边无光、选中 `primaryColor`、未选中 `isCyber ? CyberColors.hintGray : 0xB33C3C43`（M:79-99）；壁纸版底色透明、0.5px `CyberColors.borderGlow` 边框、滑块 `isCyber ? 透明 : 0xFFE5E5E5` 渐变加内发光、选中 `isCyber ? CyberColors.cyan : primaryColor`、未选中 `themeColor.title2Color()`（W:73-90、114）。
- 其它：主题版非赛博给大胶囊加投影（M:789-801），壁纸版没有；滑块上下留白 2 对 3.5（M:713 / W:728）。纯格式约 45 行，无语义（M:208、297-301、319-321、361-382、426-429、459-483、571-576、635-667）。
**② 主题版一侧必须保留**：毛玻璃开关与 BackdropFilter 路径、非赛博配色与投影（上行号）。`blur_effect.dart` 只在主题版被引用（M 4 个文件 / W 0 个）。
**③ 壁纸版一侧独有**：壁纸配色与 `OptimizedFrostedGlass` 外壳（上行号）；该组件只在壁纸版有（W 11 个文件引用）。
**④ 与外壳无关的漂移**：没有，全部是外观差异。
**⑤ 能否被统一封装覆盖**：不能。它是基础设施组件本身，两层封装包不到内部；缺基础设施组件本身的实现差异、色值出口。
- 被谁 import：主题版 6 个文件（task_page、env_page、dashboard_page、dependency_page、cron_triggers_page、text_size_page）；壁纸版 5 个（同上，少 text_size_page）。

### 3.7 module/subscribe/subscribe_detail_page.dart（M 544 行 / W 539 行）
**① 外壳差异形态**
- 两版都没写 Scaffold 底色；壁纸版给 body 包 `GlassPageBackground`（W:134），body 整段因此多一级缩进（M:139-285 / W:136-282，约 150 行，无语义）。
- 路由 2 处：`ContainerPageRoute`（M:93、339）对 `WallpaperPageRoute`（W:86-88 带模糊参数、334）。import 顺序差异无语义。
**② 主题版一侧必须保留**
- 详情页删除成功后返回上一页：`if (!context1.mounted) return; Navigator.of(context1).pop();`（M:305-306，233f95f 2026-11-01）。壁纸版在 1f33488 把旧弹窗迁到 `showConfirmDialog` 时把这行丢了（该提交 diff 里有 `-                  Navigator.of(context1).pop();`，没补回，现为 W:293-301），视图模型也不 pop（W:subscribe_viewmodel.dart:90-101）。结果壁纸版删完留在详情页。
**③ 壁纸版一侧独有**：清掉了两个从未使用的 `TextEditingController` 及其 `dispose`（M:31、34、39-44；W 无）。
**④ 与外壳无关的漂移**：双向但不对等。M → W 缺「删除后返回」；W → M 缺的只是死代码清理。
**⑤ 能否被统一封装覆盖**：部分。背景（GlassPageBackground）能覆盖；缺转场路由。

### 3.8 module/appkey/add_appkey_page.dart（M 348 行 / W 378 行）
**① 外壳差异形态**
- 壁纸版 body 多包 `GlassPageBackground`（W:141；M:133 只有 KeyboardAvoidingView）；左右留白 15 对 16（M:142、163 / W:150、175）。
- 输入框 2 处：裸 `TextField(contextMenuBuilder: copyableEditableTextMenu, …)`（M:150-158、199-207）对 `GlassTextField`（W:165-169、225-235）。其余约 280 行（估算）是缩进和 dart format，无语义。
**② 主题版一侧必须保留**：没有与外壳无关的内容。长按菜单两版都有，壁纸版内置在 GlassTextField 里（W:glass_text_field.dart:127）。
**③ 壁纸版一侧独有**：没有。自定义权限输入框写 `maxLines: 1, minLines: 1`（W:231-232），主题版靠 TextField 默认值；`onEditingComplete`（W:229）对 `onSubmitted`（M:203）效果相同。
**④ 与外壳无关的漂移**：没有。
**⑤ 能否被统一封装覆盖**：部分。背景能覆盖；缺其它（输入框组件）。

### 3.9 module/others/about_page.dart（M 714 行 / W 712 行）
**① 外壳差异形态**
- 底色 `isCyber ? transparent : themeColor.bg2Color()`（M:73-76）对恒透明（W:75）；包法相同（M:467 / W:465）。
- 卡片 3 处 `OtherPageCard.continuous` 对 `SettingsCard`（M:116、232、264 / W:115、230、262）；行圆角 `borderRadius: BorderRadius.only(…)` 对 `customBorder: appCornerBorder(borderRadius: …)`（M:122、179、271、331、398 / W:121、177、269、329、396）。
- 路由 1 处（面板升级页 M:694 / W:517）。字重两版都跟全局（M:99 / W:50-51、61-62、98）。纯格式约 70 行，无语义。
**② 主题版一侧必须保留**
- 版本专属内容。不算外壳，但套错就是事故，须用 `kWallpaperEdition` 分开：介绍文案「三主题 + 液态玻璃」对「全局可更换壁纸」（M:241 / W:239）；仓库地址 3 处 `qinglong_app_glass` 对 `qinglong_app_glass_Wallpaper`（M:279、511、530 / W:279、553、572）；安装包文件名注释（M:574 / W:619）。
**③ 壁纸版一侧独有**：`checkGithubUpdate` 网络请求后补了 `if (!context.mounted) return;`（W:582，M 无）。
**④ 与外壳无关的漂移**：只有 ③，W → M 缺。其余是注释措辞和格式。
**⑤ 能否被统一封装覆盖**：部分。背景和卡片能覆盖；缺转场路由、其它（版本专属内容）。

### 3.10 module/push_setting_page.dart（M 809 行 / W 803 行）
**① 外壳差异形态**
- 底色三目对恒透明（M:70 / W:73），包法相同（M:243 / W:237）；壁纸版 body 多包 `GlassPageBackground`（W:85）。
- 通知方式选择卡：`OtherPageCard.continuous(margin: zero, padding: zero) > SelectorCard`（M:112-115）对 `OptimizedFrostedGlass(sigma: 取 SP spCardBlurSigma，默认 4) > Container(ShapeDecoration + appCornerBorder(radius 18, side CyberColors.cardStroke)) > SelectorCard`（W:104-121）。
- 输入框：裸 `TextField`，decoration 用 isCyber 三目（赛博 `CyberInputDecoration.standard`，M:193-208）对 `GlassTextField(style: 14 + isCyber ? CyberColors.titleWhite : null + MiSans)`（W:200-210）。
**② 主题版一侧必须保留**：「通知设置」小节标题（M:98-109，14px、`themeColor.titleColor()`）。初始提交就有（648c259），壁纸版从 a45aa8f（2026-10-25）起没有（W:100 直接接选择卡）。
**③ 壁纸版一侧独有**：选择卡模糊度读「卡片模糊值」设置 `spCardBlurSigma`（W:105-107）。该键只在壁纸版有（W 19 个文件 / M 0 个），属壁纸专属。
**④ 与外壳无关的漂移**：只有 ②，M → W 缺。a45aa8f 是有意删掉还是顺手删掉，未查清（大型重构提交，没有逐行说明）。说明文字与选项 chip 两版相同。
**⑤ 能否被统一封装覆盖**：部分。背景和卡片能覆盖；缺色值出口、其它（输入框组件；页面内容随外观模式变化的小节标题）。

### 3.11 module/others/update_password_page.dart（M 313 行 / W 318 行）
**① 外壳差异形态**
- 底色三目对恒透明（M:56 / W:55），包法相同（M:126 / W:123）。
- 滚动容器：`KeyboardAvoidingView > ListView(keyboardDismissBehavior: onDrag, padding: 顶 spaceMd / 底 安全区+30)`（M:70-77）对 `KeyboardAvoidingView > SingleChildScrollView(primary) > Column`（W:68-73）。
- 卡片 2 处 `OtherPageCard.continuous(padding)` 对 `GlassCard(margin) + Padding`（M:78-79、213 / W:72-77、256-260），壁纸版两步验证卡上下各多 15 留白（W:264、297）。
**② 主题版一侧必须保留**：拖动列表收起键盘、底部安全区留白（M:72-76，4fc6771 2026-12-04）。壁纸版没有。
**③ 壁纸版一侧独有**：改密成功后保存历史账号用 `rawAlias`（W:163，bc2c24d 2026-07-31）；主题版仍是 `alias`（M:289），会把 host 当别名存进历史账号。同页 `_exitToLogin` 两版都已是 rawAlias（M:196 / W:240）。
**④ 与外壳无关的漂移**：只有 ③，W → M 缺。`submit` / `commitReal` 只是位置搬动（M:253-299 / W:126-172）。
**⑤ 能否被统一封装覆盖**：能。背景与两张卡片都在两层之内；滚动容器属页面内容，合并时手工保留 ②。

### 3.12 base/ui/selector_sheet.dart（M 330 行 / W 251 行，基础设施）
**① 外壳差异形态**
- 对外接口完全一致：`SelectorOption<T>({required value, required label, subtitle})`（M:29-39 / W:25-35）、`showSelectorSheet<T>({required context, title, options, selectedValue, onSelected})`（M:45-51 / W:41-47）、`SelectorFieldCard({key, required hintText, currentValue, emptyHint, onTap})`（M:277-289 / W:196-208）。
- 弹层容器相同：`SpringSheetBody > GlowSheetContainer(isCyber:)`（M:79-81 / W:62-64）。差别在行：主题版抽成 `_SelectorRow`，行首单选圆点加行间分隔线（M:161-270；圆点 M:203-218、分隔线 M:267）；壁纸版内联 `GestureDetector > Container`，无圆点无分隔线（W:117-179）。
- 色值：主题版走 themeProvider（`titleColor()` / `descColor()` / 非赛博 `primaryColor`，M:53-74）；壁纸版写死 `isCyber ? CyberColors.titleWhite : AppleColors.textPrimary`、强调色 `isCyber ? CyberColors.cyan : AppleColors.accent`（W:51-57、87、149、158），拖动条写死 `DragHandle(isCyber: true)`（W:68；M:85 跟随）。
- 字体与尺寸：壁纸版四处写死 MiSans（W:88、150、164、237）；列表最大高度 0.5 对 0.55（M:126 / W:108）；行内边距 12 对 14（M:198 / W:128）；标题栏 10 对 12（M:90 / W:71）。触发卡 `OtherPageCard` 对 `GlassCard`（M:300 / W:220）。
**② 主题版一侧必须保留**：圆点加分隔线的行样式、themeProvider 取色、非赛博分支。
**③ 壁纸版一侧独有**：触发卡显示值的字重跟随全局（W:214、232）；主题版的显示值没设字重。
**④ 与外壳无关的漂移**：只有 ③ 一条小项，W → M 缺。
**⑤ 能否被统一封装覆盖**：不能。基础设施组件本身；缺基础设施组件本身的实现差异、色值出口、字体字重。
- 被谁 import：两版都是 2 个文件（agent/agent_settings_page.dart、module/others/dependencies/add_dependency_page.dart）。

### 3.13 module/config/add_config_page.dart（M 341 行 / W 395 行）
**① 外壳差异形态**
- 骨架相同：两版都没写 Scaffold 底色，都是 `KeyboardAvoidingView > SingleChildScrollView`（M:67-68 / W:68），壁纸版没包 GlassPageBackground。
- 上传区：`Container(height: 80, alignment: centerLeft)`（M:102-109）对 `GlassCard(padding) > SizedBox(width: infinity)`（W:118-126）；已上传态壁纸版去掉了 `height: 80`（M:260）。
- 上传按钮：主题版用共享组件 `UploadPillButton`（M:130-147；`base/ui/upload_pill_button.dart` 只在主题版有，2 个使用方）；壁纸版页内内联 `GestureDetector > SizedBox(80) > Row(图标 + 文字)`（W:150-196）。
- 输入框裸 `TextField`（M:84-90）对 `GlassTextField`（W:93-96）；路由 3 处（M:203、233、246 / W:248、280、292）。壁纸版约 90 行是未格式化写法，无语义。
**② 主题版一侧必须保留**：`dispose` 里的 `_nameController.dispose()`（M:45，df84d79 2026-07-31）。壁纸版从未有（pickaxe 无命中）。
**③ 壁纸版一侧独有**：没有与外壳无关的内容。
**④ 与外壳无关的漂移**：只有 ②，M → W 缺。上传按钮是同一功能两种写法（共享组件对内联），按规则取主题版。
**⑤ 能否被统一封装覆盖**：部分。背景与上传区卡片能覆盖；缺转场路由、其它（输入框组件；上传按钮组件只在主题版有）。

## 4. 给「继续或停在双包」判断的证据

**外壳形态分布（按这 13 个文件）**

| 所在层 | 涉及文件数 | 两版写法 |
|---|---|---|
| 页面骨架（Scaffold 底色、body 背景） | 10 / 11 页（配置页无差异） | 底色 `isCyber ? transparent : null` 对恒透明（备份页两版同为透明）；壁纸版 4 页 body 包 GlassPageBackground；字体设置页主题版用 bg2Color，两版都不包 CyberBackground |
| 卡片容器 | 9 / 11 页 | `OtherPageCard.continuous` / `SettingsCard` 对 `GlassCard`；其中滑动卡 3 页：CapsuleGlowCard + ClipPath + Slidable/AppSlideButton 对 SwipeGlassCard + SwipeActionSpec |
| 转场路由 | 7 / 11 页，14 处路由 + 1 处转场源 | `ContainerPageRoute` 对 `WallpaperPageRoute(blurSigma: 6, blurTintColor)` |
| 输入框组件 | 3 / 11 页 | 裸 `TextField(contextMenuBuilder: …)` 对 `GlassTextField`（长按菜单内置） |
| 色值取法 | 6 / 13 | 主题版走 themeProvider；壁纸版在赛博下写死 CyberColors、AppleColors 或 0x33FFFFFF |
| 字体字重 | 3 / 13 | 字重两版都跟全局；壁纸版多写死 `fontFamily: 'MiSans'` |
| 弹层蒙版 | 1 / 13 | 取色弹层容器（页内私有对共享组件）；其余弹层容器两版相同 |
| 页面内容随外观模式变化 | 2 / 13 | 字体设置页分段控件；通知设置页小节标题 |
| 基础设施组件本身 | 2 / 13 | 对外接口一致，内部外观实现不同 |
| 其它 | 6 / 13 | 进场动画 offsetY（2 页）、圆角连续曲率写法（3 页）、滚动容器（1 页）、版本专属内容（1 页） |

**两层封装覆盖不到的部分**
1. 转场路由：7 页 14 处，加订阅页转场源的模糊参数。壁纸版路由带 `blurSigma` / `blurTintColor`，不是换类名就行。
2. 滑动卡：订阅页、任务日志页、应用页。SwipeGlassCard 把容器和滑出操作合一；主题版是容器与 Slidable 分写，并按 isCyber 分成两到四支。
3. 输入框组件：新增应用、通知设置、配置页。
4. 色值出口（6 个文件，主题版要跟随自定义字色和主题色）与字体字重（壁纸版显式 MiSans 的 3 个文件）。
5. 页面内容随外观模式变化：字体设置页分段控件、通知设置页小节标题；关于页的版本专属内容要用 `kWallpaperEdition` 分开。
6. 基础设施组件本身：glass_segmented_tab、selector_sheet。
7. 其它：进场动画 `offsetY: 0`（订阅页、应用页）；圆角写法 `BoxDecoration` 对 `ShapeDecoration(appCornerBorder)`（备份页、关于页、通知设置页）；改密页滚动容器。

**其它与判断相关的事实**
- 两个基础设施文件对外接口完全一致，可以各做成一个组件，差别只在内部实现，按外观模式分支即可。
- 阶段 2「整体取壁纸版写法」会直接带走的版本专属内容：关于页 3 处仓库地址、1 处文案（见 3.9 ②）。主题版若不拆开，会去壁纸版仓库检查更新。
- 壁纸版任务日志页的诊断日志配着 `QlDebugLog.releaseLogging = true`（W:utils/ql_debug_log.dart:17，注释写「临时诊断」），主题版是 false；壁纸版「卡片模糊值」键 `spCardBlurSigma` 被 19 个文件引用，通知设置页只是其中之一，属于存储键迁移那件事的范围。

## 5. 需人工确认的疑点

1. **字体设置页怎么合。** 主题版是「浅色 / 深色」两组颜色加页内私有取色弹层，壁纸版是单组加共享 `ColorPickerSheet`，存储键不同（3.4）。选项 A：以主题版为底，壁纸版只叠加外观，逻辑最全，但壁纸版用户已存的自定义颜色要做一次键迁移（`spPrimaryTextColor` → `spCyberPrimaryTextColor`）。选项 B：两组逻辑取主题版，取色弹层换成共享 `ColorPickerSheet`，少一份重复代码，但多改一处、多一轮回归。两个选项都要顺带定：壁纸版下显示「浅色 / 深色」分段（浅色在它那是死分支），还是隐藏分段、固定深色组。
2. **任务日志页的搜索行为。** 主题版忽略大小写、无防抖；壁纸版区分大小写、300ms 防抖加首屏预取加防重入（3.3）。选项 A：过滤取主题版，防抖 / 预取 / 防重入取壁纸版，主题版输入后延迟 300ms 才刷新，两版搜索命中都变多。选项 B：整页逻辑取主题版，壁纸版失去防抖、预取、防重入，首屏变慢。
3. **订阅详情页删除后是否返回列表。** 主题版返回，壁纸版留在详情页，是迁移弹窗时丢的（3.7）。补回则壁纸版行为变化，不补则主题版丢功能。建议补回，请确认。
4. **通知设置页的「通知设置」小节标题。** 主题版有，壁纸版没有（3.10）。保留则壁纸版多一行标题；不保留则主题版少一行标题。难分高下时以主题版为准，但壁纸版是有意还是顺手删掉未查清。
5. **订阅页赛博下的取色。** 主题版走 themeProvider、跟随自定义字色，壁纸版写死 titleWhite 和青色 70%（3.1）。走 themeProvider 则壁纸版设过自定义字色的用户会看到标题变色；保持写死则需用 `kWallpaperEdition` 分开。
6. **改密页滚动容器。** 主题版 ListView 带拖动收起键盘和底部安全区留白，壁纸版没有（3.11）。保留主题版行为则壁纸版随之变化，请确认。
7. **任务日志页的诊断日志。** 不带入，还是带入 6 处调用但 `releaseLogging` 保持主题版的 false。
