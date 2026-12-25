# 零散改动与单侧更全的 43 个文件：确认差异性质与取舍

Type: research
Status: claimed
Blocked by: —

## Question

这 43 个文件的差异要么两边都只有零散几行，要么一侧基本是另一侧的超集。逐个确认差异到底是什么（功能漂移 / 修复 / 仅注释或格式 / 外壳相关），并按规则给出取舍。重点不是逐行读，而是把「看起来小、其实改了行为」的挑出来。

一、两边都只有零散改动（27 个）：agent/agent_capability、base/base_state_widget、base/cron_parse、base/ui/app_corner、base/ui/empty_widget、base/ui/hsl_color_picker、base/ui/keyboard_dismiss_observer、base/ui/liquid_glass_shapes、base/ui/loading_widget、base/ui/progress_ring_loader、base/ui/sort_nav_button、base/ui/sort_triangle、base/ui/tree/tree_node、base/userinfo_viewmodel、json.jc、module/appkey/appkey_viewmodel、module/config/config_detail_page、module/env/env_viewmodel、module/icloud/icloud_file_page、module/others/update/check_update_bean、module/subscribe/subscribe_viewmodel、module/task/task_viewmodel、utils/floating_clock_service、utils/language_utils、utils/login_helper、utils/ql_debug_log、utils/share_utils。

二、一侧更全（7 个，括号里是更全的一侧）：agent/agent_session_store（主题版）、base/ui/cyber/cyber_slide_action（壁纸版）、base/ui/g2_text_field（主题版；票面原写 base/，实际在 base/ui/ 下）、base/ui/log_scroll_button（主题版）、base/ui/spring_sheet（主题版）、module/config/config_actions（壁纸版）、module/env/env_bean（主题版）。

三、带外壳类别但差异很小或一侧更全（9 个）：module/appkey/appkey_detail_page（121 行，壁纸版更全）、module/others/file_directory_page（壁纸版更全）、base/ui/container_reveal（主题版更全）、base/commit_button、base/ui/confirm_dialog、base/ui/glow_sheet、base/ui/page_tap_origin、module/others/scripts/script_download_page、module/task/intime_log/intime_history_log_page。

（以上都在 `lib/` 下，省略了 `.dart` 后缀。）

特别关注：`agent/agent_session_store` 两边 meta 版本号不同（4 与 5），主题版多 `_legacyKeyOf`；`module/others/update/check_update_bean` 关系到应用内更新检测；`utils/floating_clock_service`、`module/task/task_viewmodel` 涉及轮询（项目规定所有 Timer.periodic 轮询用 PauseableTimerMixin）。
