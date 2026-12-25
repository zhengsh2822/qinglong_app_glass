# 零散改动与单侧更全的 43 个文件：确认差异性质与取舍

对应票：`issues/03-research-trivial-and-superset.md`。取证日期 2026-12-26，由主会话直接完成：先对 43 个文件做「去注释、去空白、统一引号和尾逗号」的正文比对（`tools` 外的一次性脚本，未落盘），再对有语义差异的文件看 `git diff --no-index -U0` 和上下文。只读两版源码，未运行任何构建，未写入本文件以外的任何文件。

记号：`M` = 主题版（`merged/lib/`），`W` = 壁纸版（`wall_ref/lib/`）；`M:file:行` 指主题版该文件行号。路径均相对 `lib/`。

## 1. 总体印象

43 个文件里有 17 个去掉注释、空白、引号、尾逗号后正文逐字相同（纯格式或注释），真正有语义差异的只有 26 个，语义差异合计约 150 行。没有一个是「看起来小、其实悄悄改了行为」的暗坑：会改变行为的 9 个都能从 diff 直接看出来，且方向清楚——主题版一侧多的是修复或清理（关闭越界指示器、模糊关闭时首帧不透明、`matchSearch`、`danger: true`、清旧会话键），壁纸版一侧多的是 `mounted` 守卫前移（5 个文件）和一个 `RepaintBoundary`。四个特别关注点都没有问题：AI 会话存储两版同布局、互相认得；更新检测逻辑逐字相同；两个轮询相关文件两版都没有裸 `Timer.periodic`；`releaseLogging` 两版目前实际上都是开着的。

事实表「更全的一侧」一列在本票多次指错方向（例如 `spring_sheet`、`container_reveal`、`env_bean` 被记成主题版更全是对的，但差异内容不是零散改动而是整段功能；`cyber_slide_action` 被记成壁纸版更全，实际只是一次等价重排加一个参数）。

## 2. 汇总表

| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 缺口层 | 风险 |
|---|---|---|---|---|---|---|
| lib/agent/agent_capability.dart | 仅格式（补花括号） | 取主题版 | — | — | — | 无 |
| lib/base/base_state_widget.dart | 同一功能两种写法（取色入口） | 取主题版 | — | — | — | 低 |
| lib/base/cron_parse.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/app_corner.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/empty_widget.dart | 同一功能两种写法（取色入口） | 取主题版 | — | — | — | 低 |
| lib/base/ui/hsl_color_picker.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/keyboard_dismiss_observer.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/liquid_glass_shapes.dart | 参数漂移（液态玻璃高光厚度） | 两边合并（按包分流） | — | — | — | 低 |
| lib/base/ui/loading_widget.dart | 壁纸版多 RepaintBoundary | 取壁纸版 | — | — | — | 低 |
| lib/base/ui/progress_ring_loader.dart | 圆角写法（连续曲率） | 外壳合并 | 面板容器圆角 BoxDecoration 对 ShapeDecoration | 能 | 无 | 低 |
| lib/base/ui/sort_nav_button.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/sort_triangle.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/tree/tree_node.dart | 同一功能两种写法（取色入口） | 取主题版 | — | — | — | 低 |
| lib/base/userinfo_viewmodel.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/json.jc.dart | 仅编码标记（BOM） | 取主题版 | — | — | — | 无 |
| lib/module/appkey/appkey_viewmodel.dart | 壁纸版 mounted 守卫前移 | 取壁纸版 | — | — | — | 低 |
| lib/module/config/config_detail_page.dart | 外壳差异（透明色替换） | 外壳合并（以主题版为底） | 页面背景 codeBgColor 对透明 | 能 | 无 | 低 |
| lib/module/env/env_viewmodel.dart | 壁纸版 mounted 守卫前移 | 取壁纸版 | — | — | — | 低 |
| lib/module/icloud/icloud_file_page.dart | 外壳差异（薄） | 外壳合并（以主题版为底） | 壁纸版多一行透明背景 | 能 | 无 | 低 |
| lib/module/others/update/check_update_bean.dart | 仅空行 | 取主题版 | — | — | — | 无 |
| lib/module/subscribe/subscribe_viewmodel.dart | 壁纸版 mounted 守卫前移 | 取壁纸版 | — | — | — | 低 |
| lib/module/task/task_viewmodel.dart | 壁纸版 mounted 守卫前移 | 取壁纸版 | — | — | — | 低 |
| lib/utils/floating_clock_service.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/utils/language_utils.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/utils/login_helper.dart | 壁纸版 mounted 守卫前移 + 复位标志前移 | 取壁纸版 | — | — | — | 中：登录流程，合并后要回归 |
| lib/utils/ql_debug_log.dart | 壁纸版临时诊断开关 + 日志目录不同 | 取主题版 | — | — | — | 低 |
| lib/utils/share_utils.dart | 版本专属内容（分享链接） | 两边合并（按包分流） | — | — | — | 中：套错版会引到另一个仓库 |
| lib/agent/agent_session_store.dart | 主题版多清理旧会话键；meta 版本号只写不读 | 取主题版 | — | — | — | 低 |
| lib/base/ui/cyber/cyber_slide_action.dart | 同一功能两种写法 + 参数（发光透明度） | 取主题版 | — | — | — | 低 |
| lib/base/ui/g2_text_field.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/log_scroll_button.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/spring_sheet.dart | 主题版多关闭越界指示器 | 取主题版 | — | — | — | 低 |
| lib/module/config/config_actions.dart | 壁纸版 mounted 守卫前移；主题版少一段冗余分支 | 两边合并（以主题版为底） | — | — | — | 低 |
| lib/module/env/env_bean.dart | 主题版多 matchSearch | 取主题版 | — | — | — | 低 |
| lib/module/appkey/appkey_detail_page.dart | 外壳差异 | 外壳合并（以主题版为底） | body 包 GlassPageBackground + Material 透明层 | 能 | 无 | 低 |
| lib/module/others/file_directory_page.dart | 外壳差异 | 外壳合并 | 2 处 WallpaperPageRoute 带模糊参数 | 不能 | 转场路由 | 中 |
| lib/base/ui/container_reveal.dart | 功能漂移（主题版多模糊关闭时的处理） | 取主题版 | — | — | — | 低 |
| lib/base/commit_button.dart | 外壳差异 | 外壳合并 | 1 处 WallpaperPageRoute | 不能 | 转场路由 | 低 |
| lib/base/ui/confirm_dialog.dart | 仅 import 顺序 | 取主题版 | — | — | — | 无 |
| lib/base/ui/glow_sheet.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/base/ui/page_tap_origin.dart | 仅注释 | 取主题版 | — | — | — | 无 |
| lib/module/others/scripts/script_download_page.dart | 外壳差异（薄） | 外壳合并（以主题版为底） | body 包 GlassPageBackground | 能 | 无 | 低 |
| lib/module/task/intime_log/intime_history_log_page.dart | 外壳差异 + 双向漂移 | 两边合并 | body 包 GlassPageBackground | 能 | 无 | 低 |

决定分布：取主题版 26、取壁纸版 6、两边合并 4、外壳合并 7。

## 3. 逐文件要点（只列有语义差异的；纯注释 / 格式的 17 个见汇总表）

### 3.1 lib/base/base_state_widget.dart、lib/base/ui/empty_widget.dart、lib/base/ui/tree/tree_node.dart
- M 用 `themeColor.descColor()` / `titleColor()`（`M:base_state_widget.dart:73,106`、`M:empty_widget.dart:19`、`M:tree_node.dart:185,189`），W 用 `customSecondaryTextColor` / `customPrimaryTextColor`（同行号）。两版都有这两个 getter（`M:theme.dart:152-165`、`W:theme.dart:44-53`），M 的 getter 未设置时回落到 `themeColor.descColor()`，而 M 的 `themeColor` 本身已跟随自定义字色（票 04）。同一功能两种写法，取主题版；W 写法在合并版里也能编译，值相同。
- 风险低。

