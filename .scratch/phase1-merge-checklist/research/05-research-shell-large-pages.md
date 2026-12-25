# 外壳差异·次大的 6 个页面：功能点与可封装性

对应票：`issues/05-research-shell-large-pages.md`。取证日期 2026-12-26，只读两版源码与 git 历史得出，未运行任何构建。

记号：`M` = 主题版（`merged/lib/`），`W` = 壁纸版（`wall_ref/lib/`）。`M:setting_page.dart:468` 指主题版该文件第 468 行，行号取自当前工作副本。

## 1. 总体印象

六个页面的骨架（Scaffold 加背景的包法）在两版之间几乎是同一副样子：主题版写「赛博时透明背景并包一层 CyberBackground，否则用主题底色」，壁纸版写「恒透明背景」，个别页面再给 body 包一层 GlassPageBackground。真正的差别落在下一层：卡片容器（CapsuleGlowCard / OtherPageCard 对 GlassCard / SettingsCard / SwipeGlassCard）、转场路由（ContainerPageRoute 对 WallpaperPageRoute）、弹层蒙版和色值取法。与外壳无关的漂移比票面预期多，而且是双向的：扫描页两版用的是两套检测算法，环境变量页壁纸版带着主题版缺失的「去掉换 key 重建」修复，设置页壁纸版带着主题版缺失的退出登录 rawAlias 修复。设置页壁纸版少掉的 4 个设置项全是外观开关，不是漏做，也没有拆到别处：壁纸版强制赛博模式用不上，它自己的壁纸设置在另一页（我的页入口）。事实表把六个文件都归为「外壳差异」，按差异行数看不出这些漂移。

## 2. 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 风险 |
|---|---|---|---|---|---|
| module/scan_page.dart | 功能漂移 + 外壳差异 | 两边合并 | 背景透明，body 包 GlassPageBackground；无卡片 | 能 | 高：两套算法，行为会变，需用户确认并回归 |
| module/others/jdck/jdck_page.dart | 外壳差异 + 功能漂移 | 两边合并 | Scaffold 背景 + 卡片 + 弹层蒙版/下拉弹层 + 强调色 | 部分 | 中：弹层和色值取法超出两层封装 |
| module/subscribe/add_subscribe_page.dart | 仅格式 + 外壳差异 + 功能漂移 | 外壳合并 | 仅 body 包 GlassPageBackground | 能 | 低：九成差异行是 dart format 换行 |
| module/setting_page.dart | 外壳差异 + 功能漂移 | 两边合并 | Scaffold 背景 + SettingsCard/OtherPageCard + 主题扩散遮罩 | 部分 | 中：设置项随外观模式变化，封装管不到内容 |
| module/env/env_page.dart | 外壳差异 + 功能漂移 + 同一功能两种写法 | 两边合并 | 背景相同；列表卡（CapsuleGlowCard + CyberSlidable/Slidable 对 SwipeGlassCard）+ 路由 | 部分 | 中：滑动卡把容器和滑出操作合成一个组件 |
| module/others/change_account_page.dart | 外壳差异 + 同一功能两种写法 | 外壳合并 | 背景相同；账号卡 + 添加账号卡转场 | 部分 | 中：添加账号的转场是两套机制 |

「两边合并」= 两边各有与外壳无关、必须保留的功能点或修复，外壳照常合并；「外壳合并」= 漂移只有一侧有且量很小，或没有漂移。

## 3. 逐文件要点

### 3.1 module/scan_page.dart（M 566 行 / W 458 行）

**① 外壳差异形态**
- 只差背景。主题版 `backgroundColor` 在赛博时透明、否则默认（M:45），两版都 `isCyber ? CyberBackground(scaffold) : scaffold`（M:67 / W:76）；壁纸版恒透明（W:43）并给 body 包 `GlassPageBackground`（W:74）。
- 页面骨架和控件层级（SingleChildScrollView → Column → 雷达 + 文案 + 按钮）两版一致（M:366-440 / W:231-280）。雷达图是同一个 RadarScanView，主题版多一层 `_buildRadarView` 包装（M:441-476），壁纸版内联（W:247-255）。

**② 主题版一侧必须保留**
- 整套静态扫描算法：拉脚本目录树（M:76-80）→ 按「只扫描定时任务的脚本」过滤（M:37、234-303）→ 递归读源码提取依赖（M:150-200、313-363）→ 安装缺失项。来自 b489c98（2026-08-18）；W 仓库历史里从未出现过 `_scanScripts`。
- 开关行「只扫描定时任务的脚本」（M:402-412）。

