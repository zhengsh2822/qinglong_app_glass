# 无外壳标记的 10 个大差异文件：功能漂移、两种写法还是外壳差异

取证方式：`git diff --no-index`（先用 `-w` 去掉缩进和折行的影响），再按需读上下文和 `git log -S`。M = 主题版（`merged`），W = 壁纸版（`wall_ref`），行号写法 `M:文件:行`。

## 总体印象

10 个文件里真正的外壳差异只有 2 个（`theme.dart`、`search_cell.dart`），另有 2 个文件带一小段外壳代码（`home_page.dart` 底部胶囊的 `isCyber` 三目、`add_env_page.dart` 的两个输入框容器），其余 6 个是纯格式或与外壳无关的漂移。差异行数被格式化风格放大了很多：`single_account_page.dart`、`two_factor_sheet.dart`、`scope_picker.dart`、`log_line_renderers.dart` 四个文件用 `git diff -w` 复核后，实质差异合计只有 1 处。`theme.dart` 不是「两套写法」，而是「壁纸版 = 主题版的功能子集 + 一组系统性的恒深色、背景全透明改动」，所以它适合以主题版为底，把壁纸版的部分放进 `kWallpaperEdition`。标记扫描漏掉的外壳代码有四类写法（透明色替换、直接写 `BackdropFilter`、`GlassTextField`、具名参数上的 `isCyber ?:`），建议补进标记表后重扫其余差异文件。

## 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 风险 |
| --- | --- | --- | --- | --- | --- |
| `lib/base/theme.dart` | 外壳差异（叠加主题版功能） | 外壳合并（以主题版为底反向叠加） | 四套 `ThemeData` 与 `ThemeColors` 背景全透明 + 系统栏恒透明 + 强制 `modeCyber` | 部分 | 高 |
| `lib/base/single_account_page.dart` | 仅注释或格式（含 1 处功能漂移） | 取主题版 | — | — | 低 |
| `lib/module/home/home_page.dart` | 功能漂移 + 外壳差异（底部胶囊 6 个 `isCyber` 三目） | 两边合并 | 底部液态玻璃胶囊 `LiquidGlassStyle` 的 6 个参数 | 能 | 中 |
| `lib/module/others/two_factor_sheet.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/scope_picker.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/search_cell.dart` | 外壳差异 | 外壳合并 | 搜索框胶囊：不透明 + 多层投影 ↔ 渐变毛玻璃 + 纯色模式兜底 | 部分 | 中 |
| `lib/module/others/dependencies/dependency_viewmodel.dart` | 同一功能两种写法（W 另有 600ms 保底） | 取壁纸版 | — | — | 低 |
| `lib/base/ui/log_line_renderers.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/notify.dart` | 同一功能两种写法 | 取主题版 | — | — | 低 |
| `lib/module/env/add_env_page.dart` | 功能漂移 + 外壳差异（两个输入框容器） | 两边合并 | 名称、备注两个单行输入框：裸 `TextField` ↔ `GlassTextField` | 能 | 低 |

## 逐文件要点

### 1. `lib/base/theme.dart`（M 1242 行 / W 932 行）

**判定：外壳差异为主干，叠加主题版功能。** W:35 的注释写明「仅保留赛博模式，强制 modeCyber」，这条从 W 初始提交（a72f2b1，2026-07-31）就在；下面 (b) 的主题版功能都是之后加的。整体取 W 会丢掉 (b) 的全部内容，所以这个文件应当反过来做。