### 3.2 lib/base/ui/liquid_glass_shapes.dart
- `glassSpecular` 的 `thickness`：M 5.0（`M:30-32`，注释「2026-12-22 与赛博统一到 5.0」）对 W 4.0（`W:30-32`，注释「按观感上调到 4.0」）。两版 HEAD 提交（同一天）都是在回退液态导航栏的折射参数，各自停在不同的值上，属于按各自背景分别调出来的视觉参数。
- 建议：按 `kWallpaperEdition` 分流，两个包各保持自己调好的值。见第 5 节第 1 条。

### 3.3 lib/base/ui/loading_widget.dart
- W 把无限循环的加载动画包进 `RepaintBoundary`（`W:19-24`，注释「隔离无限循环动画，避免向上冒泡触发父级重绘」），M 直接返回动画（`M:19-21`）。M 在部分调用点另包了 `RepaintBoundary`（如 `running_widget`），多包一层无副作用。取壁纸版。

### 3.4 lib/base/ui/progress_ring_loader.dart
- 浮层面板容器：M `BoxDecoration(borderRadius: BorderRadius.circular(18))`（`M:259-265`）对 W `ShapeDecoration(shape: appCornerBorder(radius: 18))`（`W:6,260-266`）。与票 02「连续曲率圆角是否带进主题包」是同一件事，跟随那一条的决定。

### 3.5 五个 mounted 守卫前移的文件
- `module/appkey/appkey_viewmodel.dart`（`M:48-56` 对 `W:49-57`）、`module/env/env_viewmodel.dart`（`M:33-120` 对 `W:34-118`）、`module/subscribe/subscribe_viewmodel.dart`（`M:27-127` 对 `W:28-125`）、`module/task/task_viewmodel.dart`（`M:47-348` 对 `W:48-350`）、`utils/login_helper.dart`（`M:49-60` 对 `W:49-58`）。
- 共同写法：W 把 `if (!context.mounted) return;` 提到 `await` 之后第一行，并删掉后面各分支里重复的判断。五个文件里 M 的每个分支本来也都判了 `mounted`（如 `M:appkey_viewmodel.dart:55`、`M:login_helper.dart:50,55,60`），所以这是等价整理，不是修复缺失。
- `login_helper` 还有一处：`resetExitLoginFlag()` 从 `loginSuccess` 末尾（`M:138-140`）提到开头（`W:101-102`，注释「允许下次 token 过期时再次触发静默刷新 / 跳转」）。两版都在 2026-08-01 各自加上这一句（M `9939a7b`、W `d9d0a8d`），中间没有提前返回，位置不影响结果。
- 取壁纸版。五个文件的行为都不变；`login_helper` 涉及登录流程，稳妥起见合并后回归一遍登录、token 过期、老版本面板三条路径。

### 3.6 lib/utils/ql_debug_log.dart
- `releaseLogging`：M false（`M:17`）对 W true，注释「临时诊断：删除中徽章不显示排查」（`W:17`）。但 M 的 `main.dart:39` 在启动时把它设成 true，所以两版目前的 release 包都在落盘。
- 日志路径：M 应用内部文档目录 `getApplicationDocumentsDirectory()`（`M:38`）对 W 外部存储目录 `getExternalStorageDirectory()?.path ?? ''`（`W:38`）；后者在没有外部存储目录的设备上会退化成根目录 `/ql_debug.log`，写不进去。M 的更稳。
- 取主题版。开关的最终取值见第 5 节第 2 条。

### 3.7 lib/utils/share_utils.dart
- 分享文案里的下载链接指向各自的仓库：`qinglong_app_glass/releases`（`M:76`）对 `qinglong_app_glass_Wallpaper/releases`（`W:76`）。全库这类版本专属地址只有两处文件：这里和关于页（票 06：`M:about_page.dart:279,511,530` 对 `W:279,553,572`）。两处都要用 `kWallpaperEdition` 分开。

