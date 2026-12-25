# 无外壳标记的其余 25 个差异文件：功能漂移、两种写法还是外壳差异

取证方式：`git diff --no-index --unified=3`；小文件另做「去注释、去空白、统一引号和尾逗号」的正文比对；历史用 `git log -S`。M = 主题版（`merged`），W = 壁纸版（`wall_ref`），行号写法 `M:文件:行`。

## 总体印象

25 个文件里真正的外壳差异有 7 个，而且全是「一层背景」或「一种控件」级别的薄差异：3 个页面的 Scaffold 背景、代码视图的一层 `ColoredBox`、导航栏背景层、6 个输入框容器，外加一个主题令牌文件（`app_colors.dart`）。其余 18 个是漂移或格式：5 个纯注释或格式（去掉注释、空白、引号和尾逗号后正文逐字相同），13 个是与外壳无关的漂移，其中两边各有对方没有的改动的有 4 个。最值得注意的漂移是壁纸版 2026-08-04 的 `rawResponse` 修复（切换 Node / Linux 镜像源）始终没有回流到主题版，而主题版的「删除依赖 10 分钟超时」「当前代码块预解析」也没有进壁纸版。标记扫描在本票又漏了四类写法：页面写死的 `backgroundColor: Colors.transparent`、`GlassTextField`、主题版一侧「跟随主题色的实色背景」、壁纸版独有的 `GlassAppBarContainer` 和读 SP 的令牌 getter。