**(a) 来自「壁纸版恒为深色」的外壳差异**
1. 模式策略：`_themeMode` 写死 `modeCyber`（W:35-36；M:78 默认 `modeLight`）；`initState` 把老用户存的 `modeLight/modeWhite/modeDark` 迁成 `modeCyber`（W:73-77）；`changeThemeWithSystemStatus` 留空实现（W:81-83）；`changeTheme` 忽略入参（W:85-89）。
2. 系统栏：W 恒透明 + 浅色图标（W:98-108）；M 按深浅给黑 / 白导航栏（M:283-295）。
3. `ThemeData` 背景透明化：`getWhiteTheme`（W:139,173,186,258）、`getLightTheme`（W:286,333,405）、`getDartTheme`（W:429,432,444,494）、`getCyberTheme`（W:517,525,528,609）的 `scaffoldBackgroundColor` / `canvasColor` / `backgroundColor` 全改 `Colors.transparent`，对应 M:339,373,386,464 / 499,546,624 / 652,655,667,717 / 744,752,753,839。
4. `ThemeColors` 四个实现里的背景类颜色同样透明化：`LightThemeColors`（M:891-942 ↔ W:657-708）、`WhiteThemeColors`（M:950-1001 ↔ W:716-767）、`DartThemeColors`（M:1010-1099 ↔ W:776-848）、`CyberThemeColors`（M:1107-1161 ↔ W:860-931）；其中浅色 / 白色的 `searchBgColor` 改成 60% 白（W:705,725）。
5. 注意：`getWhiteTheme` / `getLightTheme` 在 M 里各被 `changeThemeReal` 调用 1 次（M:264,277），在 W 里无人调用，是死代码。这两段差异对壁纸包没有视觉影响，对主题版是现役外观。

**(b) 主题版后来的功能（W 没有，合并后必须保留）**
1. 跟随系统：`systemThemeMode`、`changeThemeWithSystemStatus`（M:235-250），调用方是 M:main.dart:433 和 M:setting_page.dart:618。
2. 四种外观分派：`changeThemeReal` 的浅色 / 深色并入赛博 / 赛博 / 白色四分支（M:263-281）。
3. 切换过渡：600ms 颜色插值（M:80-143）、`_LerpThemeColors`（M:1169-1242）、`changeThemeInstant`（M:309-315）、`themeRevealActiveProvider`（M:24-31；M:main.dart:267、M:setting_page.dart:218,286,371-373）。
4. 自定义字体色按外观分开存：4 个 SP 键、4 个默认色常量和读取函数（M:43-74）、赛博 / 非赛博各自的读写方法（M:150-221），`setCustom*TextColor` 按当前外观分发（M:206-223）。W 只有一对键 `spPrimaryTextColor` / `spSecondaryTextColor`（W:42-66）。
5. 默认字体色取值不同：赛博主 / 次色 M 为 `0xFFF0F0F0` / `0xFF8D8D8D`，非赛博为 `0xFF1F1F1F` / `0xFFA2A2A2`（M:43-49，提交 79be444 2026-08-15）；W 为 `0xFFFFFFFF` / `0xFF9A9A9A` 和 `AppleColors.textPrimary` / `0xFF666666`（W:657,666,861-883）。
6. 赛博令牌取舍（提交 2c0faf2 2026-08-17）：顶部大标题固定纯白、不跟随自定义色（M:756-761）；底栏未选中项和输入框占位用常量 `CyberColors.hintGray`（M:770,774,776,805）。W 对应位置是会读 SP 的 `CyberColors.titleWhite` / `descColor`（W:530,544,546），底栏未选中项用更暗的 `CyberColors.idleGray`（W:540,575）。
7. `CupertinoTextThemeData(fontFamily: 'MiSans')` 修复（M:468-470,625-627,718-720,840-842，提交 a63f5b5 2026-08-25）。
8. 「四档字重」不是差异：`textWeightProvider` 两边相同（M:20 / W:18）。

**(c) 两边各有一部分，要合到一起**
1. `refresh()`：W 独有的公开方法（W:67-69），W:blur_settings_page.dart:57,65,81,88 在调用；M 没有。
2. 按钮圆角：W 把 `getWhiteTheme` / `getLightTheme` 里的按钮形状全换成 `appCornerBorder(radius:)`（W:192-224,339-371），M 只换了 2 处（M:392,552），另 6 处仍是 `RoundedRectangleBorder`（M:402,415,428,562,575,588）。`appCornerBorder` 两边都有（`base/ui/app_corner.dart:40`），两边的 G2 提交在同一天（M 3521ae2 / W 3f8a5af，2026-11-06），W 接入得更完整。

