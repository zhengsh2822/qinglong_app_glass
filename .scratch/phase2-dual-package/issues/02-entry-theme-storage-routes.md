# 02: 入口、主题层、存储迁移、路由基础

**What to build:** 壁纸包一启动就是壁纸背景、透明的系统栏和壁纸版的外观；主题包保持原样。从任一版升级上来，外观值和字色都按 ADR-0007 处理。两个包各自用自己的页面转场，主题版一侧的转场修复不丢。

**Blocked by:** 01

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **主会话已做**
  - `lib/base/theme.dart`、`lib/main.dart`、`lib/base/routes.dart`、`lib/base/ui/app_page_route.dart`（新增，页面路由统一出口）、`lib/base/appearance_migration.dart`（新增）+ `test/appearance_migration_test.dart`、`lib/base/app_colors.dart`、`lib/base/sp_const.dart`
- **任务 02 甲（转场与容器）**
  - `lib/base/ui/card_transition_source.dart`（清单写「取壁纸版」，但封装覆盖是「不能」→ 按外壳合并；研究 10 §3.5）
  - `lib/base/ui/account_page_transition.dart`（外壳合并；10 §3.7）
  - `lib/base/ui/cyber/cyber_background.dart`（外壳合并；10 §3.12）
  - `lib/base/ui/blur_effect.dart`（取壁纸版；02 §6）
  - `lib/base/ui/loading_widget.dart`（取壁纸版；03 §3.3）
  - `lib/base/ui/selector_card.dart`（取壁纸版；10 §3.9）
  - `lib/base/ui/progress_ring_loader.dart`（取壁纸版；03 §3.4）
  - `lib/base/ui/elastic_reorder_list.dart`（两边合并；02 §9）
  - `lib/base/ui/selectable_chip.dart`（两边合并；02 §17）
- **任务 02 乙（输入框与通用控件）**
  - `lib/base/ui/glass_text_field.dart`（两边合并；10 §3.14）
  - `lib/base/ui/selection_follow_text_field.dart`（外壳合并，以主题版为底；10 §3.15）
  - `lib/base/ui/settings_widgets.dart`（外壳合并；10 §3.10）
  - `lib/base/ui/tag_chip.dart`（外壳合并；10 §3.11）
  - `lib/base/ql_app_bar.dart`（外壳合并；02 §3）

- [ ] 壁纸包恒为壁纸外观（阶段 2 的做法：运行时外观值仍是赛博值，壁纸层由 `kWallpaperEdition` 叠加；独立的新外观值和迁移在阶段 3 接线，见 ADR-0007 的 2026-12-26 备注），背景透明、系统栏透明、图标明暗按外观取；主题包的四套外观、跟随系统、毛玻璃开关都不变
- [ ] 首次启动迁移做成纯函数并有单元测试：从主题版升级、从壁纸版升级、全新安装、两版先后装过四种情况（阶段 2 只备好函数和测试，不接进启动流程）
- [ ] 字色令牌按包取值：壁纸包读壁纸版的两个键，主题包返回主题版的常量；主题包编译通过
- [ ] 路由表按包选路由类；壁纸包的二级页带模糊参数；主题包保留收回可打断续播；经典转场门控两个包都有
- [ ] 壁纸专属设置只在壁纸包里生效；壁纸文件内嵌进备份只在壁纸包里；备份不含 AI 会话，导入后清 AI 密钥缓存
- [x] `flutter analyze` 0 问题；`flutter test` 全过；两个包都能启动进首页
