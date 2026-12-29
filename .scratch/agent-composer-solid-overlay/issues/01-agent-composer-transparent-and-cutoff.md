# AI 助手页悬浮输入框顶部透底/边界不一致与消息被提前截断问题

Status: fixed（已修复，门禁与新增组件测试通过，已出 release_26 装机待用户真机验收）
Priority: 中（输入框视觉层叠瑕疵，聊天滚动在输入框上方被硬边界截断）
Reported: 2026-12-30

## 问题类型

- **悬浮输入框层级与裁剪边界设计缺陷 / 背景透明度不符合预期**。

## 用户要求（验收标准）

1. 输入框整体改为不透明纯色背景，背景层完整覆盖输入框从顶部到底部的全部区域，消除顶部约 10% 未覆盖/看着透明的异常。
2. 修正色块与输入框边界不一致问题：对话记录能在输入框后方继续滚动穿过，进入输入框覆盖区域时被纯色背景自然遮住，而不是被额外色块截断或阻挡，呈现「输入框悬浮在会话内容之上」的效果。
3. 保持原有输入交互、布局边距和文字可读性不变。

## 根因（修改前 `lib/agent/agent_page.dart`）

1. **列表外层 `Padding(bottom: listPadding)` 抬高视口裁剪边界**：消息 `ListView` 外层包了一个 `Padding(bottom: listPadding)`（`listPadding` 约等于输入框顶部高度）。ListView 的视口裁剪底边因此被抬到**输入框上沿附近**，默认硬裁剪让消息一滚到这条线就被截断，根本进不到输入框背后——造成「被额外边界/色块截断、输入框上方没盖住」的视觉。
2. **输入框背景半透明 + 顶部渐变前景层**：`_buildComposer` 背景色为 `Colors.black.withValues(alpha: 0.72)`（浅色 `Colors.white.withValues(alpha: 0.78)`），并在上层加了 `foregroundDecoration`（顶部 0~18% 白色渐变高光层），导致输入框背后文字/壁纸透出、顶部与主体颜色观感不一致。

## 修复改动点（均在 `lib/agent/agent_page.dart`）

1. **消息列表视口延伸至输入框实色内部（去除外层底部 Padding）**：
   - 列表区从 `Positioned.fill` + 外层 `Padding(bottom: listPadding)` 改为直接 `Positioned(left:0, right:0, top:0, bottom: listViewportBottom)`，其中 `listViewportBottom = composerBottom + 6`。
   - 几何含义：ListView 的裁剪底边落在**输入框实色区域内部**（距输入框下沿上方 6px，远离 24 圆角曲线区）——消息在输入框矩形区域内正常绘制并被输入框上层不透明纯色盖住；输入框下方系统手势条缝隙处也不会漏出半截文字。
   - 为保持首屏最新消息位置与原边距**像素级不变**，把原「外层让位 + ListView 内边距 12」合成进 `ListView` 自身的 `padding.bottom = listBottomItemPadding`（值 = `((listPadding + 12) - listViewportBottom).clamp(0, ∞)`，防弹簧接管瞬时 overshoot 产生负 padding）。原上下左右 14/12 边距、输入框 `left:12, right:12, bottom: composerBottom` 定位全部不变。
   - 空态分支保留原 `Padding(bottom: listPadding)` 让位，避免键盘弹起时提示文案被输入框遮挡。
2. **输入框背景改为单层不透明纯色**：
   - `_buildComposer` 背景色改用官方令牌 `themeColor.cardBg()`（令牌定义即「不透明卡片底色」：浅色/白色 `Colors.white`，赛博/壁纸 `CyberColors.cardBg` `#121212`，alpha 恒 1、中性色无旧紫）。
   - **移除 `foregroundDecoration` 顶部渐变高光层**，只保留单层 `decoration`（纯色 + 原连续曲率圆角与原细描边 `accent alpha 0.20`），并加 `clipBehavior: Clip.antiAlias` 保证内容收在圆角内；去掉多余内层底色块（TextField 保持 `filled: false`、所有 border `InputBorder.none`）。
   - 输入框 padding（horizontal 14 / vertical 8）、TextField 字号/字色（`titleColor`/`descColor`）、`minLines:1`/`maxLines:4`/`textInputAction:send`/发送按钮全部原样保留。
3. **规则 #3 同类排查**：全库 `grep` 确认弹簧悬浮输入框（`_takeCtrl` / `kb_spring_demo`）只有 `agent_page.dart` 这一处，无其它同款实现需要同步。

## 测试、门禁与装机

- 新增 `test/agent_composer_ui_test.dart`（4 项 widget 测试）：
  - 壁纸深色下背景 alpha=1 纯色、无 `foregroundDecoration`、ListView 视口底边在输入框内部、首屏最新条目在输入框上方不被遮、TextField 参数不变；
  - 遍历滚动位置验证消息气泡真实渲染在输入框背后覆盖区间（且输入框在其上层遮挡）；
  - 浅色主题纯白不透明；输入文字交互正常。
- `flutter analyze`：No issues found!（0 问题）。
- `flutter test`：**365 passed**（361 + 新增 4）。
- 配色终检：改动文件无旧紫残留。
- 正式包 **`release_26`**（`flutter clean` 后按 `build_apk.ps1` 参数，`3.0.0+300`，`LOCAL_BUILD_NO=26`），SHA-256 `a645f3bc612a573abedf968236ac09630925ef13f4175a4c77b63307b6adbc2e`。已复制到 `apk_output/` 与桌面，并用 `adb install -r -d` 安装到当前连接的 Note12 Turbo（`ee054345`）Success（未卸载）。
- 注：本包同时包含上一个任务尚未提交的「版本更新弹窗防叠层」修复。本次未 git commit。

## Comments

- 2026-12-30 02:24 完成实现、测试、`release_26` 构建并装机到 Note12 Turbo，交由用户手动验收滚动穿透与悬浮视觉。
- 2026-12-30 03:45 **二次微调（`release_27`）**：用户实测 `release_26` 后反馈「好多了，但是色块问题差一点点，还是会挡住穿过的会话卡片」，并在截图左下圆角外画出红色高度框指明问题，随后确认场景为「停底部时最新消息被压住」。放大逐像素分析确认：① 上一版列表视口底边设 `composerBottom + 8`，落在 24px 底部圆角曲线区内，而卡片左边距（14 逻辑像素）离胶囊左边（12）仅 2px，导致卡片左侧竖边从胶囊左下圆角外漏出一小条细竖边（即红框旁灰线）；② 原 `listPadding = navBottom + 58` 按框高≈56 估算偏小（实测胶囊高约 65），叠卡片底部边距导致首屏静止时最新卡片下沿被胶囊压住一截。修复：列表视口底边提高到 `composerBottom + 28`（高于 24px 圆角曲线区、位于胶囊左右直边段且仍在胶囊实色内部，彻底消除圆角外漏边）；输入框胶囊改用 `_composerMeasureKey` 实测高度（自适应字重/字号与多行输入高度，首帧后同步），列表 `padding.bottom` 补偿使静止时最新会话外框底边停在胶囊顶边上方 8px（视觉卡片圆角边框距胶囊顶边约 13px），上翻时仍穿透到胶囊实色背后被遮住。组件测试断言改为整张气泡卡片视觉下边框 ≤ `composerRect.top - 8`，4 项全过、全量 365 过、analyze 0、配色无旧紫。`release_27` SHA-256 `072201e30120e89ed7499e80e48e21c95750313bbe2d9762842d3ce2af834497` 已装 Note12（`ee054345`）并复制桌面，未 commit。
