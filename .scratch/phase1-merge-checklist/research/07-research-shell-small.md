# 外壳差异·其余 32 个小页面：功能点与可封装性

对应票：`issues/07-research-shell-small.md`。取证日期 2026-12-26，只读两版源码与 git 历史得出，未运行任何构建。每个文件先看 `git diff --no-index --unified=3`，再用 `-w --unified=0` 的 hunk 做去空白、去注释的词级比对，把「整段缩进 / dart format 换行」与语义改动分开计数。主题版 HEAD `61eda81`（`lib/` 源码未改），壁纸版 HEAD `4627e0c`。

记号：`M` = 主题版（`merged/lib/`），`W` = 壁纸版（`wall_ref/lib/`，只读参照）。`M:文件:行` 指主题版该文件第 N 行，行号取自当前工作副本；小节内省略文件名时指该小节的文件。「无语义」= 只是缩进、换行、尾逗号、引号或 import 位置的变化。

## 1. 总体印象
32 个页面的外壳差异集中在四类：Scaffold 底色（13 个文件，五种写法）、body 多包一层 `GlassPageBackground`（13 个文件）、卡片容器换类（17 个文件）、路由换类（14 个文件、21 处 push，其中 12 处带 `blurSigma: 6` 和 `CyberColors.bg` 着色）。弹层蒙版在这批文件里没有差异：确认框两版都已经是 `showConfirmDialog`，只差按钮文案。实际差异比票面行数小得多：差异行里过半是 body 多包一层后的整段缩进和 dart format 换行（login_log 172 行里约 165 行、add_dependency 143 行里约 125 行、folder_add 52 行里约 48 行无语义）。壁纸版在多数页面仍保留 `isCyber ? CyberBackground(child: scaffold) : scaffold` 和 `isCyber ? … : AppleColors.*` 分支，在壁纸版里是死代码。

与外壳无关的漂移不多，方向很一致：几乎都是主题版一侧的修复没回流到壁纸版（`dispose` 释放控制器 4 处、订阅日志空态落地、依赖设置 needRelogin 中止、删除任务后返回上一页、`LanguageUtils.fromFileName` 公共化、三个日志页的 `LogScrollButton`）；壁纸版一侧只有三处小的（client_ip 的可编辑 / 锁定二态、add_dependency 的 `mounted`、dashboard_task_result 的 `id <= 0` 守卫）和两处确认按钮文案。所以 29 个「外壳合并」里有 10 个要以主题版为底逐项叠加，不能整体取壁纸版。壁纸版还留着几处主题版已清理的冗余（`isCyber` 双分支内容相同、空操作的三目），不必带回。另有三个页面的文案是版本专属（功能清单、备份说明），要按包分开。

