# 实测壁纸版独有测试在主题版代码上能否通过

Type: task
Status: open
Blocked by: —

## Question

把壁纸版独有的 `test/test/agent_session_store_test.dart` 和带断言的 `test/test/widget_test.dart` 临时放进主题版的测试目录跑一遍，记录通过与否；跑完把工作区还原（阶段 1 不改源码）。结论决定阶段 2 是否按「并入」处理这两个文件。

背景：壁纸版 `test/test/` 下另外 4 个文件与主题版 `test/` 根目录的同名文件字节相同，不必带入。主题版的 `test/test/widget_test.dart` 是没有断言的调试脚本，壁纸版的是带 `expect` 的正式用例。