**合并后 `theme.dart` 需同时容纳的两边内容**
1. M 的全部外观模式逻辑：(a) 之外的模式默认值、`changeTheme`、`changeThemeReal` 四分支、跟随系统、`changeThemeInstant`（对应 b-1～b-3）。
2. M 的分外观自定义字体色存储与读写接口（b-4、b-5）。
3. M 的赛博令牌取舍和 MiSans 修复（b-6、b-7）。
4. W 的「壁纸包恒为深色」策略：恒 `modeCyber`、忽略切换入参、老用户 SP 迁移（a-1），只在 `kWallpaperEdition` 为真时生效。
5. W 的系统栏恒透明样式（a-2）：壁纸包用 W，非壁纸包保留 M 的深浅分叉。
6. W 的四套 `ThemeData` 和四套 `ThemeColors` 背景透明化（a-3、a-4）：壁纸包用 W，非壁纸包保留 M 的实色。
7. W 的 `refresh()`，无条件保留。
8. W 的 6 处 `appCornerBorder`，人工确认后可无条件采用。
9. 壁纸包的自定义字体色迁移：W 用户的 `spPrimaryTextColor` / `spSecondaryTextColor` 对应 M 的 `spCyberPrimaryTextColor` / `spCyberSecondaryTextColor`（键迁移归 `sp_const.dart` 那张票）。
10. 两边相同、不用动的部分：`textWeightProvider`、`modeLight`～`modeCyber` 常量（M:34-37 / W:24-27）、`getDartTheme` 和 `DartThemeColors`（两边都无人调用：M:633-726,1007-1104 / W:410-499,776-848）。

**封装覆盖：部分。** 透明化可以收拢到 4 个 `ThemeColors` 实现和 4 个 `ThemeData` 构建函数的入口，按外观模式分流；模式策略、SP 键、系统栏样式靠封装解决不了，只能走 `kWallpaperEdition`。

**需人工确认**
- M 非赛博默认次字体色是 `0xFFA2A2A2`，W 是 `0xFF666666`（M:45 / W:666）。按规则以 M 为准，但需确认 79be444 是有意调亮而不是失误。
- M 的输入框占位色用常量 `hintGray`、不跟随自定义次字体色（M:774,776），而 2c0faf2 的提交标题是「字体颜色统一跟随自定义主题色」，需确认是否有意。
- `app_colors.dart` 里 `CyberColors.titleWhite` / `descColor`：W 是读 SP 的 getter（W:app_colors.dart:61-73），M 是常量（M:app_colors.dart:55,58）。阶段 2 整体取 W 写法的页面直接用这两个名字（04 票已记录），合并版若用 M 的 `app_colors.dart`，壁纸包里这些位置会从「跟随自定义色」退回常量。令牌来源要在 `app_colors.dart` 那张票里定。

### 2. `lib/base/single_account_page.dart`（M 381 行 / W 461 行）
- `git diff -w` 后只剩 1 处：`registerHttp()` 里 M 在重注册前先清旧 Http 的缓存和连接池（M:350-351，提交 df84d79 2026-07-31），W 直接重注册（W:417-423）。
- `Http.clear()` 两边都有（`base/http/http.dart:105`），只是 W 没有调用方，所以不依赖 `http.dart` 的差异。
- 其余全是格式：M 是长行写法，W 是换行加尾逗号；`keyboard_dismiss_observer.dart` 的 import 位置不同（M:11 / W:25）；一处注释去掉了「（同步自壁纸版）」（M:42 / W:36）。
- 疑点：无。

