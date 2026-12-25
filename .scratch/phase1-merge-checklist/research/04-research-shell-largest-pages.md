# 外壳差异最大的 4 个页面：功能点与可封装性调研

## 总体印象

这 4 个页面贡献了 3953 行双版差异，全部以「外壳差异」为主干并夹杂少量功能漂移，但页面底层骨架（`Scaffold`、`NestedScrollView`、`GlassSegmentedTab`、`SpringDepthPageTrack`）在两版高度一致，并未发生架构级分叉。真正拉开代码量的是三层叠加：卡片容器（`OtherPageCard`/`CapsuleGlowCard` vs `GlassCard`/`GlassListItemCard`/`SwipeGlassCard`）、路由与容器转场（`ContainerPageRoute` vs `WallpaperPageRoute`/`ContainerTransformRoute` 携带 `WallpaperBackground` 与路由级 `blurSigma`），以及壁纸版为毛玻璃性能引入的 `ContentEntrance` 与缓存策略。功能面上，壁纸版在 `login_page`、`other_page`、`dependency_page` 沉淀了多项未回流主题版的修复与体验优化，而主题版则保留了非赛博四套外观的自定义字体色/字重与单实例 AI 隔离。4 个页面在「页面骨架 + 卡片」两层封装下均评为「部分」可覆盖——主要缺口不在骨架或卡片本身，而在统一的第三层「路由与容器转场」及外观专属入口。

## 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 风险 |
| --- | --- | --- | --- | --- | --- |
| `lib/module/others/other_page.dart` | 外壳差异 | 外壳合并 | 骨架拆分 + `OtherPageCard`/`GlassCard` + 顶卡转场 + 10 处页面路由 | 部分 | 高 |
| `lib/module/others/dependencies/dependency_page.dart` | 外壳差异 | 外壳合并 | 透明骨架 + `ContentEntrance` + `CapsuleGlowCard`/`GlassListItemCard` + 侧滑/转场嵌套 + 路由 | 部分 | 中 |
| `lib/module/login/login_page.dart` | 外壳差异 | 外壳合并 | 透明骨架 + 表单/历史卡片 + 3 处 `ContainerTransformRoute(WallpaperBackground)` + 路由 | 部分 | 高 |
| `lib/module/task/task_page.dart` | 外壳差异 | 外壳合并 | 同构骨架 + `CapsuleGlowCard+双分支侧滑`/`SwipeGlassCard` + 6 处页面路由 | 部分 | 中 |

## 逐文件要点

### 1. `lib/module/others/other_page.dart`（「我的」页，M 1257 行 / W 1030 行，diff 1619 行）

1. **外壳差异形态**
   - 并非仅换背景与卡片，而是骨架拆分、卡片容器、顶卡转场与二级页路由四层同时分叉。
   - 骨架：M 把 5 张卡片全内联在 `build()` 并包 `CyberBackground`（`M:other_page.dart:207-768`）；W 拆成 7 个 `_build*` 方法且 `Scaffold` 恒透明，复用 `W:main.dart:314` 全局 `WallpaperBackground`（`W:other_page.dart:167-229`）。
   - 卡片与路由：M 用 `OtherPageCard.continuous`（封装 `CapsuleGlowCard`）、顶卡包 `CardTransitionSource`、其余入口用 `ContainerPageRoute`（`M:other_page.dart:239-745`）；W 用 `GlassCard(sigma: 10)`、顶卡手写 `_openAccountPageFromHeader()` 走 `ContainerTransformRoute(background: WallpaperBackground)`、其余入口用 `WallpaperPageRoute` 且「扫描依赖」单传 `blurSigma: 6`（`W:other_page.dart:231-295,598-603`）。
