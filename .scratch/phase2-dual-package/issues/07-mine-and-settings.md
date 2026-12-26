# 07: 「我的」页与设置类页面

**What to build:** 「我的」页、设置、关于、字体设置、通知设置、内购、备份、iCloud、WebDAV、登录日志、IP 设置等页面在两个包里各像合并前的版本；版本专属内容绝不串。

**Blocked by:** 02

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **任务 07 甲（我的、设置、关于、字体、通知、内购、IP、AI 助手）**
  - `lib/module/setting_page.dart`（两边合并；05 §3.4）
  - `lib/module/others/other_page.dart`（外壳合并；04 §1）
  - `lib/module/others/about_page.dart`（外壳合并；06 §3.9）、`lib/utils/share_utils.dart`（两边合并，按包分流；03 §3.7）
  - `lib/module/others/text_size_page.dart`（两边合并；06 §3.4）
  - `lib/module/push_setting_page.dart`（外壳合并；06 §3.10）
  - `lib/module/in_app_purchase_page.dart`（外壳合并，文案按包分开；07 §3.18）
  - `lib/module/others/client_ip_page.dart`（两边合并；07 §3.3）
  - `lib/agent/agent_page.dart`（外壳合并；07 §3.30）、`lib/agent/agent_settings_page.dart`（外壳合并；07 §3.27）
- **任务 07 乙（备份、iCloud、WebDAV、登录日志、文件选择、存储策略）**
  - `lib/utils/app_config_backup.dart`（两边合并；10 §3.4）
  - `lib/module/backup/backup_hub_page.dart`（外壳合并，文案按包分开；07 §3.31）、`backup_restore_page.dart`（外壳合并；06 §3.2）、`app_config_backup_page.dart`（外壳合并，文案按包分开；07 §3.24）
  - `lib/module/others/file_directory_page.dart`（外壳合并；03 §—）
  - `lib/module/icloud/icloud_page.dart`（外壳合并；07 §3.23）、`icloud_file_page.dart`（外壳合并，以主题版为底；03 §—）
  - `lib/module/webdav/webdav_page.dart`（外壳合并；07 §3.11）
  - `lib/module/others/login_log/login_log_page.dart`（外壳合并；07 §3.2）
  - `lib/module/others/storage_retention_page.dart`（外壳合并；07 §3.20）

- [ ] 「我的」页和设置页按清单处理：壁纸包的壁纸设置、模糊调节入口在原位置；设置页主题版一侧的外观开关保留在主题包
- [ ] 关于页的仓库地址、介绍文案和分享链接按包分开；两个包的「检查更新」各指向自己的仓库
- [ ] 字体设置页以主题版为底，壁纸包隐藏分段、固定深色组；取色用共享的取色弹层
- [ ] 字体大小、通知设置、内购、备份、iCloud、WebDAV、登录日志、IP 设置、账号排序、存储策略等页面按清单处理
- [x] `flutter analyze` 0 问题；`flutter test` 全过；两个包各看这些页面