### 3. `lib/module/home/home_page.dart`（M 726 行 / W 659 行）
- 外壳：底部导航胶囊的 6 个参数走 `isCyber` 三目（M:554-556 形状 / 高光 / 发光，M:560 底色，M:562 饱和度，M:565-566 阴影），W 写死赛博值（W:541-552，注释「壁纸版仅赛博模式」）。M 的赛博分支取值与 W 逐一相同，两版也都保留 `inactiveColor = isCyber ? white : black`（M:509 / W:493）。
- 所以 M 的运行时分支已经覆盖了 W：壁纸包恒为赛博，自然得到 W 的外观，可以封装。
- 功能漂移：`twoFact()` 在 M 是 50 行内联 `CupertinoAlertDialog`（M:660-714），W 改用公共的 `showInputDialog` 并加 `!mounted` 守卫（W:637-647，提交 fd38821 2026-12-04）。M 自己已有 `showInputDialog`（M:base/ui/confirm_dialog.dart:381，M:home_page.dart:240 在用）。
- W 独有：账号切换弹层里登录返回后 `if (!mounted) return;`（W:332），M 没有（M:334 登录返回后 M:336 直接 `EasyLoading.dismiss()`）。
- 等价写法：启动 5 秒检查更新，M 放在 `addPostFrameCallback` 里（M:64-72），W 放在外面（W:61-70）；`travelListenable` 只是具名参数位置不同（M:592 / W:535）。
- 疑点：M 的 twoFact 输入框带可复制菜单（M:674），两版的 `showInputDialog` 都没有 `contextMenuBuilder`。改用 W 写法后这个输入框会失去可复制菜单，除非在 `confirm_dialog.dart` 里统一补上。

### 4. `lib/module/others/two_factor_sheet.dart`（M 221 行 / W 237 行）
- 整个文件只有一处 hunk（M:138-210 ↔ W:138-226）：W 把弹层内容整体多缩进一级。`git diff -w` 后只剩 20 行增、4 行删，全是 `TextStyle(...)` 折行。
- 文案、控件、逻辑逐字相同。两版都给 `DragHandle` / `GlowSheetContainer` 传 `isCyber:`（M:126,130），但两边一致，不构成外壳差异。
- 疑点：无。

### 5. `lib/base/ui/scope_picker.dart`（M 234 行 / W 220 行）
- `git diff -w` 后 25 行增、39 行删，全部是构造参数折行方式和 import 顺序（`g2_text_field.dart`，M:4 / W:5）。
- 资源表、交互逻辑、`textWeightProvider` 字重（M:139）和颜色令牌完全一致。
- 疑点：无。

### 6. `lib/base/ui/search_cell.dart`（M 179 行 / W 144 行）
- M：单层不透明胶囊，高 38（M:123-124），赛博青色内外发光、苹果浅色柔投影共 8 层 `BoxShadow`（M:63 起，到 M:123 的 `return Container` 之前）；文档注释明确「不使用 BackdropFilter 毛玻璃」（M:9-18，提交 bd7c5f6 2026-08-20）。
- W：高 44（W:68-69），`ClipRRect` + `BackdropFilter(ImageFilter.blur)` 渐变毛玻璃（W:133-140），没有投影；模糊度读 `spCardBlurSigma`，默认 8（W:42）；「卡片纯色模式」时退化为纯色（W:46-54）；边框色换成 `CyberColors.borderGlow` / `AppleColors.glassBorder`（W:60-61）。毛玻璃 + 纯色模式这版出自提交 a21d616（2026-08-26，标题含「卡片纯色调节」）。
- 依赖：`isCardSolidMode()`、`spCardBlurSigma`、`spCardSolidColor` 在 M 全工程都不存在（各 0 个文件），属于壁纸模式专属设置。
- 使用位置相同：`floating_search_bar_area`、`task_page`、`env_page`、`dependency_page`、`script_edit_page` 各 1 处。
- 封装覆盖：部分。背景层（不透明 / 毛玻璃 / 纯色）可以抽成一个按外观模式取样式的胶囊层；高度 38↔44 和纯色模式开关是行为差异，要靠 `kWallpaperEdition` 或能力开关。
- 疑点：非壁纸包是否保持高 38；W 的占位色用 `CyberColors.descColor`（W:65）而 M 用常量 `hintGray`（M:59），与 `theme.dart` 是同一类令牌取舍。

