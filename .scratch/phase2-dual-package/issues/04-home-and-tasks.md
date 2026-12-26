# 04: 首页与任务

**What to build:** 首页、任务页、任务详情、新增任务、定时子页、实时日志、仪表盘在两个包里各像合并前的版本。

**Blocked by:** 02

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **本任务的文件**
  - `lib/module/home/home_page.dart`（两边合并；01 §3）
  - `lib/module/task/task_page.dart`（外壳合并；04 §4）、`lib/module/task/task_viewmodel.dart`（取壁纸版；03 §—）
  - `lib/module/task/add_task_page.dart`（外壳合并，以主题版为底；02 §24）
  - `lib/module/task/task_detail/task_detail_page.dart`（外壳合并，以主题版为底；07 §3.21）
  - `lib/module/task/cron_instances_page.dart`（外壳合并；07 §3.29）、`lib/module/task/cron_triggers_page.dart`（外壳合并；07 §3.26）
  - `lib/module/task/intime_log/intime_log_page.dart`（以主题版为底；07 §3.8）、`intime_history_log_page.dart`（两边合并；03 §3.16）、`intime_dep_log_page.dart`（以主题版为底；07 §3.15）、`intime_subscribe_log_page.dart`（以主题版为底；07 §3.17）
  - `lib/module/others/task_log/task_log_page.dart`（两边合并；06 §3.3）
  - `lib/module/dashboard/dashboard_page.dart`（外壳合并；07 §3.22）、`dashboard_task_result_page.dart`（外壳合并；07 §3.16）、`schedule_anomalies_page.dart`（外壳合并；07 §3.28）
  - `lib/base/ui/log_ascii_art_preview_page.dart`（取壁纸版；02 §12）、`lib/base/ui/log_image_preview_page.dart`（取壁纸版；02 §13）

- [ ] 任务页、任务详情、新增任务页按清单处理；任务详情删除后返回上一页两个包都有
- [ ] 实时日志的四个页面和仪表盘的三个页面按清单处理；三个实时日志页用统一的悬浮滚动按钮
- [ ] 任务日志页：搜索忽略大小写，带防抖、首屏预取、防重入；不带临时诊断日志
- [ ] 首页底部胶囊、列表拖拽排序等共用组件按清单处理
- [x] `flutter analyze` 0 问题；`flutter test` 全过；两个包各看这些页面