## 2. 汇总表
| 路径 | 差异性质 | 决定 | 外壳形态 | 能否被统一封装覆盖 | 缺口层 | 风险 |
|---|---|---|---|---|---|---|
| module/others/scripts/script_page.dart | 外壳差异（其余为缩进换行） | 外壳合并 | 底色条件透明 ↔ 恒透明；body 包 GlassPageBackground；路由换类 ×2 | 部分 | 转场路由 | 低：无漂移 |
| module/others/login_log/login_log_page.dart | 仅缩进 + 外壳差异 | 外壳合并 | body 包 GlassPageBackground | 能 | 无 | 低：只多一层背景 |
| module/others/client_ip_page.dart | 外壳差异 + 功能漂移 + 标题不同 | 两边合并 | CyberBackground + bg2Color ↔ 透明 + GlassPageBackground；OtherPageCard ↔ GlassCard ×4；CupertinoTextField ↔ GlassTextField ×2 | 部分 | 色值字重令牌 | 中：标题、锁定态外观会变 |
| module/others/dependencies/add_dependency_page.dart | 外壳差异 + 两边各一行级修复 | 两边合并 | body 包 GlassPageBackground；裸 TextField ↔ GlassTextField | 能 | 无 | 低：两处修复可并存 |
| module/others/scripts/script_history_page.dart | 外壳差异 | 外壳合并 | 背景相同；手写 Container 卡 ↔ GlassListItemCard；路由换类 + 模糊 | 部分 | 转场路由 | 低：无漂移 |
| module/env/env_detail_page.dart | 仅缩进 + 外壳差异 | 外壳合并 | body 包 GlassPageBackground | 能 | 无 | 低：只多一层背景 |
| module/config/config_page.dart | 外壳差异 + 死代码 | 外壳合并 | CapsuleGlowCard ↔ 直写 OptimizedFrostedGlass（读 spCardBlurSigma）；色值字重写死；转场源加模糊；路由换类 | 部分 | 转场路由；壁纸专属设置；色值字重令牌 | 中：卡片读壁纸模式的存储键 |
| module/task/intime_log/intime_log_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | GlassPageBackground ×2；MaterialPageRoute ↔ WallpaperPageRoute；LogScrollButton ↔ 裸 FAB | 部分 | 转场路由 | 中：壁纸包悬浮按钮外观会变 |
| module/others/scripts/script_upload_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | body 包 GlassPageBackground；路由换类 | 部分 | 转场路由 | 低：只有 dispose 要保 |
| module/others/dependencies/dependency_setting_page.dart | 外壳差异 + 功能漂移（主题版修复） | 外壳合并（以主题版为底） | 主题默认底 ↔ 透明；OtherPageCard ↔ GlassCard；主题色 ↔ 写死 CyberColors | 部分 | 色值字重令牌 | 中：写死青色改走主题色 |
| module/webdav/webdav_page.dart | 外壳差异（其余为换行） | 外壳合并 | 背景相同；OtherPageCard ↔ GlassCard ×4 | 能 | 无 | 低：无漂移 |
| module/others/scripts/script_detail_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | CyberBackground 多 showGradient；路由换类 ×2（1 处带模糊） | 部分 | 转场路由 | 中：壁纸包会少一条分隔线 |
| module/others/scripts/script_edit_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | codeBgColor 实色 ↔ 透明；CyberBackground 多 showGradient；路由换类 + 模糊 | 部分 | 转场路由 | 低：漂移都在主题版一侧 |
| module/others/sort_account_page.dart | 外壳差异 | 外壳合并 | 底色条件透明 ↔ 恒透明；CapsuleGlowCard ↔ GlassListItemCard | 能 | 无 | 低：无漂移 |
| module/task/intime_log/intime_dep_log_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | body 包 GlassPageBackground；LogScrollButton ↔ 裸 FAB | 能 | 无 | 中：壁纸包悬浮按钮外观会变 |
| module/dashboard/dashboard_task_result_page.dart | 外壳差异 + 壁纸版一行守卫 | 外壳合并 | CyberColors.bg ↔ 透明；CapsuleGlowCard ↔ GlassCard；主题色 ↔ 写死 CyberColors；路由换类 + 模糊 | 部分 | 转场路由；色值字重令牌 | 低：漂移只有一行守卫 |
| module/task/intime_log/intime_subscribe_log_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | body 包 GlassPageBackground；LogScrollButton ↔ 裸 FAB | 能 | 无 | 中：壁纸包悬浮按钮外观会变 |
| module/in_app_purchase_page.dart | 版本专属文案 + 外壳差异 | 外壳合并（文案按包分开） | 无卡片 ↔ GlassCard；功能清单文案随版本 | 不能 | 页面内容随外观变化 | 中：合并后清单要用户定 |
| module/others/scripts/folder_add_page.dart | 仅格式 + 外壳差异 | 外壳合并（以主题版为底） | body 包 GlassPageBackground | 能 | 无 | 低：只有 dispose 要保 |
| module/others/storage_retention_page.dart | 外壳差异 + 壁纸版一处文案 | 外壳合并 | CyberBackground + bg2Color ↔ 透明 + GlassPageBackground；OtherPageCard ↔ GlassCard；CupertinoTextField ↔ GlassTextField | 部分 | 色值字重令牌 | 中：确认按钮文案二选一 |
| module/task/task_detail/task_detail_page.dart | 外壳差异 + 主题版未回流项 | 外壳合并（以主题版为底） | body 包 GlassPageBackground；路由换类 ×4（3 处带模糊） | 部分 | 转场路由 | 中：壁纸包删除后会多一次返回 |
| module/dashboard/dashboard_page.dart | 外壳差异 | 外壳合并 | CyberColors.bg ↔ 透明；CapsuleGlowCard ↔ 直写 OptimizedFrostedGlass（读 spCardBlurSigma）；路由换类 ×2 + 模糊 | 部分 | 转场路由；壁纸专属设置；色值字重令牌 | 中：卡片读壁纸模式的存储键 |
| module/icloud/icloud_page.dart | 外壳差异 | 外壳合并 | bg2Color ↔ 透明；OtherPageCard ↔ SettingsCard ×5；路由换类 + 模糊 | 部分 | 转场路由 | 低：无漂移 |
| module/backup/app_config_backup_page.dart | 版本专属文案 + 外壳差异 | 外壳合并（文案按包分开） | OtherPageCard ↔ GlassCard；备份说明文案随版本 | 不能 | 页面内容随外观变化 | 中：两版对备份范围说法相反 |
| module/update_max_account_page.dart | 外壳差异 + 壁纸版一处文案 | 外壳合并（以主题版为底） | 底色条件透明 ↔ 恒透明；裸 TextField ↔ GlassTextField | 能 | 无 | 低：只有 dispose 要保 |
| module/task/cron_triggers_page.dart | 外壳差异 | 外壳合并 | CyberColors.bg ↔ 透明；CapsuleGlowCard ↔ GlassCard ×2；路由换类 + 模糊 | 部分 | 转场路由 | 低：无漂移 |
| agent/agent_settings_page.dart | 外壳差异 | 外壳合并 | body 包 GlassPageBackground；OtherPageCard ↔ GlassCard ×4 | 能 | 无 | 低：无漂移 |
| module/dashboard/schedule_anomalies_page.dart | 外壳差异 | 外壳合并 | CyberColors.bg ↔ 透明；CapsuleGlowCard ↔ GlassCard；路由换类 + 模糊 | 部分 | 转场路由 | 低：无漂移 |
| module/task/cron_instances_page.dart | 外壳差异 | 外壳合并 | CyberColors.bg ↔ 透明；CapsuleGlowCard ↔ GlassCard | 能 | 无 | 低：无漂移 |
| agent/agent_page.dart | 外壳差异 | 外壳合并 | GestureDetector 内包 GlassPageBackground | 能 | 无 | 低：无漂移 |
| module/backup/backup_hub_page.dart | 版本专属文案 + 外壳差异 | 外壳合并（文案按包分开） | OtherPageCard ↔ GlassCard；路由换类 ×2；一句文案随版本 | 部分 | 转场路由；页面内容随外观变化 | 低：只差一句文案 |
| base/ui/script_image_preview_page.dart | 同一功能两种写法（圆角曲线） | 取壁纸版 | BoxDecoration 圆角 ↔ ShapeDecoration + appCornerBorder | 能 | 无 | 低：与票 02 圆角问题同类 |

