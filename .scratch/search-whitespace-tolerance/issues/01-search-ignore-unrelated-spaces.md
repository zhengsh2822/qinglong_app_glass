# 搜索框对空格敏感，含无关空格时匹配不准或失败

Status: done（已修复并真机验证通过）
Priority: 待评估
Reported: 2026-12-29

## 问题类型

- **搜索能力增强 / 搜索输入清洗缺陷（跨页面一致性缺陷）**。
- 属于搜索关键词预处理不统一、容错能力不足的功能体验问题；同时多个列表页各自手写过滤逻辑，存在多份实现不一致的问题（后续修复需按规则做成统一搜索关键词规范化工具/函数并全局同步）。

## 复现条件

1. 进入带搜索框的列表页面（如「定时任务」「环境变量」「依赖管理」「订阅管理」「应用管理」「任务日志」等）。
2. 列表中已存在名称（或命令等被搜索字段）包含目标关键词 `Flash` 的条目，例如名称恰好为 `Flash` 或 `Flash脚本`（`Flash` 后面紧跟非空格字符）。
3. 在搜索框输入带有无关空格的 `Flash`：
   - 前导空格：` Flash`（如输入法光标前误带空格）；
   - 尾随空格：`Flash `（**最常见场景**：中文/英文输入法从候选栏点选 `Flash` 上屏时，输入法自动补一个尾随空格）；
   - 首尾都有空格：` Flash `；
   - 连续多个空格：如 `  Flash  `；
   - 附带场景：中间多余空格（如 `Fl  ash` 对比目标 `Flash`）、中文输入法打出的全角空格 `　Flash　`、纯空格输入 `   `（纯空格宜视为空查询，而不是把含空格的结果筛出来）。

## 实际表现

- 在**未做 `trim()` 的搜索页**（定时任务、环境变量、依赖管理、订阅管理、应用管理、任务日志）中，搜索框把原始 `searchText.text` 直接转小写后做 `contains(...)`：
  - 输入 `Flash ` 去匹配名称恰为 `Flash` 的条目时，`"flash".contains("flash ")` 为 false → **完全匹配失败，列表变空**；
  - 输入 ` Flash` 去匹配 `Flash脚本` 或带其它前缀的条目时，因多出的前导空格卡在词首 → **匹配失败或漏掉本应命中的条目，结果不准**；
  - 输入纯空格时不会等价于“未输入”，可能筛出名称里恰好含空格的少量条目（结果奇怪）或筛空。
- 各页表现不一致：脚本管理页（`script_page.dart`）首尾做了 `.trim()`，`" Flash "` 在该页能搜到，但换到环境变量或定时任务页同样输入又搜不到；并且所有页面目前都没有统一处理**全角空格**和**连续多余空格**。
- 同一关键词仅因带不带肉眼不注意的空格，搜索结果差异明显。

## 期望行为

- 搜索能**自动忽略/处理无关空格**，返回与规范关键词一致、准确的结果：
  - 输入 `" Flash "`、`"Flash "`、`"  Flash"` 时，搜索结果与输入 `"Flash"` 一致（前导、尾随空格自动忽略）；
  - 纯空格（全是空白字符）输入等价于未输入关键词，显示完整列表（或不做过滤），不出现诡异筛选结果；
  - 连续多余空格、全角空格得到合理兼容（全角空格 `　` 归一化处理）。
- **全局所有搜索入口行为一致**，不再出现“脚本页能搜到、环境变量页搜不到”的差异。
- 用户正常输入一个关键词后直接得到预期结果，不需要手动退格删空格。

## 代码线索与同类影响范围（只读检索记录，未改代码）