**③ 壁纸版一侧独有**
- 另一套算法：遍历定时任务、逐个取运行日志 `inTimeLog`、用 `foundReg` 从日志里正则出缺失模块（W:126-170、360-416）。它只对跑过的任务有效，和主题版行为不同。
- 轮次令牌 `_scanGeneration`：新一轮扫描自增，旧循环在 await 之后发现令牌不符就退出，不再回写状态（W:35、81、99、105、128、170、194）；停止按钮也自增令牌（W:293-295）。来自 a21d616（2026-08-26）。主题版没有等价保护，M:139-147 收尾处的 `setState` 没有守卫。
- `mounted` 守卫（W:124、138、174）；扫描完成后按钮显示「再次扫描」（W:301）。

**④ 与外壳无关的漂移**
- ②③ 就是漂移：两套算法并存，双向。合并时取主题版算法，把轮次令牌和 mounted 守卫移植进去。
- 壁纸版返回确认留有两个分支，非赛博分支确认后并不 pop（W:64-70）。壁纸版强制赛博（W:theme.dart:35-36），这段是死代码；主题版单分支、确认即 pop（M:52-61）更对。

**⑤ 能否被统一封装覆盖**：能。外壳差异只有背景层，GlassPageBackground 可并入页面骨架层。算法合并是功能问题，与封装无关。

### 3.2 module/others/jdck/jdck_page.dart（M 2052 行 / W 1951 行）

**① 外壳差异形态**
- 骨架相同：SafeArea → Column（状态栏 / 控制面板 / WebView），赛博时包 CyberBackground，AppBar 透明（M:1573-1592 / W:1511-1530）。
- 差别在四处：Scaffold 底色（M:1623-1626 赛博底色或主题底色，对 W:1564-1565 恒透明）；卡片容器 CapsuleGlowCard.continuous（M:1883、2008）对 GlassCard（W:1771、1907）；弹层全屏蒙版纯压暗（M:686-692）对 OptimizedFrostedGlass 随动画展开、模糊度读 `spCardBlurSigma`（W:683-700）；账号下拉弹层和选择框容器（M:1667-1671、1682-1827、1897-1921 对 W:1605-1610、1784-1827）。
- 两版的弹窗卡片都还是 CapsuleGlowCard.continuous（M:707 / W:714），壁纸版在这页是赛博件和玻璃件混用。

**② 主题版一侧必须保留**
- 全局字重 `_globalFw`（声明 M:36，赋值 M:1570，样式引用 10 处，如 M:770、1218、1872）；壁纸版写死 w500/w600（W:777、951、989、1107、1245、1315、1367、1534、1760）。来自 3521ae2（2026-11-06）。
- 账号下拉卡受「毛玻璃效果」开关控制：关掉退成实色卡，开着用 BackdropFilter（M:1683、1818-1827），并带赛博/浅色两套内外发光阴影（M:1705-1745）。
- 强调色走 `primaryColor`（M:742-744、1599-1600），跟随主题色；壁纸版在赛博下写死 CyberColors.cyan（W:748-751、1536-1540）。

**③ 壁纸版一侧独有**
- 恢复弹窗多一个 `mounted` 守卫（W:1466，主题版只判断 dialogContext，M:1528）。
- 删除账号确认改用统一的 `showConfirmDialog`（W:1207-1221，来自 fd38821 2026-12-04）；主题版是页内自绘的 `_showBlurDialog`（M:1203-1280）。

**④ 与外壳无关的漂移**：字重跟随（主题版独有）、`mounted` 守卫（壁纸版独有）、删除确认两种写法。删除确认难分高下，按规则取主题版；要统一弹窗时再单独议。

**⑤ 能否被统一封装覆盖**：部分。背景和两类卡片能覆盖；弹层蒙版要不要模糊、下拉弹层的描边与实色回退、强调色是否写死青色，都不是「骨架 + 卡片」两层能表达的。

### 3.3 module/subscribe/add_subscribe_page.dart（M 964 行 / W 1143 行）

**① 外壳差异形态**
- 只差背景：壁纸版 body 多包一层 `GlassPageBackground`（W:103-585），主题版没有（M:111-112）。Scaffold、AppBar、表单层级逐行一致。
- 549 个差异行里约 500 行是 dart format 的尾逗号换行差异（如 `const SizedBox(height: 15)` 拆成三行），没有语义。

**② 主题版一侧必须保留**：`dispose()` 里释放 14 个 TextEditingController（M:77-95），来自 df84d79（2026-07-31）；壁纸版整页没有任何 dispose。

**③ 壁纸版一侧独有**：无。TitleWidget 两版功能相同，都跟随全局字重（M:896-920 / W:1069-1095）。

**④ 与外壳无关的漂移**：只有 dispose 一处。

**⑤ 能否被统一封装覆盖**：能。GlassPageBackground 并入骨架层后，这页在两版间可以完全是同一份。

### 3.4 module/setting_page.dart（M 795 行 / W 328 行）