### 7. `lib/module/others/dependencies/dependency_viewmodel.dart`（M 286 行 / W 291 行）
- W 是 M 的超集。`retry` / `getListByType` 只是位置移动（M:105-135 ↔ W:42-69），两边的 `[dep]` 调试输出都在（M:166-169 / W:166）。
- W 新增：枚举值 `nodejs` 改名 `nodeJs` 并加 `apiType` getter（W:277-283）；M 仍用 `.name.toLowerCase().toString()`（M:109,114,119，枚举在 M:272）。
- W 新增：`del()` 里「删除中」徽章 600ms 保底显示（W:241-246,265-272，提交 7052ee5 2026-11-04）；M 的 `del()` 在 `finally` 里直接清 `deletingKeys`（M:259-264）。
- 取壁纸版，和 04 票 `dependency_page.dart` 整体取 W 配套（那边已用 `DepedencyEnum.nodeJs` / `apiType`）。M 全工程 `DepedencyEnum.nodejs` 有 3 个文件 5 处要同步改名。
- 疑点：M 在 `DependencyCell` 里另有一套 `_localDeleting` 防闪烁（04 票已记录）。合并后两套会叠加，建议只留 viewmodel 这一套，由 04 票定。

### 8. `lib/base/ui/log_line_renderers.dart`（M 758 行 / W 754 行）
- `git diff -w` 后 18 行增、22 行删，全部是折行。文件里的 `isCyber` 三目（如 M:248-253、M:440-442）两边逐字相同。
- 疑点：无。

### 9. `lib/base/ui/notify.dart`（M 318 行 / W 315 行）
- 同一个「动画期间不重建子树」的 GPU 优化，两边各自实现：W 提交 a58977e（2026-08-05），M 提交 05bddb4（2026-08-12）。
- M：`addListener` 每帧把 `_offset` 回写成动画值（M:166-172），`build` 恒返回 `AnimatedBuilder`（M:184-196）。
- W：`addStatusListener` 只在动画 completed / dismissed 时回写（W:167-171）；子树先构建成 `content`（W:180-213），有控制器才包 `AnimatedBuilder`，否则直接 `Positioned`（W:214-227）。
- 静止和正常播放时两者等价；差别只可能出现在入场动画进行中被拖拽：M 的 `_offset` 是当前帧值，W 的还是动画起点。
- 取主题版（难分高下以主题版为准，且这一点上 M 更稳）。只有 `task_page.dart` 用到它。
- 疑点：W 的拖拽处理代码和 M 相同（不在差异里），有没有在别处读 `_offsetAnimation!.value` 没有逐行核对，需人工确认 W 版拖拽是否会跳。

### 10. `lib/module/env/add_env_page.dart`（M 243 行 / W 253 行）
- M 多 3 处健壮性处理：标题判断 `name == null || name!.isEmpty`（M:77-80，W:77 只判 null；提交 6cd5d87 2026-09-07）；`await addEnv()` 之后补 `if (!mounted) return;`（M:208，W 没有）；`dispose()` 释放三个控制器（M:232-234，W:245 只释放 `focusNode`；提交 df84d79 2026-07-31）。
- 外壳：名称、备注两个单行输入框，M 用裸 `TextField` + `InputDecoration`（M:100-111,150-156；M 的历史里从未用过 `GlassTextField`），W 用 `GlassTextField`（W:105-109,166-169）。
- 两版的 `GlassTextField` 参数表相同，且都内置可复制菜单（M:glass_text_field.dart:82 / W:127），所以换成 `GlassTextField` 不会丢 M 的 `copyableEditableTextMenu`，可以封装。
- 「值」输入框两边都是 `SelectionFollowTextField`，相同。
- 疑点：M 的 `GlassTextField` 在浅色 / 白色主题下的观感是否达标。M 这页用裸 `TextField` 可能是刻意的，需人工确认。