决定分布：外壳合并 29（其中以主题版为底 10、文案按包分开 3）、两边合并 2、取壁纸版 1；封装覆盖：能 13、部分 17、不能 2。
## 3. 逐文件要点
### 3.1 lib/module/others/scripts/script_page.dart（M 450 行 / W 443 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? Colors.transparent : null`（M:103）↔ 写死 `Colors.transparent`（W:102）；外层 `isCyber ? CyberBackground(child: scaffold) : scaffold` 两版相同（M:247 / W:248）。body：M:165-166 直接三元 ↔ W:164-166 包 `GlassPageBackground`（W:246 收尾）。路由 `ContainerPageRoute`（M:390、401）↔ `WallpaperPageRoute`（W:391、402，不带模糊参数）。无卡片、无色值差异。无语义：body 整段缩进与换行约 160 行（189 行里）。
**② 主题版一侧必须保留** 无独有功能：删除逻辑 M:426-441（分支内 `if (!context.mounted) return`，M:432）与 W:427-434（分支外 `if (!mounted) return`，W:427）等价。
**③ 壁纸版一侧独有** 同一功能的改写（单一 `api` 变量 + 三目，W:428-434），不是漂移。
**④ 漂移** 无。引号风格 M:207-208 ↔ W:207-208、import 位置 M:27-30 ↔ W:13、16、30 无语义。
**⑤ 能否被统一封装覆盖** 部分（骨架和 body 背景能收进 AppPage，路由类不行）；缺口层：转场路由。决定：外壳合并；风险：低。
### 3.2 lib/module/others/login_log/login_log_page.dart（M 169 行 / W 171 行）
**① 外壳差异形态** 只差 body：M:44-45 直接三元 ↔ W:44-46 `body: GlassPageBackground(child: …)`（W:143 收尾）。两版 Scaffold 都没写 `backgroundColor`，也都没有 `CyberBackground`（M:36-44 / W:36-44）。无语义：body 整段缩进约 165 行（172 行里）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无（import 位置 M:10-18 ↔ W:10-15 无语义）。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.3 lib/module/others/client_ip_page.dart（M 592 行 / W 579 行）
**① 外壳差异形态** 背景：`if (isCyber) body = CyberBackground(child: body)`（M:226-228）+ `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:231-234）↔ `Colors.transparent`（W:223）+ `KeyboardAvoidingView(child: GlassPageBackground(child: body))`（W:225）。卡片 `OtherPageCard.continuous`（M:243、275、354、458）↔ `GlassCard`（W:232 带 `sigma: 10`、264、347、454）。输入框 `CupertinoTextField(enabled: _editable, contextMenuBuilder: copyableEditableTextMenu, _globalFw)`（M:288-308、473-495）↔ `GlassTextField(hintText:)`（W:279-287、470-476）。列表左右边距 W:205-206 多出。标题 M:235「IP 与代理」↔ W:224「IP 设置」。
**② 主题版一侧必须保留** 全局字重 `_globalFw`（M:295、300、479、484）；输入框的统一文本选择菜单（壁纸版 `GlassTextField` 内置了菜单，W:glass_text_field.dart:127，但没有字重参数）。
**③ 壁纸版一侧独有** 可编辑 / 锁定二态：锁定时不显示禁用的输入框，改显示纯 `Text`（W:278-298）。
**④ 漂移** 标题是同一次 2.22 对齐里两边各自命名的（M 863c725、W 6f45e8b），用户可见；锁定态是同一功能两种写法。
**⑤ 能否被统一封装覆盖** 部分；缺口层：色值字重令牌。决定：两边合并；风险：中（标题二选一，主题包的锁定态外观会变）。
### 3.4 lib/module/others/dependencies/add_dependency_page.dart（M 165 行 / W 162 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:49-50 `KeyboardAvoidingView(child: SingleChildScrollView` ↔ W:46-47 中间多一层 `GlassPageBackground`（W:93 收尾）。输入框 `TextField(contextMenuBuilder: copyableEditableTextMenu, decoration: InputDecoration(hintText: …))`（M:109-116）↔ `GlassTextField(hintText:)`（W:106-112）。无路由、卡片差异。无语义：整段缩进与换行约 125 行（143 行里）。
**② 主题版一侧必须保留** `dispose()` 释放 `_nameController`（M:33-37）。
**③ 壁纸版一侧独有** 选完依赖类型先判 `if (mounted)` 再 `setState`（W:85-89）。
**④ 漂移** 两边各一处小修复，方向相反。枚举成员名 M:26 `DepedencyEnum.nodejs` ↔ W:27 `nodeJs`（定义在 dependency_viewmodel.dart M:272 / W:277-280，不在本票）。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：两边合并；风险：低。
### 3.5 lib/module/others/scripts/script_history_page.dart（M 364 行 / W 353 行）
**① 外壳差异形态** 背景两版相同（`isCyber ? Colors.transparent : null` M:347 / W:336；`isCyber ? CyberBackground(child: scaffold) : scaffold` M:362 / W:351）。路由 `ContainerPageRoute`（M:162）↔ `WallpaperPageRoute(blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50))`（W:163-170）。列表卡：手写 `Container(BoxDecoration(color: isCyber ? CyberColors.cardBg : AppleColors.bgPrimary …))` + `InkWell`（M:260-273）↔ `GlassListItemCard(margin: zero, padding: zero, onTap:)`（W:263-266）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无（M:302-305、340 ↔ W:295 只是尾逗号）。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并；风险：低。
### 3.6 lib/module/env/env_detail_page.dart（M 225 行 / W 231 行）
**① 外壳差异形态** 只差 body：M:41 `body: SingleChildScrollView(…)` ↔ W:42-43 `body: GlassPageBackground(child: …)`（W:108 收尾）；两版 Scaffold 都没写 `backgroundColor`。W:12 多 import 的 `glass_card.dart` 没有用到。无语义：整段缩进约 128 行（134 行里）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无：删除确认的守卫 M:124（`confirmed != true || !context1.mounted`）与 W:130-131（拆成两句）等价。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.7 lib/module/config/config_page.dart（M 329 行 / W 344 行）
**① 外壳差异形态** 背景两版相同（`isCyber ? CyberBackground(child: content) : content` M:232 / W:234，都没写 `backgroundColor`）。卡片：M:300-324 `CapsuleGlowCard.continuous → ClipPath(appCornerBorder) → Material → CardTransitionSource` ↔ W:299-338 `Container → CardTransitionSource(blurSigma: 6, blurTintColor: CyberColors.bg 50%) → OptimizedFrostedGlass(sigma: SpUtil.getDouble(spCardBlurSigma, defValue: 4)) → ShapeDecoration + appCornerBorder(side: CyberColors.cardStroke) → Material`，卡片与转场源的嵌套顺序两版相反。色值字重：`themeColor.titleColor()`（M:275）↔ `isCyber ? CyberColors.titleWhite : AppleColors.…`（W:277）；`FontWeight(ref.watch(textWeightProvider))`（M:278）↔ `isCyber ? null : FontWeight.w600`（W:279-280）。路由 M:136 ↔ W:138 `WallpaperPageRoute`（不带模糊参数）。无语义：方法挪位 M:76-94 ↔ W:103-121、M:246 ↔ W:249，换行约 12 行。
**② 主题版一侧必须保留** 全局字重（M:278）。
**③ 壁纸版一侧独有** W:339 `isCyber ? const SizedBox.shrink() : const SizedBox.shrink()`（空操作，死代码）。
**④ 漂移** 无功能漂移。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由；壁纸专属设置；色值字重令牌。决定：外壳合并；风险：中（卡片直写毛玻璃并读壁纸模式的 SP 键）。
### 3.8 lib/module/task/intime_log/intime_log_page.dart（M 339 行 / W 350 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`。主页 body：M:297-298 直接三元 ↔ W:307-308 `GlassPageBackground`（W:332 收尾）。「完整日志」内联页：`MaterialPageRoute` + 裸 `CupertinoScrollbar`（M:244-254）↔ `WallpaperPageRoute`（不带模糊参数）+ `GlassPageBackground(child: CupertinoScrollbar)`（W:244-256）。悬浮按钮 `LogScrollButton(active:, onTap:)`（M:272-284）↔ 裸 `FloatingActionButton(mini: true, elevation: 2)`（W:276-294）。无语义：约 15 行。
**② 主题版一侧必须保留** `LogScrollButton`（bd7c5f6 引入）；壁纸版仓库里有 `base/ui/log_scroll_button.dart`，但三个日志页都没用。
**③ 壁纸版一侧独有** 无。
**④ 漂移** 无：`_autoInstallTried` 字段挪位（M:70-73 ↔ W:194-197）、`if (!mounted)` 的大括号位置（M:189-191 ↔ W:188-189）等价。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并（以主题版为底）；风险：中（壁纸包的悬浮按钮会变成主题版的 `LogScrollButton`）。
### 3.9 lib/module/others/scripts/script_upload_page.dart（M 178 行 / W 180 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:49-50 `KeyboardAvoidingView(child: SingleChildScrollView` ↔ W:46-47 中间多一层 `GlassPageBackground`（W:93 收尾）。路由 `ContainerPageRoute`（M:135-137）↔ `WallpaperPageRoute`（W:140-141，不带模糊参数）。没有输入框容器差异（壁纸版也没 import `GlassTextField`）。无语义：约 95 行（108 行里）。
**② 主题版一侧必须保留** `dispose()`（M:29-34）。
**③ 壁纸版一侧独有** 无实质新增：W:115 把 `if (!context.mounted) return;` 提前，与 M:110 等价。
**④ 漂移** 仅主题版的 `dispose`。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并（以主题版为底）；风险：低。
### 3.10 lib/module/others/dependencies/dependency_setting_page.dart（M 470 行 / W 447 行）
**① 外壳差异形态** 背景：主题版 Scaffold 没写 `backgroundColor`（主题默认）↔ W:362 `Colors.transparent`。卡片 `OtherPageCard.continuous`（M:415、454）↔ `GlassCard`（W:390 带 `sigma: 10`、430）。色值：主题版取 `themeColor.titleColor()/descColor()/primaryColor` 并作参数下传（M:283-285、341-343、371-373、411-413）↔ 壁纸版写死 `CyberColors.cyan`（W:280、295、301、307、374、440、463）、`titleWhite`（W:401、419）、`descColor`（W:409）。列表左右边距 W:317-318 多出。全局字重 `_globalFw` 两版都有（M:42、280 / W:57）。
**② 主题版一侧必须保留** 保存循环里遇到 `needRelogin` 立即中止并单独提示（`abortDueToRelogin` M:180、194-198、245-250，5f02667）；`allSuccess` 多判 `results.isNotEmpty`（M:209）。
**③ 壁纸版一侧独有** W:259 单处写死 `fontFamily: 'MiSans'`；W:232-235 全部成功后再整体回写 `_orig*`（与两版都有的逐项回写 M:214-236 / W:205-227 重复）。
**④ 漂移** 主题版的 needRelogin 中止没回流到壁纸版；壁纸版这两处不必带（字体那处见第 5 节）。
**⑤ 能否被统一封装覆盖** 部分；缺口层：色值字重令牌。决定：外壳合并（以主题版为底）；风险：中（写死的青色改走主题色）。
### 3.11 lib/module/webdav/webdav_page.dart（M 748 行 / W 741 行）
**① 外壳差异形态** 背景两版相同（`Colors.transparent` M:132 / W:132；`isCyber ? CyberBackground(child: scaffold) : scaffold` M:172 / W:172）。只差卡片：`OtherPageCard.continuous`（M:180、310、342、479）↔ `GlassCard`（W:180、310、342、478）。无语义：换行约 80 行（89 行里）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.12 lib/module/others/scripts/script_detail_page.dart（M 340 行 / W 376 行）
**① 外壳差异形态** Scaffold 底色两版相同（M:242 / W:282）。外层 `isCyber ? CyberBackground(showGradient: false, child: scaffold) : scaffold`（M:316-318）↔ `CyberBackground(child: scaffold)`（W:356）；壁纸版的 `CyberBackground` 没有 `showGradient` 参数。路由 `ContainerPageRoute`（M:75、184）↔ `WallpaperPageRoute`（W:95；W:221-229 带 `blurSigma: 6` + `CyberColors.bg` 着色）。
**② 主题版一侧必须保留** 公共工具 `LanguageUtils.fromFileName`（M:309，utils/language_utils.dart:12-19）；大文本加载后让出一帧再 `setState` 并判 `mounted`（M:329-330 ↔ W:366 直接 `setState`）；操作表「删除」项的 `danger: true`（M:149）。
**③ 壁纸版一侧独有** W:109 多一条 `addDivider()`，与 W:112 相邻（支持历史版本的面板上出现两条连续分隔线）；W:172-196 删除确认的 `isCyber` 双分支内容完全相同。
**④ 漂移** 语言识别是同一功能两种写法：页内私有 `getLanguageType`（W:51-71）对主题版公共工具，主题版多认 `.yml`；其余是主题版清理过、壁纸版没跟。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并（以主题版为底）；风险：中（壁纸包会少一条分隔线）。
### 3.13 lib/module/others/scripts/script_edit_page.dart（M 418 行 / W 448 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? Colors.transparent : themeColor.codeBgColor()`（跟随主题色的实色，M:163-166）↔ `Colors.transparent`（W:183）。外层 `CyberBackground(showGradient: true)`（M:356-358）↔ 不带参数（W:372）。路由 `ContainerPageRoute`（M:393）↔ `WallpaperPageRoute` + 模糊参数 + `CyberColors.bg` 着色（W:421-429）。
**② 主题版一侧必须保留** `LanguageUtils.fromFileName`（M:66、335）；隐藏键盘后的 `if (!context.mounted) return;`（M:253）；退出确认去掉 `isCyber` 双分支（M:362-373，W:376-400 两分支内容相同）。
**③ 壁纸版一侧独有** 无。
**④ 漂移** 同 3.12：页内私有函数（W:153-173）把 `.json` 认成 `shell`，主题版认成 `json`。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并（以主题版为底）；风险：低。
### 3.14 lib/module/others/sort_account_page.dart（M 164 行 / W 160 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? Colors.transparent : null`（M:48）↔ `Colors.transparent`（W:48）；外层 `CyberBackground` 两版相同（M:104 / W:100）。列表卡 `CapsuleGlowCard.continuous` + `Material(borderRadius: 18)`（M:80-89）↔ `GlassListItemCard(margin:, sigma: 10)`（W:81-85）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.15 lib/module/task/intime_log/intime_dep_log_page.dart（M 160 行 / W 172 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:126 body ↔ W:135-136 `GlassPageBackground`（W:154 收尾）。悬浮按钮 `LogScrollButton`（M:102-105）↔ 裸 `FloatingActionButton`（W:104-122）。无路由差异。
**② 主题版一侧必须保留** `LogScrollButton`。
**③ 壁纸版一侧独有** 无。
**④ 漂移** 无：空态落地 M:81-87（在 if/else 之外）与 W:82-89（只在 else 内）效果等价。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并（以主题版为底）；风险：中（壁纸包的悬浮按钮外观会变）。
### 3.16 lib/module/dashboard/dashboard_task_result_page.dart（M 304 行 / W 312 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:112-115）↔ `Colors.transparent`（W:116）；外层 `CyberBackground` 两版相同（M:108 / W:111）。卡片 `CapsuleGlowCard.continuous`（M:197-199）↔ `GlassCard`（W:199）。色值：`primaryColor`（M:126、139）↔ `isCyber ? CyberColors.cyan : AppleColors.…`（W:127、140，W:137 多一个 `bool isCyber` 参数）；`themeColor.descColor()/titleColor()`（M:156、212、232、250、280、292）↔ `isCyber ? CyberColors.descColor / titleWhite`（W:158、213、234、254、288、303）。路由 `ContainerPageRoute`（M:86）↔ `WallpaperPageRoute` + 模糊参数 + 着色（W:87-91）。
**② 主题版一侧必须保留** 无（全局字重两版都有，M:95 / W:98）。
**③ 壁纸版一侧独有** `if (id <= 0) return;`，无效 id 不打开日志（W:85，6f45e8b）。
**④ 漂移** 仅壁纸版这一行守卫。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由；色值字重令牌。决定：外壳合并；风险：低。
### 3.17 lib/module/task/intime_log/intime_subscribe_log_page.dart（M 162 行 / W 170 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:127 body ↔ W:132-133 `GlassPageBackground`（W:152 收尾）。悬浮按钮 `LogScrollButton`（M:103-105）↔ 裸 `FloatingActionButton`（W:102-118）。无路由差异。
**② 主题版一侧必须保留** 连续 3 次取不到日志时 `content = ""` 落地空态并 `setState`（M:68、71；W:69-71 只置 `isRequest = false` 就 return，不落地空态）。
**③ 壁纸版一侧独有** 无。
**④ 漂移** 仅主题版的修复。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并（以主题版为底）；风险：中（壁纸包的悬浮按钮外观会变）。
### 3.18 lib/module/in_app_purchase_page.dart（M 140 行 / W 147 行）
**① 外壳差异形态** 卡片：`_buildSection` 返回裸 `Column`（M:85）↔ `GlassCard(margin: zero, padding: 15)`（W:88-91，W:110 收尾）。两版 Scaffold 都没写 `backgroundColor`。
**② 主题版一侧必须保留** 版本专属文案：「深色 / 浅色 / 白色三主题，切换带羽化过渡」（M:32）、「iOS 放大镜」（M:42）、「内置服务 / 远程服务」（M:49）、「拖拽排序、批量操作、超大脚本文件分享」在高级功能组（M:53）、「后台暂停轮询，省电省流量」（M:60）。
**③ 壁纸版一侧独有** 版本专属文案：「全局可更换壁纸：渐变/纯色/相册/网络，模糊/蒙层/自动切换」（W:35）、「页面转场：容器展开 / 经典右滑可切换」（W:50）、「兼容澎湃 OS」（W:62）、拖拽排序一条在核心特色组（W:40）。
**④ 漂移** 不是漂移，是功能清单随版本不同，要按 `kWallpaperEdition` 分开或重写。
**⑤ 能否被统一封装覆盖** 不能（卡片能换，文案是页面内容）；缺口层：页面内容随外观变化。决定：外壳合并（文案按包分开）；风险：中。
### 3.19 lib/module/others/scripts/folder_add_page.dart（M 110 行 / W 124 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:43 body ↔ W:40-41 `GlassPageBackground`（W:86 收尾）。输入框两版都是裸 `TextField`。无语义：dart format 换行与尾逗号约 48 行（52 行里，M:52-100 ↔ W:49-114）。
**② 主题版一侧必须保留** `dispose()`（M:23-28）。**③ 壁纸版一侧独有** 无。
**④ 漂移** 仅主题版的 `dispose`。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并（以主题版为底）；风险：低。
### 3.20 lib/module/others/storage_retention_page.dart（M 482 行 / W 467 行）
**① 外壳差异形态** 背景：`if (isCyber) body = CyberBackground(child: body)`（M:219-221）+ `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:224-227）↔ `Colors.transparent`（W:222）+ `GlassPageBackground`（W:224）。卡片 `OtherPageCard.continuous`（M:284、336）↔ `GlassCard`（W:267、320）。输入框 `CupertinoTextField(_globalFw)`（M:256-275）↔ `GlassTextField(hintText:)`（W:250-254）。列表左右边距 W:208-209 多出。
**② 主题版一侧必须保留** 全局字重（M:263、266）。
**③ 壁纸版一侧独有** 确认按钮文案 `confirmLabel: '确认清理'`（W:162）。
**④ 漂移** 仅这一处文案；M:165 `ok != true` 与 W:165 `!ok` 等价。
**⑤ 能否被统一封装覆盖** 部分；缺口层：色值字重令牌。决定：外壳合并；风险：中（按钮文案二选一）。
### 3.21 lib/module/task/task_detail/task_detail_page.dart（M 676 行 / W 681 行）
**① 外壳差异形态** 两版 Scaffold 都没写 `backgroundColor`；M:455 `body` ↔ W:460 `GlassPageBackground(child: body)`。路由 4 处：`ContainerPageRoute`（M:296、320、423、552）↔ `WallpaperPageRoute`（W:297-299、323-325、428、555-557，其中 3 处带模糊参数 + `CyberColors.bg` 着色）。
**② 主题版一侧必须保留** 删除定时任务后返回上一页（M:545-546，648c259 起就有）。
**③ 壁纸版一侧独有** 无：W:541-550 删除后停在详情页。
**④ 漂移** 「删除后返回」只在主题版。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并（以主题版为底）；风险：中（壁纸包删除后会多一次返回）。
### 3.22 lib/module/dashboard/dashboard_page.dart（M 2749 行 / W 2765 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:294-297）↔ `Colors.transparent`（W:297）；外层 `CyberBackground` 两版相同（M:290 / W:293）。卡片容器 `_buildCard`：`SizedBox + CapsuleGlowCard.continuous(padding: 16)`（M:1897-1904）↔ 直写 `OptimizedFrostedGlass(sigma: SpUtil.getDouble(spCardBlurSigma, defValue: 4), tintColor: Colors.transparent)` + `Container(clipBehavior: isCyber ? …, ShapeDecoration + appCornerBorder(side: CyberColors.cardStroke))`（W:1902-1920）。路由 2 处 `ContainerPageRoute`（M:555、1495）↔ `WallpaperPageRoute` + 模糊参数 + 着色（W:555-557、1497-1499）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无（裁剪与描边都属外壳）。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由；壁纸专属设置；色值字重令牌。决定：外壳合并；风险：中（卡片读壁纸模式的 SP 键）。
### 3.23 lib/module/icloud/icloud_page.dart（M 464 行 / W 471 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? Colors.transparent : themeColor.bg2Color()`（M:44-47）↔ `Colors.transparent`（W:44）；外层 `CyberBackground` 两版相同（M:387 / W:386）。卡片 `OtherPageCard.continuous`（M:62、101、184、275、359）↔ `SettingsCard`（W:59、98、181、272、358）。路由 `ContainerPageRoute`（M:441）↔ `WallpaperPageRoute` + 模糊参数 + 着色（W:442-446）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无（`_` → `e` 形参改名 M:126、304、421、461 无语义）。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并；风险：低。
### 3.24 lib/module/backup/app_config_backup_page.dart（M 181 行 / W 179 行）
**① 外壳差异形态** 卡片 `OtherPageCard.continuous(margin: zero, child: Padding(15))`（M:53-67）↔ `GlassCard(margin: zero, padding: 15)`（W:53-55）。背景两版相同（`backgroundColor` M:39 / W:39；`CyberBackground` M:95 / W:93）。
**② 主题版一侧必须保留** 版本专属说明：备份范围写「主题、字体、毛玻璃、单实例、WebDAV」「不含…AI 会话记录与京东 Cookie」（M:59-62），重启提示提「字体」（M:86、172）。
**③ 壁纸版一侧独有** 文案写「主题、壁纸、字体、模糊、卡片样式…」「会话记录」「不含青龙面板数据。」（W:58-61），重启提示提「壁纸」（W:84、170）。
**④ 漂移** 版本专属内容；两版对「AI 会话记录是否在备份里」的说法相反，实际备份范围是否不同未查清（备份逻辑不在本票文件内）。
**⑤ 能否被统一封装覆盖** 不能；缺口层：页面内容随外观变化。决定：外壳合并（文案按包分开）；风险：中（文案要与合并后的备份逻辑对上）。
### 3.25 lib/module/update_max_account_page.dart（M 135 行 / W 129 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? Colors.transparent : null`（M:48）↔ `Colors.transparent`（W:42）；外层 `CyberBackground` 两版相同（M:91 / W:83）。输入框 `TextField(contextMenuBuilder: copyableEditableTextMenu)`（M:68-79）↔ `GlassTextField(hintText:)`（W:62-71）。
**② 主题版一侧必须保留** `dispose()`（M:34-39）。
**③ 壁纸版一侧独有** `confirmLabel: "确实"`（W:107，1f33488 带入，疑似「确定」的错字）。
**④ 漂移** 仅这一处文案；M:116 与 W:109-110 的守卫等价。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并（以主题版为底）；风险：低。
### 3.26 lib/module/task/cron_triggers_page.dart（M 679 行 / W 677 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:293-296）↔ `Colors.transparent`（W:294）；外层 `CyberBackground` 两版相同（M:289 / W:290）。卡片 `CapsuleGlowCard.continuous`（M:431、595）↔ `GlassCard(margin: zero)`（W:429、594）。路由 `MaterialPageRoute`（M:525）↔ `WallpaperPageRoute` + 模糊参数 + 着色（W:522-524）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并；风险：低。
### 3.27 lib/agent/agent_settings_page.dart（M 918 行 / W 915 行）
**① 外壳差异形态** Scaffold 两版相同（`Colors.transparent`，M:375 / W:375，都没有 `CyberBackground`）；M:387 `KeyboardAvoidingView(child: …)` ↔ W:387 中间多一层 `GlassPageBackground`（W:775 收尾）。卡片 `OtherPageCard.continuous(margin: zero)`（M:397、621、652、743）↔ `GlassCard(padding: zero)`（W:397、620、650、740）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.28 lib/module/dashboard/schedule_anomalies_page.dart（M 512 行 / W 511 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:221-224）↔ `Colors.transparent`（W:224）；外层 `CyberBackground` 两版相同（M:217 / W:220）。卡片 `CapsuleGlowCard.continuous`（M:422-424）↔ `GlassCard(margin: zero)`（W:422）。路由 `MaterialPageRoute`（M:197）↔ `WallpaperPageRoute` + 模糊参数 + 着色（W:198-200）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由。决定：外壳合并；风险：低。
### 3.29 lib/module/task/cron_instances_page.dart（M 426 行 / W 421 行）
**① 外壳差异形态** Scaffold 底色 `isCyber ? CyberColors.bg : themeColor.bg2Color()`（M:243-246）↔ `Colors.transparent`（W:244）；外层 `CyberBackground` 两版相同（M:239 / W:239）。卡片 `CapsuleGlowCard.continuous`（M:332-334）↔ `GlassCard`（W:330）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.30 lib/agent/agent_page.dart（M 1077 行 / W 1081 行）
**① 外壳差异形态** Scaffold 背景三处两版相同（M:681、983、1068 / W:683、987、1072）。M:707 `child: Column(` ↔ W:709-710 `child: GlassPageBackground(child: Column(`，夹在 `GestureDetector` 和 `Column` 之间（W:803 收尾）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无（W:21 import 的 `glass_card.dart` 没用到）。
**④ 漂移** 无。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：外壳合并；风险：低。
### 3.31 lib/module/backup/backup_hub_page.dart（M 153 行 / W 153 行）
**① 外壳差异形态** 卡片 `OtherPageCard.continuous`（M:47）↔ `GlassCard`（W:47）。路由 2 处 `ContainerPageRoute`（M:59、81）↔ `WallpaperPageRoute`（W:59、81，不带模糊参数）。背景两版相同（`backgroundColor` M:33 / W:33；`CyberBackground` M:96 / W:96）。
**② 主题版一侧必须保留** 文案「账号 + 本地配置 + AI / 京东助手，未登录也能导入」（M:78）。
**③ 壁纸版一侧独有** 文案「账号 + 主题 / 壁纸 / 字体等本地配置，未登录也能导入」（W:81）。
**④ 漂移** 版本专属文案。
**⑤ 能否被统一封装覆盖** 部分；缺口层：转场路由；页面内容随外观变化。决定：外壳合并（文案按包分开）；风险：低。
### 3.32 lib/base/ui/script_image_preview_page.dart（M 339 行 / W 340 行）
**① 外壳差异形态** 卡片圆角 `BoxDecoration(borderRadius: BorderRadius.circular(14), boxShadow)`（M:282-285）↔ `ShapeDecoration(shape: appCornerBorder(radius: 14), shadows)`（W:283-286），与票 02 的两个日志预览页同类。背景两版相同（`backgroundColor` M:51 / W:52；`CyberBackground` M:70 / W:71）。
**② 主题版一侧必须保留** 无。**③ 壁纸版一侧独有** 无。
**④ 漂移** 同一功能两种写法（连续曲率圆角），是否带进主题包已在票 09 的待确认清单里。
**⑤ 能否被统一封装覆盖** 能；缺口层：无。决定：取壁纸版；风险：低。