**① 外壳差异形态**
- 骨架相同（Scaffold + QlAppBar + SpringScrollView + Column，分「VIP功能」「通用功能」两组），两版都 `isCyber ? CyberBackground(scaffold) : scaffold`（M:737 / W:280）。
- 差别：Scaffold 底色（M:397-400 赛博透明否则主题底色，对 W:50 恒透明）；卡片容器 OtherPageCard（M:416、493）对 SettingsCard，后者内部是 GlassCard（W:66、120；W:settings_widgets.dart:18-35）。
- 主题版在页面外再套 Stack + RepaintBoundary + 遮罩，用于切外观时的「扩散」转场（M:737-748）。

**② 主题版一侧必须保留**
- 4 个设置项：白色主题（M:466-470）、深色模式（M:557-577）、毛玻璃效果（M:579-588）、跟随系统（M:590-635）。
- 主题扩散转场的全部状态机约 340 行：`_onThemePointerDown`、`_switchThemeWithReveal`、`_runRevealSegment`、`_completeReveal`、`_buildRevealMask`（M:39-378）。

**③ 壁纸版一侧独有**
- 退出登录时用 `rawAlias` 回写，避免把 host 当 alias 存（W:231-232）；主题版仍用 `.alias`（M:689）。主题版已有 `rawAlias` getter（M:userinfo_viewmodel.dart:184），可直接移植。

**④ 与外壳无关的漂移，以及「少掉的设置项」**
- 少掉的正是 ② 的 4 项，全是外观开关。壁纸版强制赛博模式并把旧存储值迁移成赛博（W:theme.dart:35-36、73-78），这 4 项在壁纸版没有意义：不是漏做，也没有拆到别处。
- 壁纸版自己的外观设置（壁纸来源、模糊）在壁纸版独有的 `module/others/wallpaper_setting_page.dart`（598 行），入口在「我的」页（W:other_page.dart:809），路由 W:routes.dart:72、277-279；设置页里没有入口。
- 其余小差异等价：`context.mounted` 守卫只是位置不同（M:683、718、780 / W:224、260、311）；「经典页面转场」两版都有，只是顺序不同（M:545 / W:126）。

**⑤ 能否被统一封装覆盖**：部分。背景和卡片能覆盖；但设置项集合本身随外观模式变化（主题版有 4 个外观开关，壁纸版换成另一页的壁纸设置），这是页面内容，封装管不到，只能在页面里按外观模式条件渲染。

### 3.5 module/env/env_page.dart（M 1286 行 / W 1243 行）

**① 外壳差异形态**
- 骨架相同：Scaffold → NestedScrollView（搜索头 + SpringDepthPageTrack → ElasticReorderList），赛博时包 CyberBackground（M:211、353-396、456 / W:203、391-434、494）。壁纸版这页没用 GlassPageBackground。
- 差别在列表卡和路由：主题版赛博走 CapsuleGlowCard + CyberSlidable，非赛博走 CapsuleGlowCard + Slidable（M:885-1030）；壁纸版统一用 SwipeGlassCard + SwipeActionSpec（W:922-981）。四处跳转 ContainerPageRoute（M:333、911、993、1061）对 WallpaperPageRoute（W:371、946、1012）。

**② 主题版一侧必须保留**
- 搜索框锁高，「与 task_page 一致，完整 44 高、底部贴 tab」（M:470-478）；壁纸版是旧的 Container + padding（W:508-513）。来自 2026-12-02 的 3551eea、3e338b2、85eae2f。
- 搜索匹配收进 `EnvBean.matchSearch`，关键字和字段都转小写（M:env_bean.dart:162-168），页内 5 处调用（M:304、312、323、1149、1223）。
- 标题色走 `themeColor.titleColor()`（M:754-757），跟随自定义字色；壁纸版在赛博下写死 CyberColors.titleWhite（W:787-788）。

**③ 壁纸版一侧独有**
- 去掉了「滑动关闭时换 key 重建子树」：`_onSlidableClose` 只 setState（W:124-127），`SlidableAutoCloseBehavior` 不带 key（W:430-432）。主题版注释说已不再这样（M:151-152），代码却仍在换 key（M:91、162、393），每次关滑动都会重建整棵列表子树、丢滚动位置。

**④ 与外壳无关的漂移**
- ②③ 全是漂移，双向。
- 搜索是同一功能两种写法：壁纸版页内内联 `contains`，计数处转了小写（W:294-306），列表过滤处没转（W:1099-1102、1176-1180），大小写行为不一致，取主题版。

**⑤ 能否被统一封装覆盖**：部分。背景能覆盖。滑动卡把「卡片容器 + 滑出操作」做成了一个组件（SwipeGlassCard 对 CyberSlidable/Slidable），单纯的卡片层装不下；四处路由转场也不在两层之内。

