# 05: 环境变量、依赖管理与扫描页

**What to build:** 环境变量页、依赖管理页、扫描页在两个包里各像合并前的版本；网络层的修复两个包都拿到。

**Blocked by:** 02

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **本任务的文件**
  - `lib/module/env/env_page.dart`（两边合并；05 §3.5）、`add_env_page.dart`（两边合并；01 §10）、`env_detail_page.dart`（外壳合并；07 §3.6）、`env_viewmodel.dart`（取壁纸版；03 §—）
  - `lib/module/others/dependencies/dependency_page.dart`（外壳合并；04 §2）、`add_dependency_page.dart`（两边合并；07 §3.4）、`dependency_setting_page.dart`（外壳合并，以主题版为底；07 §3.10）、`dependency_bean.dart`（取壁纸版；02 §21）、`dependency_viewmodel.dart`（取壁纸版；01 §7）
  - `lib/module/scan_page.dart`（两边合并；05 §3.1）
  - `lib/module/others/jdck/jdck_page.dart`（两边合并；05 §3.2）

- [ ] 网络层并入壁纸版的修复：切换 Node / Linux 镜像源不再把流式响应当成 JSON 解码；主题版的删除依赖超时保留
- [ ] 环境变量页：搜索统一用公共的匹配方法，关闭滑动操作不再重建列表，标题色按包取值
- [ ] 依赖管理、依赖设置、新增依赖、扫描页按清单处理；扫描页只留主题版算法并带防重入保护
- [ ] 状态徽章用主题版的重设计
- [x] `flutter analyze` 0 问题；`flutter test` 全过；主题包实测一次切换镜像源