2. **主题版独有功能点或修复（阶段 2 须在开关下保留）**
   - 单实例模式下隐藏「AI 助手」入口，配合按账号槽位隔离策略（`M:other_page.dart:486-498`）；W 无条件展示（`W:other_page.dart:623-633`）。
   - 顶卡用户名与「APP功能介绍」标题跟随全局四档字重 `textWeightProvider`，且顶卡主/次文字接入非赛博与赛博自定义字体色（`M:other_page.dart:297,1118-1142`）；W 硬编码 `FontWeight.w600` 与 `CyberColors.descColor`（`W:other_page.dart:175-176,361,480`）。
   - 卡片标题在非赛博模式用 17px、赛博用 16px（`M:other_page.dart:299,331,436,528,618`）；`move2Top()` 保留 200ms 线性滚动动画（`M:other_page.dart:129-140`），W 丢失 `duration`/`curve` 参数（`W:other_page.dart:108-112`）。
   - 「基础功能」不含壁纸/模糊入口，且「IP 与代理」排在「修改密码」之前（`M:other_page.dart:626-745`）。
3. **壁纸版独有功能点或修复**
   - `_editAlias()` 用 `userInfo.rawAlias ?? ""` 替代 `userInfo.alias`（避免未设别名时输入框回填 host），且 `historyAccounts` 无匹配 host 时新建 `UserInfoBean` 持久化（`W:other_page.dart:119-161` vs `M:other_page.dart:158-198`）。
   - 顶卡网络头像加 `cacheWidth: 120, cacheHeight: 120` 降采样解码降内存（`W:other_page.dart:323-324` vs `M:other_page.dart:1060-1065`）。
   - `基础功能` 增加壁纸模式专属入口「壁纸设置」「模糊调节」（`W:other_page.dart:806-820`）；`build()` 顶部缓存主题色字段供转场回调和按钮复用，规避回调内 `ref.watch`（`W:other_page.dart:90-94,170-183`）；`delLogsByExperiedDate()` 清除调试 `debugPrint`（`W:other_page.dart:958-980`）。
4. **与外壳无关的漂移**
   - `rawAlias` 修复与历史账号新建兜底仅存在于 W（`W:other_page.dart:120-161`）。
   - `feature_grid.dart` 两版完全一致，但 W 在「账号设置/第三方功能」退回单行 `Row(spaceEvenly)`（`W:other_page.dart:513` vs `M:other_page.dart:339`），超 4 项存在溢出风险。
   - W 在 `_delLog` 上方残留错位文档注释「基础功能 4 列网格行」（`W:other_page.dart:837-839`）；M 残留 5 处 `debugPrint`（`M:other_page.dart:946-976`）。
5. **两层封装覆盖性：部分**
   - 骨架（透明 `Scaffold` + 背景）与 5 张卡片外框（`OtherPageCard`/`GlassCard`）可被两层封装覆盖，但壁纸专属入口项、顶卡「局部点击 + `ContainerTransformRoute(WallpaperBackground)`」与 10 处 `WallpaperPageRoute`/`ContainerPageRoute`（含扫描依赖独立模糊参数）均超出这两层，需要路由层与能力开关配合。

### 2. `lib/module/others/dependencies/dependency_page.dart`（依赖管理页，M 1255 行 / W 1314 行，diff 875 行）

1. **外壳差异形态**
   - 页面骨架几乎一致（同用 `NestedScrollView` + `SliverAppBar(searchCell)` + `GlassSegmentedTab` + `SpringDepthPageTrack`），差异集中在 `ContentEntrance` 进场、列表项卡片/侧滑嵌套层级与二级页路由。
   - 骨架与进场：M 仅在 `isCyber` 时将 `Scaffold.backgroundColor` 设透明（`M:dependency_page.dart:271`）；W 恒透明并在 body 外包 `ContentEntrance(offsetY: 0)` 规避毛玻璃列表进场位移重采样掉帧（`W:dependency_page.dart:266,448-451`）。
   - 卡片嵌套与路由：M 外层按 `isCyber` 分叉返回两份 `CapsuleGlowCard.continuous`，内套 `CyberSlidable`/`ClipPath+Slidable` 再套 `CardTransitionSource`（`M:dependency_page.dart:1040-1154`）；W 外层统一 `GlassListItemCard(sigma: 8)`，把 `isCyber` 分叉下沉到内部 `CyberSlidable`/`Slidable`，两分支各自包带 `blurSigma: 6` 的 `CardTransitionSource`（`W:dependency_page.dart:1076-1205`），新增与日志路由改用 `WallpaperPageRoute(blurSigma: 6)`（`W:dependency_page.dart:397,574,1225`）。