**对 `http.dart` / `api.dart` 的依赖核对**
- 本票文件调用的接口：`dependencies(...)`、`delDependency(sId, ids)`（M:dependency_viewmodel.dart:152,252 ↔ W:152,253）、`addEnv(...)` / `enableEnv([...])`（M:add_env_page.dart:199,210 ↔ W:211,221）、`system()`（M:home_page.dart:204 ↔ W:201）。
- `api.dart` 两版差异落在 `taskLogDetail`、`dependencyLog`、4 个镜像 / 代理接口和 `delDependency`。与本票相关的是 `delDependency` 的回退分支：M 带 `receiveTimeout: 10 分钟`（M:api.dart:1311,1319），W 不带（W:1327-1331）。这条归 `api.dart` 那张票，应取 M。
- `rawResponse: true` 只出现在 `updateDependenceProxy` / `updateNodeMirror` / `updatePythonMirror` / `updateLinuxMirror`（W:api.dart:1153-1191），调用方是 `dependency_setting_page.dart`，本票文件都不涉及。
- `Http.clear()` 两边都有（`base/http/http.dart:105`）。

## 给「继续或停在双包」判断的证据

1. 标记扫描漏掉了 4 个文件里的外壳代码，漏因是四类写法，建议补进标记表后重扫其余差异文件：
   - `Colors.transparent` 直接替换 `AppleColors.bg*` / `CyberColors.bg`（`theme.dart` 约 30 处）。
   - 直接写 `BackdropFilter` + `ImageFilter.blur`，不出现 `OptimizedFrostedGlass` 类名，只 import 小写文件名 `optimized_frosted_glass.dart` 来用 `isCardSolidMode()`（W:search_cell.dart:10,46,137）。
   - `GlassTextField` 换掉裸 `TextField`（`add_env_page.dart`）。
   - `isCyber ?:` 写在具名参数的值上（M:home_page.dart:554-566）：M 侧有、W 侧被写死，事实表里「主题版外壳标记」却是空。
2. 外壳形态分布：
   - **策略型（`theme.dart`）**：不是零散样式，而是一组成体系的决定——恒深色、背景全透明、系统栏透明。入口只有 4 个 `ThemeColors` 实现和 4 个 `ThemeData` 构建函数，适合在一处按外观模式分流。
   - **单组件双样式（`search_cell.dart`）**：背景层能封装，高度和纯色模式开关是行为差异。
   - **页面里的小段外壳（`home_page.dart`、`add_env_page.dart`）**：都能被封装覆盖；`home_page.dart` 那一段 M 的运行时分支已经覆盖了 W。
3. 两层封装之外还缺什么：
   - **壁纸专属设置渗进普通组件**：`spCardBlurSigma`、`spCardSolidColor`、`isCardSolidMode()` 在 M 全无，却决定搜索框的长相。单包形态下要么让这些组件按外观模式去读「壁纸模式设置」，要么用能力开关。
   - **主题令牌来源不对称**：W 的 `CyberColors.titleWhite` / `descColor` 是读 SP 的 getter，M 是常量，而 W 的页面直接用这两个名字。要先在 `app_colors.dart` 票里统一令牌来源，否则整体取 W 写法的页面在合并版里颜色会变。
   - **自定义字体色的键不一致**：W 一对键，M 四个键。双包形态只需做一次键迁移；单包形态下壁纸模式要占一对自己的存储位，M 的分外观设计可以直接扩展。
4. 对决策的含义：本票没有「不能」封装的文件，10 个里 6 个是纯漂移或格式，可以按 ADR-0003 直接收敛。阻力不在页面，而在主题令牌和壁纸专属设置这两项跨文件基础设施上，支持先停在双包形态、把这两项理顺后再评估单包。
