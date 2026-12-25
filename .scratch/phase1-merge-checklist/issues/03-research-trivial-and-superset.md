# 零散改动与单侧更全的 43 个文件：确认差异性质与取舍

Type: research
Status: resolved
Blocked by: —

## Question

这 43 个文件的差异要么两边都只有零散几行，要么一侧基本是另一侧的超集。逐个确认差异到底是什么（功能漂移 / 修复 / 仅注释或格式 / 外壳相关），并按规则给出取舍。重点不是逐行读，而是把「看起来小、其实改了行为」的挑出来。

一、两边都只有零散改动（27 个）：agent/agent_capability、base/base_state_widget、base/cron_parse、base/ui/app_corner、base/ui/empty_widget、base/ui/hsl_color_picker、base/ui/keyboard_dismiss_observer、base/ui/liquid_glass_shapes、base/ui/loading_widget、base/ui/progress_ring_loader、base/ui/sort_nav_button、base/ui/sort_triangle、base/ui/tree/tree_node、base/userinfo_viewmodel、json.jc、module/appkey/appkey_viewmodel、module/config/config_detail_page、module/env/env_viewmodel、module/icloud/icloud_file_page、module/others/update/check_update_bean、module/subscribe/subscribe_viewmodel、module/task/task_viewmodel、utils/floating_clock_service、utils/language_utils、utils/login_helper、utils/ql_debug_log、utils/share_utils。

二、一侧更全（7 个，括号里是更全的一侧）：agent/agent_session_store（主题版）、base/ui/cyber/cyber_slide_action（壁纸版）、base/ui/g2_text_field（主题版；票面原写 base/，实际在 base/ui/ 下）、base/ui/log_scroll_button（主题版）、base/ui/spring_sheet（主题版）、module/config/config_actions（壁纸版）、module/env/env_bean（主题版）。

三、带外壳类别但差异很小或一侧更全（9 个）：module/appkey/appkey_detail_page（121 行，壁纸版更全）、module/others/file_directory_page（壁纸版更全）、base/ui/container_reveal（主题版更全）、base/commit_button、base/ui/confirm_dialog、base/ui/glow_sheet、base/ui/page_tap_origin、module/others/scripts/script_download_page、module/task/intime_log/intime_history_log_page。

（以上都在 `lib/` 下，省略了 `.dart` 后缀。）

特别关注：`agent/agent_session_store` 两边 meta 版本号不同（4 与 5），主题版多 `_legacyKeyOf`；`module/others/update/check_update_bean` 关系到应用内更新检测；`utils/floating_clock_service`、`module/task/task_viewmodel` 涉及轮询（项目规定所有 Timer.periodic 轮询用 PauseableTimerMixin）。

## Answer

2026-12-26 由主会话直接完成（没派子代理，为省 token）：先对 43 个文件做去注释、去空白、统一引号和尾逗号的正文比对，再看有语义差异的文件的 diff 和上下文。只读两版源码与 git 历史，未运行任何构建。完整结论见 [research/03-research-trivial-and-superset.md](../research/03-research-trivial-and-superset.md)。

决定分布：取主题版 26、取壁纸版 6、两边合并 4、外壳合并 7。外壳差异只有 8 个文件（封装覆盖「能」6 个、「不能」2 个——都是路由），其余是漂移或纯格式。

要点：

- **17 个文件纯注释或格式**（去掉注释、空白、引号、尾逗号后正文逐字相同），`check_update_bean.dart` 只差 3 个空行，`json.jc.dart` 只差一个 BOM。事实表把 `g2_text_field`、`log_scroll_button` 记成「主题版更全」，实际只是注释。
- **四个特别关注点都没有问题**：① AI 会话存储两版键布局相同、互相认得，meta 的 `version` 只写不读（主题版写 4、壁纸版写 5），两个方向升级都不会丢会话；主题版多一步「清空时顺带删 v3 单 key」→ 取主题版。② 更新检测逻辑逐字相同，去哪个仓库查由关于页和 `share_utils.dart` 的地址决定，这两处按 `kWallpaperEdition` 分开即可。③ 两个轮询相关文件两版都没有直接写 `Timer.periodic`，轮询代码逐字相同。④ `releaseLogging` 两版目前实际上都开着（壁纸版写死 true，主题版 `main.dart:39` 启动时设 true）。
- **主题版一侧多的**（都是修复或清理）：`spring_sheet` 关闭系统越界拉伸带；`container_reveal` 模糊关闭时首帧不透明；`env_bean` 的 `matchSearch`；`intime_history_log_page` 的删除动作 `danger: true`；`agent_session_store` 清旧键。
- **壁纸版一侧多的**：5 个文件（应用 / 环境变量 / 订阅 / 任务四个 ViewModel 和 `login_helper`）的 `mounted` 守卫提到 `await` 之后第一行（等价整理，主题版各分支本来也判了）；`loading_widget` 包 `RepaintBoundary`。
- **版本专属地址全库只有两处文件**：关于页（票 06）和 `share_utils.dart:76` 的分享链接。
- **留给票 09 请用户确认**：两处按各版背景分别调出来的视觉参数（液态玻璃高光厚度 5.0 对 4.0、赛博滑出按钮发光透明度 0.45 对 0.5）是按包分流还是统一取主题版，建议按包分流；临时诊断开关并入清单里已有的那一条；两处按规则处理后壁纸包的可见变化（弹层底部灰色拉伸带消失、历史日志页删除动作变红）。
- 2026-12-26 用户拍板后更新：视觉参数统一取主题版，`liquid_glass_shapes.dart` 由「两边合并（按包分流）」改为「取主题版」；连续曲率圆角带进主题包，`progress_ring_loader.dart` 由「外壳合并」改为「取壁纸版」。