2. **主题版独有功能点或修复（阶段 2 须在开关下保留）**
   - `DependencyCell` 为 `ConsumerStatefulWidget`，持本地 `_localDeleting` 态并在 `didUpdateWidget` 复用节点时重置，同时检查 `model.del()` 返回值 `ok`，失败立即复原（`M:dependency_page.dart:864-903,1230-1252`）；W 退回 `ConsumerWidget` 且未处理 `del()` 返回值（`W:dependency_page.dart:916,1280-1311`）。
   - `SlidableAutoCloseBehavior` 保留 `key: ValueKey('dep_slidable_$_slidableResetKey')` 兜底关闭非赛博侧滑（`M:dependency_page.dart:505`）；W 移除该 key 仅靠 `SlidableCloseNotifier`（`W:dependency_page.dart:506`）。
   - 批量操作确认框直接传 `danger: s == "删除"`（`M:dependency_page.dart:740-745`），全主题语义正确。
3. **壁纸版独有功能点或修复**
   - `ContentEntrance(offsetY: 0)` 柔和淡入进场，解决 `BackdropFilter` 列表卡顿（`W:dependency_page.dart:448-451`）；卡片 `CardTransitionSource` 传 `blurSigma: 6` 对齐壁纸模糊（`W:dependency_page.dart:1116,1187`）。
   - 联动 `W:dependency_viewmodel.dart:243-267` 的 `minDeletingShow = 600ms` 保底显示机制，避免本地面板删除 ~30ms 导致「删除中」徽章一闪而过。
   - 统一使用 `DepedencyEnum.apiType` 替代散落的 `.name` / `.name.toLowerCase()`（`W:dependency_page.dart:419-436,511,770,813,1125,1196,1239,1256,1284,1307`）；新增依赖返回后前置检查 `if (!context.mounted)`（`W:dependency_page.dart:403`）。
4. **与外壳无关的漂移**
   - 「删除中」防闪烁存在两套实现：M 在 `DependencyCell` 本地维护 `_localDeleting`（`M:dependency_page.dart:894,1231`），W 在 `DependencyViewModel.del()` 做 600ms 最短展示保底（`W:dependency_viewmodel.dart:243`）。
   - W 批量操作确认框在 `isCyber` 时对「强制重装」也误传 `danger: true`（`W:dependency_page.dart:781-788` vs `M:dependency_page.dart:744`）。
   - W 在 `DependcyPageState` 上残留未调用的死方法 `showLog()`（`W:dependency_page.dart:559-592`）；`M:dependency_page.dart:237` 注释称已弃用 `_slidableResetKey`，但 `M:505` 仍在使用。
5. **两层封装覆盖性：部分**
   - 骨架与列表卡片外框（`CapsuleGlowCard`/`GlassListItemCard`）可被两层封装覆盖；但 W 的 `ContentEntrance(offsetY: 0)` 列表进场动效、卡片内部「侧滑容器与 `CardTransitionSource` 嵌套顺序」及 `WallpaperPageRoute(blurSigma: 6)` 路由参数超出两层封装，需补充动效/路由层或在卡片插槽内约定统一层级。

### 3. `lib/module/login/login_page.dart`（登录页，M 1022 行 / W 1104 行，diff 798 行）

