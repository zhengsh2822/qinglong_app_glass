# 03: 登录与账号

**What to build:** 登录页、切换账号页、改密页在两个包里各像合并前的版本；主题包拿到壁纸版在登录流程上的修复。

**Blocked by:** 02

**Status:** code-done（2026-12-26。代码按清单完成，`flutter analyze` 0 问题、`flutter test` 全过；需要装机或真实账号才能确认的验收项没有打勾，装机核对见 08）

**Files（逐文件，括号里是清单的决定和研究文件的出处；「以主题版为底」= 清单决定带括号）：**

- **本任务的文件**
  - `lib/module/login/login_page.dart`（外壳合并；04 §3）
  - `lib/module/others/change_account_page.dart`（外壳合并；05 §3.6）
  - `lib/module/others/update_password_page.dart`（外壳合并；06 §3.11）
  - `lib/utils/login_helper.dart`（取壁纸版；03 §—）
  - `lib/module/others/sort_account_page.dart`（外壳合并；07 §3.14）
  - `lib/module/update_max_account_page.dart`（外壳合并，以主题版为底；07 §3.25）
  - `lib/base/commit_button.dart`（外壳合并；03 §—）
  - `lib/base/http/http.dart`（两边合并；02 §1）
  - `lib/base/http/api.dart`（两边合并；02 §2）

- [ ] 登录页：主题包保留主题版写法，壁纸包是玻璃外壳；壁纸版的自动补地址前缀、空域名校验、空槽位按返回键展开账号页两个包都有
- [ ] 切换账号页、改密页同理；改密成功后用原始别名存历史账号
- [ ] 登录流程的守卫整理按清单落实
- [x] `flutter analyze` 0 问题；`flutter test` 全过；两个包各走一遍登录、切换账号、改密