- 当前各搜索点写法不一致（全局索引结果）：
  - 定时任务 `lib/module/task/task_page.dart`：275-284 行（全选统计过滤）与 987 行（`final lowerSearch = widget.searchText.toLowerCase();`）→ `_matchSearch`（977-981 行匹配 name / command / schedule）均**未 `trim()`**；注意**搜索过滤与「全选」勾选过滤是两套写法**，修时要一起改，避免列表显示的匹配数和全选数量不一致。
  - 环境变量 `lib/module/env/env_page.dart` + `lib/module/env/env_bean.dart:162`：传给 `matchSearch(searchText.text)`，`matchSearch` 内 `keyword.toLowerCase()` 直接 `contains`，**未 `trim()`**（匹配 name / value / remarks）；列表过滤、全选统计（297、306、317 行）共用 `matchSearch`，改在 `matchSearch` 内能一并覆盖列表与全选。
  - 依赖管理 `lib/module/others/dependencies/dependency_page.dart:866-870, 887-890`：`widget.searchText.toLowerCase()` **未 `trim()`**（注意 itemBuilder 与 separatorBuilder 各写了一遍过滤条件，需同步改并考虑抽一次预过滤列表，避免过滤与分隔线判断不一致）。
  - 订阅管理 `lib/module/subscribe/subscribe_page.dart:198-206, 215-223, 248-254`：**未 `trim()`**（itemBuilder / separatorBuilder / `getListByType` 三处重复过滤写法，需同步收敛）。
  - 应用管理 `lib/module/appkey/appkey_page.dart:178-182, 191-195`：**未 `trim()`**（itemBuilder / separatorBuilder 两处重复过滤写法）。
  - 任务日志 `lib/module/others/task_log/task_log_page.dart:126-130`：**未 `trim()`**。
  - 脚本管理 `lib/module/others/scripts/script_page.dart:355`：已做 `searchText.text.trim()`，但**仅处理首尾半角空格**，未处理全角空格和中间连续空格。
  - 待一并排查的搜索框：`lib/module/others/scripts/script_edit_page.dart:121` 也用了 `SearchCell`，实施前需确认其是编辑器内查找还是列表过滤，明确是否纳入同一规则。
- **后续修复建议（仅供实施参考，本次不实施）**：
  - 新建唯一可复用的搜索关键词规范化函数（例如统一 `normalizeSearchQuery`：全角空格 `　`/NBSP `\u00A0` 转普通空格 → `trim()` → 内部连续空白按确认后的策略折叠或忽略；纯空白归一为空串），各页面统一调用；
  - 页面过滤尽量从 `itemBuilder` 内逐项判断收敛为「先预过滤出 `filteredList`，`itemCount`/`itemBuilder`/`separatorBuilder` 统一用 `filteredList`」或复用统一 matcher，消除重复写过滤条件导致的漏改；
  - 匹配策略待用户最终拍板的细节：连续内部空格是「折叠为单个空格后 `contains`」还是「按空格分词做多关键词 AND 匹配」，两种都比现状强，先记录预期核心（首尾/无关空格必须自动忽略）。

## Acceptance（未来实施验收建议）

- 各搜索页面对 `"Flash"`、`" Flash "`、`"Flash "`、`"  Flash  "`、`"\u3000Flash\u3000"`（全角空格）、`"   "`（纯空格）行为一致且结果准确。
- 列表显示数量、编辑模式下「全选」选中的数量与实际匹配项一致（重点核定时任务、环境变量）。
- 大小写不敏感保持原有行为（如 `flash` 与 `Flash` 等价）。

## Comments

- 2026-12-29：用户报告新增问题记录，明确要求**暂不修改任何代码**。以上代码位置为只读静态检索结果，未对任何源码做改动、未构建安装。记录至根目录 `SESSION_MEMORY.md` 与本仓库 issue tracker。
- 2026-12-29（实施记录）：用户拍板「忽略关键词里多余空格」策略。已新增统一工具 `lib/utils/search_text.dart`（去全角/NBSP 等全部空白、转小写，纯空白视为未搜索，带快路径）；`EnvBean.matchSearch`、`TaskBean.matchSearch` 共用，任务页 4 份全选 + 列表共 5 份重复逻辑全部收敛为 `item.matchSearch`（列表与全选数量一致）；订阅（收敛为 `_matchSubscribeItem` 共用列表/分隔线/getListByType）、依赖、应用管理、任务日志、脚本树（`normalizeSearchQuery` + `matchesNormalizedQuery`）全部接入。代码编辑器内查找（`script_edit_page`）保留精确空格语义未改。`flutter analyze` 0 问题、`flutter test` 334 全过（含新增 `test/search_text_test.dart`）；已打入 `release_22` 并覆盖安装到 `ee054345`、复制桌面。手机休眠暂停自动核对，待用户真机确认。代码未 commit。
- 2026-12-29 22:25（验收通过）：用户真机测试反馈「四项测试全部通过」，本问题搜索空格修复已验收。Status 更新为 `done`；代码按约定未主动 commit。