## 4. 给「继续或停在双包」判断的证据
| 所在层 | 涉及文件数 | 两版写法 |
|---|---|---|
| Scaffold 底色 | 13 | 条件透明 `isCyber ? Colors.transparent : null`（3）或 `: bg2Color()`（1）、`isCyber ? CyberColors.bg : bg2Color()` + `if (isCyber) body = CyberBackground`（7）、`codeBgColor()` 实色（1）、主题默认未写（1）↔ 恒透明 `Colors.transparent` |
| body 包 GlassPageBackground | 13 | 主题版 body 直接是内容 ↔ 壁纸版多包一层（intime_log 另含内联的「完整日志」页） |
| 卡片容器 | 17 | OtherPageCard（8，其中 1 个换成 SettingsCard）、CapsuleGlowCard（7，其中 2 个直写 OptimizedFrostedGlass）、手写 Container（1）、无卡片（1）↔ GlassCard / GlassListItemCard / SettingsCard |
| 路由 | 14 | ContainerPageRoute（11 个文件）与 MaterialPageRoute（3 个文件）↔ WallpaperPageRoute，共 21 处 push，12 处带 `blurSigma: 6` + `blurTintColor: CyberColors.bg` 50% |
| 悬浮按钮 | 3 | LogScrollButton ↔ 裸 FloatingActionButton |
| 输入框容器 | 4 | 裸 TextField / CupertinoTextField ↔ GlassTextField |
| 色值与字重 | 3 | themeProvider ↔ 写死 CyberColors、`isCyber ? null : w600` |
| 弹层蒙版 | 0 | 无差异（确认框两版都是 `showConfirmDialog`，只差按钮文案） |
| 版本专属文案 | 3 | 功能清单 / 备份说明随版本 |