### 3.8 lib/agent/agent_session_store.dart
- 见 4.1。取主题版。

### 3.9 lib/base/ui/cyber/cyber_slide_action.dart
- `glowOpacity` 默认值：M 0.45（`M:48`）对 W 0.5（`W:48`）。视觉参数，见第 5 节第 1 条。
- W 给滑出按钮多套一层 `Builder` 取 `buildContext`（`W:79-89`）；M 直接用 `build` 方法的形参 `buildContext`（`M:53,83-87`）。两版都用位于 `Slidable` 子树内的 context，`Slidable.of(buildContext)?.close()` 行为相同。等价重排，取主题版。

### 3.10 lib/base/ui/spring_sheet.dart
- M 的 `_SheetScrollBehavior` 多一个 `buildOverscrollIndicator` 覆写，直接返回 child（`M:727-736`）：关闭 Android 12+ 的灰色拉伸 / 边缘发光（`M:725-736`），注释写明是用户反馈的「原生拉伸效果」，弹层自己已经用 `_handleScrollNotification` 做了整体橡皮筋位移。W 没有这段。取主题版；壁纸包的弹层底部不再出现那块灰色拉伸带。

### 3.11 lib/module/config/config_actions.dart
- W 在 `deleteConfigKey` 前读了 `isCyber`，然后 `isCyber ? showConfirmDialog(...) : showConfirmDialog(...)`，两个分支的参数逐字相同（`W:136-152`），是弹窗迁移留下的冗余；M 只有一个调用（`M:135-140`）。行为相同，取 M 的写法。
- W 在 `_deleteByTempTask` 里把 `if (!context.mounted) return false;` 提到 `await` 之后（`W:220` 对 `M:206-211`），并把 `id` 的声明并进赋值（`W:180-181` 对 `M:165-168`）。以主题版为底，只移植 `mounted` 守卫前移。

### 3.12 lib/module/env/env_bean.dart
- M 多 `EnvBean.matchSearch`（`M:159-168`，大小写不敏感，命中 name / value / remarks 任一字段），供环境变量页 5 处列表过滤共用（票 05）。W 没有。取主题版。

### 3.13 lib/base/ui/container_reveal.dart
- 容器展开时底色的渐入：M 在「模糊关闭（sigma = 0）」时保持首帧不透明（`M:119-130`，注释说明浅色模式会出现「深色药丸残影」），W 恒做 `Color.lerp` 渐入（`W:120`；`withBlur` 算出来但没用于底色，`W:138-140`）。W 恒有模糊层所以看不出问题，主题版有「毛玻璃效果」开关才会遇到。取主题版。

### 3.14 四个薄外壳页面
- `module/config/config_detail_page.dart`：M `backgroundColor: themeColor.codeBgColor()`（`M:49`）对 W `Colors.transparent`（`W:49`）。
- `module/icloud/icloud_file_page.dart`：W 多一行 `backgroundColor: Colors.transparent`（`W:25`）。
- `module/others/scripts/script_download_page.dart`：W 的 body 多包一层 `GlassPageBackground`（`W:59,78`）。
- `module/appkey/appkey_detail_page.dart`：W 的 body 多包 `GlassPageBackground`（`W:43-44,107`），并给权限 `Wrap` 套了 `Material(color: Colors.transparent)`（`W:73-75,83`）。
- 都以主题版为底；壁纸包的透明背景由主题层给，这几行不必留在页面里（地图 Notes 的约定）。

### 3.15 两个带路由的文件
- `module/others/file_directory_page.dart`：2 处 `ContainerPageRoute`（`M:48,59`）对 `WallpaperPageRoute(blurSigma: 6, blurTintColor: …)`（`W:49-54,62-70`）。
- `base/commit_button.dart`：1 处（`M:48` 对 `W:48`）。
- 归路由工厂（票 10），两层封装覆盖不到。

