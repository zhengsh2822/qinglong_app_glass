# 实测壁纸版独有测试在主题版代码上能否通过

Type: task
Status: resolved
Blocked by: —

## Question

把壁纸版独有的 `test/test/agent_session_store_test.dart` 和带断言的 `test/test/widget_test.dart` 临时放进主题版的测试目录跑一遍，记录通过与否；跑完把工作区还原（阶段 1 不改源码）。结论决定阶段 2 是否按「并入」处理这两个文件。

背景：壁纸版 `test/test/` 下另外 4 个文件与主题版 `test/` 根目录的同名文件字节相同，不必带入。主题版的 `test/test/widget_test.dart` 是没有断言的调试脚本，壁纸版的是带 `expect` 的正式用例。

## Answer

2026-12-26 由主会话实测（Flutter 3.50.3）：把壁纸版的 `test/test/agent_session_store_test.dart` 与带断言的 `test/test/widget_test.dart` 临时放进主题版运行，`flutter test` 结果 **+7: All tests passed**（前者 6 例，后者 1 例），工作区随后已还原。原始日志在实验区根目录 `docs/阶段1/ticket08-wallpaper-only-tests.log`。

结论：阶段 2 按「并入」处理——`agent_session_store_test.dart` 放进 `test/` 根目录；用壁纸版的 `widget_test.dart` 替换主题版 `test/test/` 下那个没有断言的调试脚本；壁纸版 `test/test/` 下另外 4 个与主题版重复的文件不带入。并入后的回归基线为 243 + 7 = 250 个用例。

顺带得到的事实：测试日志里 Flutter 3.50.3 对主题版现有的 `packages/liquid_glass_easy/lib/assets/shaders/liquid_glass_border.frag` 和 `liquid_glass.frag` 报「Shader Warning：main() 里有多个 return 且使用了纹理采样器，可能导致着色器编译错误」。壁纸版把这两个文件改成单出口正是为了消除它，所以这两个 `.frag` 取壁纸版的。