两层封装覆盖不到的部分：
1. 转场路由：14 个文件 21 处 push 的类名与模糊参数，另有 config_page 的 `CardTransitionSource` 容器转场（W:305-309，与卡片的嵌套顺序和主题版相反）；页面骨架层管不到导航调用，需要路由工厂这一层。
2. 壁纸专属设置渗进卡片：config_page W:315、dashboard_page W:1903 直写 `OptimizedFrostedGlass` 并读 `spCardBlurSigma`，不是 GlassCard。
3. 写死色值与字重：config_page W:277-280、dependency_setting W:280-463、dashboard_task_result W:127-303，以及 12 处路由的 `blurTintColor: CyberColors.bg`。
4. 全局字重丢失：壁纸版 `GlassTextField` 没有字重参数，client_ip（M:295、300、479、484）和 storage_retention（M:263）的 `_globalFw` 换容器后无处可去，要在组件层补。
5. 悬浮按钮：三个日志页的 `LogScrollButton` ↔ 裸 FAB，属于组件层，不在骨架或卡片两层里。
6. 版本专属文案：in_app_purchase、app_config_backup、backup_hub 的清单 / 说明要按包分流，封装管不到页面内容。
7. 主题版特有的背景参数 `CyberBackground(showGradient:)`（script_detail M:317、script_edit M:357），壁纸版的组件没有这个参数。

