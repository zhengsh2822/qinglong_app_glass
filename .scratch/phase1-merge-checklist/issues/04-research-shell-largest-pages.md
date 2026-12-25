# 外壳差异·最大的 4 个页面：功能点与可封装性

Type: research
Status: claimed
Blocked by: —

## Question

这 4 个页面是合并工作量的大头，两版都同时用了赛博外壳和玻璃外壳的写法。逐个回答：

1. 外壳差异是什么形态——只是背景和卡片容器不同？还是页面骨架、控件层级、转场路由都不同？
2. 主题版一侧有哪些壁纸版没有的功能点或修复（阶段 2 必须在开关下保留）？
3. 壁纸版一侧有哪些主题版没有的功能点或修复？
4. 有没有与外壳无关的漂移？
5. 假设阶段 3 提供「页面骨架（背景 + Scaffold）」和「卡片」两层统一封装，这个页面的差异能不能被覆盖：能 / 部分不能 / 基本不能，原因是什么？

对象（括号里是差异行数）：

- module/others/other_page.dart（1619）——「我的」页
- module/others/dependencies/dependency_page.dart（875）
- module/login/login_page.dart（798）
- module/task/task_page.dart（603）