1. **外壳差异形态**
   - 页面骨架高度一致（同为 `Scaffold` + `KeyboardAvoidingView` + `SingleChildScrollView` + `isCyber ? CyberBackground : scaffold`，`M:login_page.dart:131-200` vs `W:login_page.dart:156-226`），差异在卡片容器、3 处容器转场路由与控件视觉细节。
   - 卡片与控件：表单卡和历史账号卡由 `CapsuleGlowCard.continuous`（`M:login_page.dart:162,741`）换为 `GlassCard(sigma: 10)` 与 `GlassListItemCard`（`W:login_page.dart:190,805`）；登录按钮改 `ShapeDecoration(appCornerBorder)` 统一走 `primaryColor` 并全局补齐 `fontFamily: 'MiSans'`（`W:login_page.dart:271,437-464,585-620,831`）。
   - 路由与转场：VIP 入口改 `WallpaperPageRoute`（`W:login_page.dart:281` vs `M:277`）；登录成功、添加账号完成、已有账号按返回键 3 处均由 `Routes.routeHomePage`（`M:login_page.dart:212,935,951`）改为显式 `ContainerTransformRoute(background: WallpaperBackground(cacheBlur: true), pageBackground: Color(0xFF080A0D))`（`W:login_page.dart:250-256,997-1003,1021-1031`）。
2. **主题版独有功能点或修复（阶段 2 须在开关下保留）**
   - 本页功能修复几乎全在 W 侧；M 侧须保留的是非赛博三套外观（浅色/白色/深色）的视觉令牌：`Scaffold.backgroundColor: isCyber ? transparent : null`（`M:login_page.dart:133`）、非赛博按钮主色 `AppleColors.accent`（`M:login_page.dart:530-540`）、输入框与说明文字的 `themeColor.titleColor()/descColor()/hintColor()`（`M:login_page.dart:386,396-416,601,663`），避免 W 中 `CyberColors` 外泄到浅色模式。
3. **壁纸版独有功能点或修复**
   - `_hostController` 监听 `_ensureHttpPrefix()` 自动补全 `http://` 前缀并维护光标，不打断手动输入 `http://`/`https://`（`W:login_page.dart:114,126-143,933`）。
   - 登录提交前空域名前置拦截并提示「请输入域名」（`W:login_page.dart:628-631`）。
   - 存在已登录账号但当前为未登录空槽位（`hasLoggedInAccount && !fromAddNewAccount`）时，按返回键改为 `_openAccountPageFromHeader()` 进入账号切换页，修复 M 跳回空首页形同退登的缺陷（`W:login_page.dart:232-243` vs `M:login_page.dart:206-215`）。
   - `initState()` 用 `userInfo.rawAlias` 回填别名避免填成 host（`W:login_page.dart:106-109` vs `M:103-106`）；`twoFact()` 弹窗返回后立即检查 `if (!mounted)`（`W:login_page.dart:1065`）；登录按钮与输入框统一 G2 连续曲率与 `MiSans` 字体。
4. **与外壳无关的漂移**
   - 上述 W 的 4 项功能/健壮性修复（`_ensureHttpPrefix`、空域名提示、空槽位返回导航、`rawAlias` 回填）均未同步回 M。
   - `_editAlias()` 逻辑等价但实现分叉：M 调 `updateAliasForHost`（`M:login_page.dart:859`），W 手写 `tokenBeans` 循环调 `updateToken`（`W:login_page.dart:913-923`）。
   - M 注释残留「同步自壁纸版」（`M:login_page.dart:41`）；两版 `_openAccountPageFromHeader` 与 `dealLoginResponse`/`_finishAddAccount` 方法排布顺序不同。
5. **两层封装覆盖性：部分**
   - 骨架（`Scaffold` + 背景）和表单/历史账号两张卡片可被两层封装覆盖；但 3 处登录跳转的 `ContainerTransformRoute(background: WallpaperBackground)`、1 处 `WallpaperPageRoute` 以及未登录空槽位的差异化返回导航超出这两层，须由路由转场层或 `kWallpaperEdition` 承接。

### 4. `lib/module/task/task_page.dart`（定时任务页，M 1723 行 / W 1580 行，diff 603 行）

