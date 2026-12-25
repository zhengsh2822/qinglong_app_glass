# 外壳差异·其余 32 个小页面：功能点与可封装性

Type: research
Status: claimed
Blocked by: —

## Question

与「最大的 4 个页面」那张票相同的 5 个问题，对象是其余 32 个带外壳差异的小页面（差异行数从 189 到 7，都在 `lib/` 下）。小文件可以写得简短，但每一个都要有结论。

本票原先的文件清单在写入时被截断，2026-12-26 用「149 个差异文件减去其余各票」重新算全，并把 16 个非页面文件拆到了票 10。

页面类：module/others/scripts/ 下的 script_page（189）、script_history_page（137）、script_upload_page（108）、script_detail_page（88）、script_edit_page（76）、folder_add_page（52）、script_image_preview_page（7，在 base/ui/ 下）；module/others/ 下的 login_log/login_log_page（172）、client_ip_page（171）、sort_account_page（64）、storage_retention_page（49）；module/others/dependencies/ 下的 add_dependency_page（143）、dependency_setting_page（91）；module/env/env_detail_page（134）；module/config/config_page（121）；module/task/ 下的 intime_log/intime_log_page（109）、intime_log/intime_dep_log_page（58）、intime_log/intime_subscribe_log_page（54）、task_detail/task_detail_page（45）、cron_triggers_page（22）、cron_instances_page（13）；module/dashboard/ 下的 dashboard_task_result_page（58）、dashboard_page（44）、schedule_anomalies_page（17）；module/webdav/webdav_page（89）；module/in_app_purchase_page（53）；module/icloud/icloud_page（39）；module/backup/ 下的 app_config_backup_page（28）、backup_hub_page（12）；module/update_max_account_page（24）；agent/ 下的 agent_settings_page（19）、agent_page（12）。

| 路径 | 差异行 | 类别 | 主题版独有行 | 壁纸版独有行 |
|---|---|---|---|---|
| module/others/scripts/script_page.dart | 189 | E | 21 | 18 |
| module/others/login_log/login_log_page.dart | 172 | D | 2 | 4 |
| module/others/client_ip_page.dart | 171 | B | 48 | 36 |
| module/others/dependencies/add_dependency_page.dart | 143 | D | 10 | 8 |
| module/others/scripts/script_history_page.dart | 137 | E | 14 | 9 |
| module/env/env_detail_page.dart | 134 | D | 4 | 7 |
| module/config/config_page.dart | 121 | E | 20 | 32 |
| module/task/intime_log/intime_log_page.dart | 109 | D | 17 | 20 |
| module/others/scripts/script_upload_page.dart | 108 | B | 20 | 19 |
| module/others/dependencies/dependency_setting_page.dart | 91 | B | 37 | 19 |
| module/webdav/webdav_page.dart | 89 | E | 10 | 7 |
| module/others/scripts/script_detail_page.dart | 88 | E | 14 | 26 |
| module/others/scripts/script_edit_page.dart | 76 | E | 17 | 27 |
| module/others/sort_account_page.dart | 64 | E | 13 | 10 |
| module/task/intime_log/intime_dep_log_page.dart | 58 | D | 6 | 16 |
| module/dashboard/dashboard_task_result_page.dart | 58 | E | 18 | 21 |
| module/task/intime_log/intime_subscribe_log_page.dart | 54 | D | 4 | 13 |
| module/in_app_purchase_page.dart | 53 | D | 6 | 10 |
| module/others/scripts/folder_add_page.dart | 52 | D | 13 | 18 |
| module/others/storage_retention_page.dart | 49 | B | 22 | 13 |
| module/task/task_detail/task_detail_page.dart | 45 | B | 10 | 10 |
| module/dashboard/dashboard_page.dart | 44 | E | 11 | 22 |
| module/icloud/icloud_page.dart | 39 | E | 9 | 11 |
| module/backup/app_config_backup_page.dart | 28 | E | 8 | 8 |
| module/update_max_account_page.dart | 24 | C | 11 | 8 |
| module/task/cron_triggers_page.dart | 22 | E | 8 | 8 |
| agent/agent_settings_page.dart | 19 | B | 4 | 3 |
| module/dashboard/schedule_anomalies_page.dart | 17 | E | 9 | 8 |
| module/task/cron_instances_page.dart | 13 | E | 7 | 4 |
| agent/agent_page.dart | 12 | D | 1 | 4 |
| module/backup/backup_hub_page.dart | 12 | E | 5 | 5 |
| base/ui/script_image_preview_page.dart | 7 | C | 3 | 4 |
