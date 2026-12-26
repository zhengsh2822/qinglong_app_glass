# 06: 脚本、配置、订阅、应用管理

**What to build:** 脚本相关页面、配置、订阅、应用管理在两个包里各像合并前的版本，两版各自的功能修复都在。

**Blocked by:** 02

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **任务 06 甲（脚本）**
  - `lib/module/others/scripts/script_page.dart`（外壳合并；07 §3.1）、`script_detail_page.dart`（外壳合并，以主题版为底；07 §3.12）、`script_edit_page.dart`（以主题版为底；07 §3.13）、`script_add_page.dart`（以主题版为底；02 §22）、`script_code_detail_page.dart`（以主题版为底；02 §23）、`script_download_page.dart`（以主题版为底；03 §—）、`script_history_page.dart`（外壳合并；07 §3.5）、`script_upload_page.dart`（以主题版为底；07 §3.9）、`folder_add_page.dart`（以主题版为底；07 §3.19）
  - `lib/base/ui/script_image_preview_page.dart`（取壁纸版；07 §3.32）
  - `lib/base/upload_script_widget.dart`（外壳合并，以主题版为底；10 §3.16）
- **任务 06 乙（配置、订阅、AppKey 和它们共用的控件）**
  - `lib/module/config/config_page.dart`（外壳合并；07 §3.7）、`add_config_page.dart`（外壳合并；06 §3.13）、`config_detail_page.dart`（以主题版为底；03 §—）、`config_edit_page.dart`（以主题版为底；02 §20）、`config_actions.dart`（两边合并，以主题版为底；03 §3.11）
  - `lib/module/subscribe/subscribe_page.dart`（外壳合并；06 §3.1）、`subscribe_detail_page.dart`（两边合并；06 §3.7）、`add_subscribe_page.dart`（外壳合并；05 §3.3）、`subscribe_viewmodel.dart`（取壁纸版；03 §—）
  - `lib/module/appkey/appkey_page.dart`（外壳合并；06 §3.5）、`add_appkey_page.dart`（外壳合并；06 §3.8）、`appkey_detail_page.dart`（以主题版为底；03 §—）、`appkey_viewmodel.dart`（取壁纸版；03 §—）
  - `lib/base/ui/highlight/selectable_code_view.dart`（外壳合并，以主题版为底；02 §11）、`lib/base/ui/selector_sheet.dart`（外壳合并；06 §3.12）、`lib/base/ui/glass_segmented_tab.dart`（外壳合并；06 §3.6）、`lib/base/ui/search_cell.dart`（外壳合并；01 §6）

- [ ] 脚本、配置、订阅、应用的列表页和它们的详情、新增、编辑页按清单处理
- [ ] 订阅详情和配置文件删除后返回上一页；各页释放控制器等主题版一侧的功能点保留
- [ ] 订阅页赛博下的取色跟随自定义字色
- [ ] 上传脚本的入口按包选卡片和路由
- [x] `flutter analyze` 0 问题；`flutter test` 全过；两个包各看这些页面