1. **外壳差异形态**
   - 4 个页面中骨架最接近的一页：两版 `Scaffold`、`NestedScrollView`、`SliverAppBar(searchCell)`、`GlassSegmentedTab`、`SpringDepthPageTrack` 与 `SlidableAutoCloseBehavior` 几乎逐行一致，连 `CyberBackground` 都托管在 `HomePage`（`M:task_page.dart:251-625` vs `W:task_page.dart:245-614`）。
   - 卡片与侧滑：M 在 `TaskItemCell.build()` 内按 `isCyber` 分叉写了两份 ~120 行 `CapsuleGlowCard + CyberSlidable/ClipPath+Slidable`，`CardTransitionSource` 埋在 `_buildCardChild` 内（`M:task_page.dart:1052-1303`）；W 收敛成单个 `SwipeGlassCard` + `SwipeActionSpec(color:, normalColor:)`，将带 `blurSigma: 6` 的 `CardTransitionSource` 提为 `child`，净减约 140 行重复代码（`W:task_page.dart:1032-1153`）。
   - 路由：新建/编辑任务、运行通知条、实时日志 6 处跳转由 `ContainerPageRoute`（`M:task_page.dart:296,483,882,1102,1182,1658`）改为 `WallpaperPageRoute`（`W:task_page.dart:289,476,870,1076,1512`，日志附加 `blurSigma: 6`）。
2. **主题版独有功能点或修复（阶段 2 须在开关下保留）**
   - 非赛博模式（浅色/白色/深色）的自定义主/次字体色：`customPrimaryTextColor` 与 `customSecondaryTextColor`（`M:task_page.dart:1318-1338`）；W 改为 `themeModel.themeColor.titleColor()/descColor()`（`W:task_page.dart:1174-1188`），而 `W:theme.dart:666,734,815` 非赛博模式未接入自定义字体色，直接套用会丢失非赛博自定义字体色。
   - cron 定时规则显式指定等宽字体 `CyberColors.monoFont`（`M:task_page.dart:1481`），W 缺失（`W:task_page.dart:1330`）。
   - 运行中顶部通知条 `view()` 保留 `BoxShadow` 浮层质感与全局字重 `_globalFw`（`M:task_page.dart:894-930`），W 去掉了阴影并写死 `FontWeight.bold`（`W:task_page.dart:884-912`）。
   - `SlidableAutoCloseBehavior` 保留 `ValueKey('task_slidable_$_slidableResetKey')` / `task_tab_slidable_$_slidableResetKey`（`M:task_page.dart:336,551`）；W 移除该 key 仅靠 `SlidableCloseNotifier`（`W:task_page.dart:328,543`）。
3. **壁纸版独有功能点或修复**
   - `SwipeGlassCard`（`W:lib/base/ui/swipe_glass_card.dart`）已完成双模式毛玻璃卡片 + 侧滑动作 + `CardTransitionSource` 的单组件收敛，是 4 页中复用度最高的样板（`W:task_page.dart:1032-1135`）。
   - `logCron()` 跳转前增加 `if (!context.mounted) return;` 防异步空上下文崩溃（`W:task_page.dart:1525` vs `M:1668`）。
   - `schedule + extraSchedules` 改为 `Expanded -> Row -> [Flexible(Text), badge]`，避免窄屏长 cron 表达式溢出（`W:task_page.dart:1322-1360` vs `M:1475-1508`）。
   - 通知条改 `ShapeDecoration(appCornerBorder)`（`W:task_page.dart:884`）；搜索栏去冗余 `SizedBox`（`W:task_page.dart:607`）；`dispose()` 规范 `_tabController`/`_tabTravel` 释放顺序（`W:task_page.dart:626`）。
4. **与外壳无关的漂移**
   - 非赛博自定义字体色回退（`M:task_page.dart:1319-1321` vs `W:1175-1188`）、通知条字重退化为硬编码粗体（`M:929` vs `W:911`）、cron 等宽字体缺失（`M:1481` vs `W:1330`）。
   - 赛博待机/禁用灰由 `CyberColors.idleGray` 改为无紫调纯灰 `0xFF57575D`/`0xFF55555B`/`0xFF6E6E74`（`W:task_page.dart:1174-1188,1409,1437`）。
   - `logCron` `context.mounted` 守卫仅在 W（`W:1525`）；M 内部自相矛盾：`M:193` 注释声明不再用 `_slidableResetKey` 重建子树，但 `M:336,551` 仍保留该 key。