### 3.16 lib/module/task/intime_log/intime_history_log_page.dart
- ② 主题版必须保留：底部「删除」动作带 `danger: true`（`M:148`），W 没有（删完 `W:149`）——壁纸包的这个动作会变成红色危险样式。
- ③ 壁纸版独有：一处 `if (!mounted) return;`（`W:197`）；body 包 `GlassPageBackground`（`W:171` 对 `M:170`）。
- 两边合并；外壳部分两层够用。

## 4. 四个特别关注点的结论

### 4.1 AI 会话存储
- 两版的键布局相同：`<p>:meta`、`<p>:e:<i>`、`<p>:h:<i>`（`M:agent_session_store.dart:89-91` 对 `W:88-90`），`<p>` 以 `agent_session_v5_` 开头。`_purgeLegacyOnce` 两版逐字相同：进程内清一次 `agent_session_v3_*` / `agent_session_v4_*`（`M:102-113` 对 `W:97-108`）。
- meta 里的 `version` 只写不读：M 写 4（`M:324`），W 写 5（`W:311`），全文件再无读取处（只在文档注释 `M:30` / `W:29` 出现）。所以两版互相认得对方的会话。
- M 多 `_legacyKeyOf`（`M:93-95`）和 `_clearKey`（`M:285-301`）：清空会话时顺带删掉 v3 的单 key。W 的 `clear` 只删分块键和 meta（`W:275-286`）。
- 结论：壁纸版下存过 AI 会话的用户升级到合并版后，会话都在；主题版用户也不会丢。取主题版。合并版写 meta 时建议写 5（纯信息字段，与键前缀一致）。

### 4.2 应用内更新检测
- `check_update_bean.dart` 两版只差 3 个空行，解析与判断逻辑逐字相同。「去哪个仓库查更新」由关于页的地址决定（票 06），「分享出去的链接」由 `share_utils.dart` 决定（本票 3.7）。这两处按 `kWallpaperEdition` 分开后，两个包各自仍指向自己的仓库，不会被引到错误的更新包。

### 4.3 轮询
- `utils/floating_clock_service.dart` 两版去注释后正文逐字相同；`module/task/task_viewmodel.dart` 只差 `mounted` 守卫的位置。两个文件在两版里都没有直接写 `Timer.periodic`，也没有出现 `PauseableTimerMixin` 字样（轮询由别处实现）。没有任何一版在这两个文件里退回裸轮询。

### 4.4 诊断日志开关
- 两版目前实际上都开着：W 在 `ql_debug_log.dart:17` 写死 true，M 在 `main.dart:39` 启动时设 true，两处注释都写明是临时诊断。最终取值由用户定（第 5 节第 2 条）；无论取哪个，日志目录取 M 的内部文档目录。

## 5. 需人工确认的疑点

1. **两处按各版背景分别调出来的视觉参数**：液态玻璃高光厚度（5.0 对 4.0，`liquid_glass_shapes.dart`）和赛博滑出按钮的发光透明度（0.45 对 0.5，`cyber_slide_action.dart`）。选项 A：按 `kWallpaperEdition` 分流，两个包各保持自己调好的值（多两个三目）。选项 B：统一取主题版（符合 ADR-0003，但壁纸包的液态导航高光会从 4.0 变成 5.0，这是壁纸版最后一次提交刚调回来的值）。建议 A。
2. **临时诊断日志开关**（并入清单第 6 节「主题版的临时诊断开关」那一条）：合并版的 `releaseLogging` 取 false（release 不落盘），还是继续开着？
3. **按规则处理会带来的三处壁纸包可见变化**，请确认是否接受：弹层底部的系统灰色拉伸带消失（`spring_sheet`）；触发记录历史页的「删除」动作变成红色危险样式（`intime_history_log_page`）。两处都是主题版已有的表现。