### 3.6 module/others/change_account_page.dart（M 517 行 / W 549 行）

**① 外壳差异形态**
- 骨架相同：透明关闭按钮 → 提示文案 → ListView（账号卡 + 添加账号卡）；错峰入场 `_AccountPageStagger` 和「先收回 480ms 再切层」两版一致（M:83-244 / W:108-211）。都是 `isCyber && entrance == null` 时才包 CyberBackground（M:120-123 / W:219-222）。
- 差别：Scaffold 底色（M:102-105 转场时透明否则赛博底色，对 W:102 恒透明）；账号卡 CapsuleGlowCard + CyberSlidable/Slidable（M:258-303）对 SwipeGlassCard（W:244-258）；添加账号卡的展开转场是两套机制（见 ④）。

**② 主题版一侧必须保留**
- 添加账号用统一组件 `CardTransitionSource`，与五个列表页同款（M:426-451；注释 M:412-418 记了捕获矩形对齐的坑）。
- 强调色走 `primaryColor`（M:421-422），文字色走 themeColor（M:360、370）；壁纸版在赛博下写死 CyberColors（W:313-317、327-330）。

**③ 壁纸版一侧独有**
- 添加账号直接调 `ContainerTransformRoute`，把 WallpaperBackground 背景、模糊度、页面底色当参数传入，并用 `_addAccountOpening` 隐藏源卡（W:371-417、425、436-481）。
- 标题多写死 `fontFamily: 'MiSans'`（W:313）。

**④ 与外壳无关的漂移**：没有真正的漂移。「添加账号卡展开到登录页」是同一功能两种写法，按规则取主题版。

**⑤ 能否被统一封装覆盖**：部分。账号卡同环境变量页的滑动卡问题；添加账号转场是路由级差异，壁纸版还把背景和模糊度当参数传进路由，两层封装覆盖不到。

## 4. 给「继续或停在双包」判断的证据

**外壳形态分布（按这 6 个页面）**

| 所在层 | 涉及页面数 | 两版写法 |
|---|---|---|
| 页面骨架（Scaffold 底色 + 是否包 CyberBackground / GlassPageBackground） | 6 / 6 | 形态高度一致，可以收敛成一个骨架层 |
| 卡片容器 | 4 / 6（设置、京东助手、环境变量、切换账号） | OtherPageCard/SettingsCard、CapsuleGlowCard/GlassCard、CyberSlidable 或 Slidable 对 SwipeGlassCard |
| 转场路由 | 2 / 6（环境变量、切换账号） | ContainerPageRoute 对 WallpaperPageRoute；CardTransitionSource 对直接调 ContainerTransformRoute |
| 弹层 | 1 / 6（京东助手） | 蒙版纯压暗对毛玻璃；下拉弹层容器 |
| 色值取法 | 3 / 6（京东助手、环境变量、切换账号） | 主题版走 themeProvider；壁纸版在赛博下写死 CyberColors |

**两层封装覆盖不到的部分**
1. 转场路由：环境变量页 4 处、切换账号页 1 处。路由不是页面骨架的一部分，需要第三层（路由工厂）或构建期常量逐处替换。
2. 滑动卡：环境变量页、切换账号页。SwipeGlassCard 把容器和滑出操作合一，主题版是容器与 Slidable 分离再按 isCyber 分叉。卡片层若不含「可滑动变体」，这两页每张卡都要留分支。
3. 弹层蒙版与下拉弹层（京东助手）：蒙版要不要模糊、模糊度读哪个设置，属于弹层。
4. 色值出口：壁纸版 3 页在赛博下写死 CyberColors，主题版走 themeProvider 以跟随自定义字色和主题色。封装要提供「强调色 / 文字色」出口，否则每页继续留 `isCyber` 三目。
5. 设置项随外观模式变化（设置页）：属于页面内容，封装管不到。

**其它与判断相关的事实**
- 壁纸版这 6 页里仍有 5 页保留赛博分支和 CyberBackground（扫描 W:50-63、76；京东助手 W:714、1522；环境变量 W:494；设置 W:280；切换账号 W:219）。因为它强制赛博（W:theme.dart:35-36），非赛博分支多是死代码。阶段 2 整体取壁纸版写法会把死分支一并带入，阶段 3 可顺手清掉。
- 差异行数和外壳差异不对等：本票漂移含量最高的是扫描页（算法级）和环境变量页（双向修复），只看「外壳类别 E」会漏掉。
- 事实表「壁纸版最近提交」一列不可信：本票 6 个文件全部显示 2026-07-31 的 Initial commit，实际都有 2026-11 至 12-20 的提交；全表 167 行里有 105 行是这个值。建议修 `tools/merge/merge_facts.py`，或别把这一列当依据。