5. **两层封装覆盖性：部分（最接近「能」）**
   - 骨架在两版已几乎无差异，卡片 + 侧滑层经 W 的 `SwipeGlassCard` 验证后可完全由统一卡片层覆盖；仅剩 6 处 `ContainerPageRoute`/`WallpaperPageRoute(blurSigma: 6)` 路由调用、通知条阴影/字重与卡片内字体色令牌需要路由层与主题令牌层补齐。

## 给「继续或停在双包」判断的证据

1. **外壳形态分布（4 个最大外壳差异页共 3953 行 diff）**
   - **页面骨架层（背景 + `Scaffold`）差异最小**：`WallpaperBackground` 由 `W:main.dart:314` 全局承载，4 页主体布局结构完全一致，`Scaffold` 仅背景色透明化策略不同。该层 100% 可收敛。
   - **卡片与侧滑层已有成熟抽象**：`OtherPageCard`/`GlassCard`、`CapsuleGlowCard`/`GlassListItemCard` 接口高度同构，且 `W:swipe_glass_card.dart` 已在 `task_page` 证明「毛玻璃卡片 + 赛博/普通双模式侧滑 + `CardTransitionSource`」可合并为单组件。该层约 80% 可收敛。
   - **路由与转场层、能力入口与主题令牌层才是差异大头**：4 页无一例外全部卡在「路由/容器转场」这一层，且伴随壁纸专属功能入口与非对称主题色令牌。
2. **无法仅用「页面骨架 + 卡片」两层覆盖的部分及原因**
   - **第三层缺口——路由与容器转场（4 页全覆盖）**：不只是 `ContainerPageRoute` 与 `WallpaperPageRoute` 的切换，还包括二级页路由级壁纸模糊参数（`blurSigma: 6` + `blurTintColor`，见 `W:other_page.dart:600`、`W:dependency_page.dart:1116`、`W:task_page.dart:1514`）、容器展开过程内嵌 `WallpaperBackground(cacheBlur: true)` + `Color(0xFF080A0D)`（见 `W:other_page.dart:271`、`W:login_page.dart:252,999,1028`），以及 `CardTransitionSource` 的经典右滑模式分支（`W:card_transition_source.dart:73`）。若不把路由/转场抽成第三层统一原语，单靠两层封装无法消除这 4 页中近半数差异。
   - **外观专属功能与导航分流（`other_page`、`login_page`）**：壁纸版多出「壁纸设置」「模糊调节」两项入口（`W:other_page.dart:806-820`），顶卡改为局部区域触发容器转场（`W:other_page.dart:231`），`login_page` 未登录空槽位按返回键改为容器展开账号页（`W:login_page.dart:234`）。这类属于交互与功能可见性差异，需靠能力标志位（构建期 `kWallpaperEdition` 或运行期能力开关）控制。
   - **主题令牌不对称与毛玻璃性能约束（跨页基础设施）**：M 四套外观全支持自定义主/次字体色与四档字重，W 仅赛博模式完整接入且页面多处硬编码 `CyberColors.*`、`FontWeight.w600`/`bold`；同时毛玻璃迫使页面引入 `ContentEntrance(offsetY: 0)`（`W:dependency_page.dart:450`）、图片降采样（`W:other_page.dart:323`）与 build 期主题色缓存（`W:other_page.dart:170`）。
3. **对决策的含义**
   - 4 个最大外壳差异页无一落入「不能」封装，说明两版 UI 底层并未失控，**技术上具备走向单包的可行性**；但前提是必须补齐「路由/容器转场」第三层封装并统一四套外观的字体色/字重令牌。因此阶段 2 先停在**双包形态**（以 `kWallpaperEdition` 隔离转场与专属入口、合并功能修复并完成验收）风险最低，待路由层收敛后再评估单包切换。