## 5. 需人工确认的疑点
1. client_ip_page 标题：取「IP 与代理」（主题版 863c725，和页面里的代理卡相符）还是「IP 设置」（壁纸版 6f45e8b）。取前者壁纸包标题变，取后者主题包标题变。
2. client_ip_page 代理地址锁定时的显示：保留壁纸版的「可编辑显示输入框、锁定显示纯文本」（W:278-298），主题包外观变；保留主题版的禁用输入框（M:288-308），壁纸包外观变。
3. 三个实时日志页的悬浮按钮：统一成主题版 `LogScrollButton`，壁纸包外观变；保留壁纸版裸按钮，主题包外观变。建议前者（壁纸版仓库里本来就有这个组件文件）。
4. task_detail_page 删除定时任务后是否返回上一页：主题版返回（M:545-546），壁纸版留在详情页（W:541-550），统一后必有一版行为变。
5. 确认框按钮文案：storage_retention_page 的「确认清理」（W:162）要不要替代默认的「确定」；update_max_account_page 的「确实」（W:107，疑似错字）建议直接丢弃改回默认，请确认。
6. in_app_purchase_page 功能清单：两版各有一版专属条目（壁纸、页面转场、澎湃 OS 兼容 / 三主题、后台暂停轮询）。合并包是两份清单按 `kWallpaperEdition` 分开，还是重写成一份包含两边能力的清单。
7. app_config_backup_page 与 backup_hub_page 的备份说明：两版对「AI 会话记录是否在备份里」说法相反（M:62 不含 / W:59 含）。合并后的文案要以合并后的备份逻辑为准，备份范围本身是否不同未查清（备份逻辑不在本票的 32 个文件里）。
8. dependency_setting_page 壁纸版 W:259 的 `fontFamily: 'MiSans'`：主题版没有这一行，是主题版有意删掉还是壁纸版新增，未查清。按「难分高下以主题版为准」处理，壁纸包这一行文字的字体会变。
9. script_image_preview_page 的连续曲率圆角：和票 02 的两个日志预览页、票 09 待确认的「圆角曲线是否带进主题包」是同一件事，这里按取壁纸版记，随那条一起定。