## 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 风险 |
| --- | --- | --- | --- | --- | --- |
| `lib/base/http/http.dart` | 功能漂移（两边各有新增） | 两边合并 | — | — | 低 |
| `lib/base/http/api.dart` | 功能漂移（两边各有新增）+ 格式 | 两边合并 | — | — | 低 |
| `lib/base/ql_app_bar.dart` | 外壳差异 | 外壳合并 | 导航栏背景层：主题渐变或白色实色加 1px 白边 ↔ 毛玻璃容器 `GlassAppBarContainer` | 能 | 中 |
| `lib/base/cupertino_sheet.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/app_colors.dart` | 外壳差异（主题令牌来源） | 外壳合并 | 令牌来源：常量 ↔ 读 SP 的 getter；另有 3 个常量值两边不同 | 能 | 中 |
| `lib/base/ui/blur_effect.dart` | 功能漂移（W 的圆角曲线，类无调用方） | 取壁纸版 | — | — | 无 |
| `lib/base/ui/animated_edit_mode_overlay.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/cyber/cyber_slidable.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/elastic_reorder_list.dart` | 功能漂移 + 同一功能两种写法 | 两边合并 | — | — | 低 |
| `lib/base/ui/enable_widget.dart` | 功能漂移（M 重设计徽章） | 取主题版 | — | — | 低 |
| `lib/base/ui/highlight/selectable_code_view.dart` | 功能漂移 + 外壳差异 | 外壳合并（以主题版为底） | 代码视图背景层：跟随主题色的实色 ↔ 无 | 能 | 中 |
| `lib/base/ui/log_ascii_art_preview_page.dart` | 同一功能两种写法（圆角曲线） | 取壁纸版 | — | — | 低 |
| `lib/base/ui/log_image_preview_page.dart` | 同一功能两种写法（圆角曲线） | 取壁纸版 | — | — | 低 |
| `lib/base/ui/log_text_view.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |
| `lib/base/ui/radar_scan_view.dart` | 功能漂移 | 取主题版 | — | — | 低 |
| `lib/base/ui/running_widget.dart` | 同一功能两种写法 | 取主题版 | — | — | 低 |
| `lib/base/ui/selectable_chip.dart` | 功能漂移 + 同一功能两种写法 | 两边合并 | — | — | 低 |
| `lib/base/ui/tree/utilities.dart` | 同一功能两种写法 | 取主题版 | — | — | 低 |
| `lib/module/code_editor/codemirror/io.dart` | 功能漂移 | 取主题版 | — | — | 低 |
| `lib/module/config/config_edit_page.dart` | 外壳差异 + 功能漂移 | 外壳合并（以主题版为底） | 页面背景：跟随主题色的实色 ↔ 透明 | 能 | 中 |
| `lib/module/others/dependencies/dependency_bean.dart` | 功能漂移（W 判空更严） | 取壁纸版 | — | — | 低 |
| `lib/module/others/scripts/script_add_page.dart` | 外壳差异 + 同一功能两种写法 | 外壳合并（以主题版为底） | 页面背景：主题默认色 ↔ 透明 | 能 | 低 |
| `lib/module/others/scripts/script_code_detail_page.dart` | 外壳差异 + 同一功能两种写法 | 外壳合并（以主题版为底） | 页面背景：主题默认色 ↔ 透明 | 能 | 低 |
| `lib/module/task/add_task_page.dart` | 外壳差异 | 外壳合并（以主题版为底） | 6 个输入框：裸 `TextField` ↔ `GlassTextField` | 能 | 低 |
| `lib/utils/icloud_utils.dart` | 仅注释或格式 | 取主题版 | — | — | 低 |

决定分布：取主题版 10、取壁纸版 4、两边合并 4、外壳合并 7。

## 逐文件要点

### 1. `lib/base/http/http.dart`（M 1450 行 / W 1465 行）

- 判定：功能漂移，两边各有新增。以 W 的 `put` 为底（它是 M 的超集），再补回 M 独有的两处。
- W 独有：`put` 增加形参 `rawResponse`（W:http.dart:372），为真时跳过 JSON 解码、按 HTTP 状态码判定成功（W:391-400），流式响应的接收超时也算成功（W:425-427）；`put` 的两处重试会透传 `rawResponse` 与 `receiveTimeout`（W:413-415, 436-438），M 的重试把 `receiveTimeout` 丢了（M:389-395, 406-412）。提交 b885a84（2026-08-04）。
- W 独有：`resetExitLoginFlag()` 同时清 `pendingExitLogin`（W:860-863），M 只清 `pushedLoginPage`（M:846-848）；`decodeResponse` 的业务失败分支带回 `extra`（W:1303，提交 659b4d5，2026-11-24）。
- M 独有：`uploadFile` 的重试保留 `onSendProgress` 与 `sendTimeout`（M:717-724, 735-742），W 的重试把它们丢了（W:744, 755）；`exceptionHandler` 的 JSON 错误分支带回 `extra`（M:1132，提交 c4f1eda，2026-11-23）。
- 两个 `extra` 是同一个功能（脚本历史版本）落在不同分支：M 在 HTTP 报错分支，W 在业务码失败分支。读它的只有 `script_edit_page` 和 `add_task_page`，两处都留更全。
- 非流式路径两边等价：M 恒传 `Options(receiveTimeout: receiveTimeout)`（M:379），W 不传 `options`，都回落到 Dio 的全局 30 秒（两边 http.dart:70）。
- 疑点：无。

### 2. `lib/base/http/api.dart`（M 1411 行 / W 1419 行）

- 判定：功能漂移，两边各有新增，合成一份。
- M 独有：`delDependency` 的回退分支带 `receiveTimeout: 10 分钟`（M:api.dart:1311-1323，提交 ab34e05，2026-11-03），W 不带（W:1287-1301）。
- W 独有：`updateNodeMirror`、`updateLinuxMirror` 调 `put` 时带 `rawResponse: true` 和 5 分钟超时（W:1165-1172, 1187-1194），M 的同名接口不带（M:1155-1161, 1173-1179）。`updateDependenceProxy`、`updatePythonMirror` 两边都不带。
- `rawResponse` 的调用链（回答票面的问题）：全工程只有上面两处传 `rawResponse: true`（W:api.dart:1169, 1191），上游调用方是 `dependency_setting_page.dart`（M:153-165）。这不是壁纸版独有的功能：主题版有同样 4 个接口和依赖设置页，缺的是 2026-08-04 那次修复（提交 b885a84，标题「修复依赖设置保存失败 - rawResponse流式响应」）。主题版里这两个接口的流式响应会走普通 JSON 解码（M:http.dart:384），落进 `decodeResponse` 的格式异常兜底（M:1291 起）。
- 其余是格式：`taskLogDetail`（M:927-932 ↔ W:927-938）、`dependencyLog`（M:1125 ↔ W:1133）只是引号和折行不同。
- 疑点：主题版切换 Node / Linux 镜像源是否真的表现为保存失败，没有真机验证；合并后建议实测一次。

### 3. `lib/base/ql_app_bar.dart`（M 189 行 / W 171 行）

- 判定：外壳差异。W 用的 `GlassAppBarContainer` 不在标记表里，M 侧的 `AppleColors.bgPrimary` 也没被事实表记到。
- M：`AppBar` 先存成变量（M:127），外面再包一层 `Container` 画主题色的 `appBarBg()` 渐变，白色主题下改成实色 `bgPrimary` 加 1px 白边（M:174-187）；因为要 `ref`，类是 `ConsumerStatefulWidget`（M:12）。
- W：直接返回 `AppBar`（W:125），`flexibleSpace` 里放 `GlassAppBarContainer`（W:167；类定义在 W:base/ui/glass_card.dart:271，M 全工程没有这个类），所以只是 `StatefulWidget`（W:10）。
- 标题、账号页共享转场、空白区域手势两边逐字相同，只有注释的详略和位置不同；W 的 `primary: true` 是默认值。
- 合并做法：通则取 W 的骨架，但 M 一侧必须保留外层 `Container` 那一段（放进 `!kWallpaperEdition`），并把类改回带 `ref` 的写法，否则主题包丢失跟随主题切换的导航栏背景。
- 封装覆盖：能。这是全部页面共用的导航栏入口，背景层只有一个槽位。

### 4. `lib/base/cupertino_sheet.dart`（M 183 行 / W 186 行）

- 判定：仅注释或格式。两个 hunk 都是 `isCyber` 三目的折行方式不同（M:35-42, 120-124 ↔ W:35-44, 121-126）。
- 复核：去掉注释、空白、引号和尾逗号后两边正文完全相同。文件里的 `isCyber` 三目两边逐字一致，不构成外壳差异。
- 疑点：无。

### 5. `lib/base/app_colors.dart`（M 113 行 / W 125 行）

- 判定：外壳差异，是主题令牌来源的不同，不是零散样式。
- W：`CyberColors.titleWhite` / `descColor` 是读 SharedPreferences 的 getter，键是 `spPrimaryTextColor` / `spSecondaryTextColor`，未设置时回落 FFFFFF / 9A9A9A（W:61-73，从 W 初始提交起就这样）；新增卡片描边 `cardStroke`（W:57，提交 25fa77a，2026-09-07）；`AppleColors.radiusInput = 24.0`（W:91）。
- M：这两个是常量 F0F0F0 / 8D8D8D（M:55, 58），自定义字体色另走 `themeProvider` 的四个 `spCyber*` / `spTheme*` 键（M:theme.dart:152-164）；新增 `AppleColors.bgPage`（M:85，`theme.dart:499, 930` 在用）；`radiusInput = 14.0`（M:76）。
- 两边互相不是子集：W 多 `cardStroke` 和 getter，M 多 `bgPage`。取 W 的写法后，`bgPage` 和 `radiusInput` 必须靠 `kWallpaperEdition` 三目保住主题包的值；`cardStroke` 可以无条件保留（M 里没人读它）。
- 与上一张票的衔接：01 票和 04 票整体取 W 写法的页面直接用这两个名字。合并版里它们必须是 getter：壁纸包读 SP，主题包返回 M 的常量。否则要么壁纸包退回固定色，要么主题包的标题色从 F0F0F0 变成 FFFFFF。
- 封装覆盖：能，差异全部集中在本文件。风险在编译：M 的 `base/ui/cyber/cyber_dialog.dart` 有 4 处在 `const TextStyle(...)` 里引用 `CyberColors.titleWhite`（M:348, 414, 487, 559），改成 getter 后这 4 个 `const` 要去掉。
- 疑点：W 的两个 SP 键在 M 不存在，键迁移归 `sp_const.dart` 那张票。

### 6. `lib/base/ui/blur_effect.dart`（M 118 行 / W 132 行）

- 判定：功能漂移，取壁纸版（W 是超集），实际影响为零。
- W：`GlassContainer` 增加 `cornerStyle` 参数，默认连续曲率（W:45-46, 57），装饰改用 `ShapeDecoration` + `appCornerBorder`（W:63-70, 75-78, 88-91），连续曲率时用 `ClipPath` + `ShapeBorderClipper` 裁剪（W:96-104）。提交 8dcf8fc（2026-11-26）。
- M：`BoxDecoration` + `BorderRadius` + `ClipRRect`（M:59-92）。
- `GlassContainer` 在两版都没有调用方（M、W 各只有定义处一次命中，`agent_page.dart` 里只是注释提到），所以这条差异不影响任何一个包的外观。
- 疑点：这个类两版都像死代码，是否顺带删掉请人工决定。

### 7. `lib/base/ui/animated_edit_mode_overlay.dart`（M 249 行 / W 251 行）

- 判定：仅注释或格式，取主题版。
- 唯一的文字差别在文件头注释：W 写「300ms」（W:11-12），但两边代码都是 260ms（M:116, 118 ↔ W:118, 120）；M 的注释已改成 260ms（M:11-12），与代码一致。W 另多一句「（同步主题版最终定稿）」（W:117）。
- 其余是一处构造参数折行和空行；去掉注释、空白、引号和尾逗号后两边正文完全相同。
- 疑点：无。

### 8. `lib/base/ui/cyber/cyber_slidable.dart`（M 161 行 / W 157 行）

- 判定：仅注释或格式，取主题版。
- 唯一的代码差别是 `Builder` 的嵌套位置：M 把 `Builder` 包在按钮 `Container` 外面（M:90），W 放在 `Container` 里面、`Material` 外面（W:106）。两种写法里 `buttonContext` 都在 `Slidable` 子树内，`Slidable.of(buttonContext)?.close()` 行为相同。
- 裁剪用的 `ClipPath` + `appCornerBorder` 两边相同（M:46-49 ↔ W:46-47），所以不是圆角漂移。其余是折行和注释：M 多解释了一句「内层 InkWell 手势竞争必胜外层 GestureDetector」（M:114-118）。
- 疑点：无。

### 9. `lib/base/ui/elastic_reorder_list.dart`（M 704 行 / W 708 行）

- 判定：功能漂移叠加两种写法。两边合并：以 M 为底，只把浮起装饰换成 W 的写法。
- M：`_scroll` / `_ownsScroll` 用 `late final`（M:125-126，提交 85eae2f，2026-12-02）；W 是 `late` 加 `= false` 初值（W:127-128，同日手工同步，提交 92fde1a）。功能相同，M 的写法更严。
- W：拖拽浮起的卡片用 `ShapeDecoration` + `appCornerBorder(radius: 18)`（W:638-639），M 是 `BoxDecoration` + `BorderRadius.circular(18)`（M:634-635）。提交 8dcf8fc（2026-11-26）。
- 疑点：取 W 的圆角后，主题包拖拽时浮起卡片的圆角曲线从圆弧变成连续曲率，是轻微外观变化，需人工确认（见文末第 4 条）。

### 10. `lib/base/ui/enable_widget.dart`（M 42 行 / W 41 行）

- 判定：功能漂移，取主题版。
- M：`StatusWidget` 徽章是胶囊形，圆角 999、内边距 8/2、字号 11、字重 500、边框色带 0.35 透明度（M:22-38），是提交 bd7c5f6（2026-08-20）的重设计。
- W：仍是旧样式，字号 9、内边距 3、边框原色（W:23-37）；2026-12-04 的提交 dec84c1 只把圆角从 2 改成 9，没有同步 M 的其余改动。
- 疑点：04 票的 `dependency_page.dart` 整体取 W，那里的状态徽章用的是 W 的旧样式。合并后用 M 的徽章，依赖页的徽章会比壁纸版现在的大一圈，是否接受需人工确认（用例数 M 11 处、W 12 处）。

### 11. `lib/base/ui/highlight/selectable_code_view.dart`（M 314 行 / W 304 行）

- 判定：功能漂移叠加外壳差异。W 一侧只是 M 功能的子集，按例外以主题版为底。
- M 独有的修复：预解析列表包含当前块（M:258，提交 d9f9dfd，2026-12-02，注释写明「当前块必须包含在内，否则首帧不解析时当前块永远不会高亮」）；W 只预解析前后块（W:252），没有这条修复。
- 外壳：M 给代码视图包了一层跟随主题色的 `ColoredBox`（M:67, 157, 248-249，读 `themeColor.codeBgColor()`）；W 没有这一层，直接是 `CopyableSelectionArea` 包 `ListView`（W:244-245）。这是标记扫描没覆盖的写法：主题版一侧「跟随主题色的实色背景」。
- 壁纸包不能照搬 M 这一层：W 的 `codeBgColor()` 返回的仍是实色（W:theme.dart:848, 898），照搬会在壁纸上盖一块黑底。
- 封装覆盖：能，就是 `build` 开头一个背景槽位，按 `kWallpaperEdition` 分流。
- 疑点：M 的文件头注释比 W 详细（M:25-26），一并保留。

### 12. `lib/base/ui/log_ascii_art_preview_page.dart`（M 139 行 / W 141 行）

- 判定：同一功能两种写法（圆角曲线），取壁纸版。
- W：白底卡片用 `ShapeDecoration` + `appCornerBorder(radius: 12)`（W:50-52）；M 用 `BoxDecoration` + `BorderRadius.circular(12)`（M:48-50）。提交 8dcf8fc（2026-11-26）。
- 疑点：主题包外观的轻微变化需人工确认，见文末第 4 条。

### 13. `lib/base/ui/log_image_preview_page.dart`（M 156 行 / W 157 行）

- 判定：同第 12 条，取壁纸版。W:33-35 用 `appCornerBorder(radius: 16)`，M:32-34 用 `BorderRadius.circular(16)`，同一个提交 8dcf8fc。
- 疑点：同第 12 条。

### 14. `lib/base/ui/log_text_view.dart`（M 347 行 / W 338 行）

- 判定：仅注释或格式，取主题版。4 个 hunk 都是 `TextStyle`、函数调用、三目的折行方式不同。
- 复核：去掉注释、空白、引号和尾逗号后两边正文完全相同。文件里的 `isCyber ? CyberColors.cyan : primaryColor` 两边逐字一致。
- 疑点：无。

### 15. `lib/base/ui/radar_scan_view.dart`（M 307 行 / W 312 行）

- 判定：功能漂移，取主题版。
- M：百分比大字多了「非空字符串」的判断（M:278，提交 b489c98，2026-08-18），避免渲染空 `Text`；W 只判 `!= null`（W:282）。
- W：`RadarScanPainter` 多一个字段 `showProgressText`（W:25, 32，提交 a21d616，2026-08-26），但全工程没有地方读它，也没有调用方传过它，是死字段。另有一处文件末尾换行。
- 疑点：无。

### 16. `lib/base/ui/running_widget.dart`（M 52 行 / W 47 行）

- 判定：同一功能两种写法，取主题版。
- 颜色来源：M 统一走 `themeProvider.primaryColor`（M:17-20，注释写明赛博模式下返回 cyan、参与主题切换的颜色过渡）；W 是 `isCyber ? CyberColors.cyan : primaryColor`（W:17-18）。赛博模式下结果相同，M 的写法还覆盖浅色和白色主题。
- `RepaintBoundary` 的位置：M 包在整个徽章外面（M:20，提交 05bddb4，2026-08-12），W 只包 `LoadingWidget`（W:37，提交 a58977e，2026-08-05）。和 01 票的 `notify.dart` 是同一对提交，同样按主题版处理。
- W 的文字多写了 `fontFamily: 'MiSans'`（W:41），与 W 的全局主题字体重复（W:theme.dart:505），可以不带。
- 疑点：无。

### 17. `lib/base/ui/selectable_chip.dart`（M 99 行 / W 105 行）

- 判定：功能漂移叠加两种写法。两边合并：以 M 为底，圆角换成 W 的写法。
- M：强调色和未选中文字色都走 `themeProvider`（M:38-46），未选中且可用时的图标、文字色用 `customSecondaryTextColor`（M:79-81, 89-91）。W 的强调色写死三目（W:39），未选中色用 `CyberColors.descColor`（W:84 等）。在 W 里两者读的是同一个 SP 键，所以是同一功能的两种写法；M 的写法覆盖三种外观。
- W：容器用 `ShapeDecoration` + `appCornerBorder(radius: 10)`（W:62-63），M 用 `BoxDecoration` + `BorderRadius.circular(10)`（M:64-66）。提交 3f8a5af（2026-11-06，标题「同步主题版 G2 连续曲率」）。
- 疑点：M 在 2026-11-06 也做过「全项目接入 G2 连续曲率」（3521ae2），但漏了这个组件；圆角改动是否带进主题包需人工确认，见文末第 4 条。

### 18. `lib/base/ui/tree/utilities.dart`（M 677 行 / W 674 行）

- 判定：同一功能两种写法，取主题版。
- `toRGBA` 在 M 里把三个通道 clamp 到 0–255（M:643-648，提交 0e9a012，2026-11-07 的 analyze 清零），W 直接取整（W:643-645）。`Color` 的分量本来就在 0–1，两种写法输出相同，M 只是更稳。
- 疑点：无。

### 19. `lib/module/code_editor/codemirror/io.dart`（M 191 行 / W 184 行）

- 判定：功能漂移，取主题版。
- M 多一个 `dispose()`，把 WebView 的 controller 引用置空，注释写明是为了避免 JS Channel 和 HttpClientAdapter 累积（M:72-77，提交 df84d79，2026-07-31）。W 没有，其余逐字相同。
- 疑点：无。

### 20. `lib/module/config/config_edit_page.dart`（M 408 行 / W 383 行）

- 判定：外壳差异叠加功能漂移。外壳只有一行，其余是 W 更新，所以以主题版为底逐项叠加，不整体取 W。
- 外壳：M 的 Scaffold 背景是 `themeColor.codeBgColor()`（M:102），W 写死 `Colors.transparent`（W:102，从 W 初始提交起）。属于透明色替换，标记扫描没覆盖到。
- 漂移（取 W）：退出确认弹窗 W 已换成公共的 `showConfirmDialog`（W:111-119，提交 1f33488、fd38821），M 还是一段内联的 `showCupertinoDialog` + `AlertDialog`（M:111-147），文案里还多一个冒号（M:122）。M 自己的 `showConfirmDialog` 签名与 W 相同（两边 confirm_dialog.dart:278），可以直接换。
- 漂移（取 W）：读剪贴板之后立刻检查 `!mounted`（W:295），M 把检查放在 `try` 之后（M:340）。中间那段代码不碰 `context`，行为等价，W 的更稳。
- 保留 M：三处 `catch (_) {}`（M:311, 338, 406）比 W 的 `catch (e) { /* ignore */ }` 规范；W 的 `PopupMenuItem` 折行有残缺（W:176-181）。
- 封装覆盖：能。壁纸包的透明背景可以由主题层的 `scaffoldBackgroundColor` 统一给（01 票第 6 条），这一行只需在非壁纸包保留 M 的写法。

### 21. `lib/module/others/dependencies/dependency_bean.dart`（M 56 行 / W 64 行）

- 判定：功能漂移，取壁纸版。与 01 票 `dependency_viewmodel.dart` 取壁纸版的结论一致：W 的 `fromJson` 更严，M 没有需要保留的东西。
- W：逐字段显式转型（`as String?` / `as int?`），`created`、`timestamp` 判空后再转，`log` 兼容 null、`List<dynamic>`、`List<String>`（W:26-49）。从 W 初始提交起就这样。
- M：直接赋值，`json['log'].cast<String>()` 在 `log` 为 null 或含非字符串元素时会抛异常（M:26-38，提交 648c259，2026-07-31）。
- 疑点：无。

### 22. `lib/module/others/scripts/script_add_page.dart`（M 129 行 / W 149 行）

- 判定：外壳差异叠加同一功能两种写法。W 一侧没有 M 缺的功能，以主题版为底反向叠加。
- 外壳：W 的 Scaffold 写死 `backgroundColor: Colors.transparent`（W:72，从 W 初始提交起），M 不写、用主题默认色（M:51-52）。
- 两种写法（取 M）：语言判定 M 已抽成公共的 `LanguageUtils.fromFileName`（M:42；M 全工程 7 个文件在用），`.json` 映射到 json，另支持 `.yml`（M:utils/language_utils.dart:12-19）。W 这一页还留着本地的 `getLanguageType`（W:48-67），`.json` 被映射成 shell；W 里这样的本地副本分布在 4 个文件。
- 退出确认框的文案 W 多一个逗号（W:85），更通顺，可以顺手带上。其余是 import 顺序和两行判断的先后，行为相同。
- 封装覆盖：能。壁纸包的透明背景可以由主题层统一给，这一行不需要留在页面里。

### 23. `lib/module/others/scripts/script_code_detail_page.dart`（M 159 行 / W 178 行）

- 判定：同第 22 条，外壳合并，以主题版为底。
- 外壳：W 的 Scaffold 写死透明（W:78），M 用主题默认色。
- 两种写法（取 M）：M 用 `LanguageUtils.fromFileName`（M:138），W 是本地 `getLanguageType`（W:40-59, 157），问题同第 22 条。
- 其余：还原确认框的回调两边只是两个判断的先后和是否标 `async` 不同（M:83-86 ↔ W:103-106），行为相同；import 顺序不同。
- 封装覆盖：能，同第 22 条。

### 24. `lib/module/task/add_task_page.dart`（M 526 行 / W 509 行）

- 判定：外壳差异，是标记扫描漏掉的 `GlassTextField`。W 一侧只是换了输入框容器，功能是 M 的子集，以主题版为底反向叠加。
- M：名称、命令、定时规则、附加规则、排队时限、重启补跑回看共 6 个输入框用裸 `TextField`，并显式挂可复制菜单（M:113, 135, 155, 192, 272, 293）。M 的历史里这一页从未用过 `GlassTextField`。
- W：同样 6 个换成 `GlassTextField`，`hintText` 逐个对应，没有丢参数（W:112, 132, 150, 185, 262, 280）。M 多写的 `autofocus: false` 是默认值。
- 封装覆盖：能。抽一个输入框入口，壁纸包返回 `GlassTextField`，其余返回裸 `TextField` 加可复制菜单。两版的 `GlassTextField` 都内置同一个菜单（M:glass_text_field.dart:82，W:127），换容器不丢功能，与 01 票 `add_env_page.dart` 的结论相同。

### 25. `lib/utils/icloud_utils.dart`（M 421 行 / W 416 行）

- 判定：仅注释或格式，取主题版。
- 差别只有 import 顺序、折行风格、`catch (_) {}` 与 `catch (e) { /* ignore */ }` 的写法，以及 M 在 `asyncConfig` 的 `catch` 上多一句说明（M:106-108）。去掉注释、空白、引号、尾逗号并统一 catch 变量名后，两边正文完全相同。

## 给「继续或停在双包」判断的证据

1. 标记扫描在本票又漏了四类外壳写法，建议并入 01 票的补充标记后重扫：
   - 页面写死 `backgroundColor: Colors.transparent`（`config_edit_page.dart`、`script_add_page.dart`、`script_code_detail_page.dart`）。
   - `GlassTextField` 换掉裸 `TextField`（`add_task_page.dart` 6 处）。
   - 主题版一侧「跟随主题色的实色背景」：`themeColor.codeBgColor()`（M:config_edit_page.dart:102、M:selectable_code_view.dart:157）和 `themeColor.appBarBg()`（M:ql_app_bar.dart:174-188）。事实表「主题版外壳标记」一列对这几个文件是空的。
   - W 独有的类名 `GlassAppBarContainer`（W:ql_app_bar.dart:167）和读 SP 的令牌 getter（W:app_colors.dart:61-73），都不在标记表里。
2. 外壳形态分布：7 个外壳文件全是薄差异。背景层 5 个（导航栏、代码视图、3 个页面），输入框 1 个，令牌 1 个。没有一个涉及路由或转场，也没有壁纸专属设置（如 `spCardBlurSigma`）渗入。封装覆盖全部是「能」。
3. 两层封装之外还缺什么：
   - 主题令牌来源不对称（`app_colors.dart`）。这是 7 个文件里唯一不靠页面封装解决的：W 有 41 + 29 处直接读 `CyberColors.titleWhite` / `descColor`，M 有 27 + 10 处。合并版必须做成 getter，壁纸包读 SP、主题包返回常量；单包形态下 getter 要按运行时的外观模式分流，并给壁纸模式一对自己的存储位。
   - 壁纸版的「透明」写在页面里而不是主题里。本票 3 个页面里有 2 个是 W 写死 `Colors.transparent`。双包形态下靠主题层就能覆盖；单包形态下如果保留这些行，切到浅色外观时页面仍是透明的。建议阶段 2 约定「页面不写死背景，由主题层决定」。
4. 对决策的含义：本票没有给单包形态增加阻力，外壳差异比 01、04 票的页面薄得多，需要先定的仍然只是令牌来源（与 01 票第 3 条是同一个问题）。另有一组与外壳无关、但会改变主题包外观的漂移需要用户先定口径：连续曲率圆角，涉及 5 个文件（`blur_effect.dart` 的类无调用方，实际生效的是 `elastic_reorder_list.dart`、`log_ascii_art_preview_page.dart`、`log_image_preview_page.dart`、`selectable_chip.dart`）。要么按「取更全的一边」无条件采用，主题包这 4 处的圆角曲线略有变化；要么也按 `kWallpaperEdition` 分流，保持主题包外观与合并前一致。
