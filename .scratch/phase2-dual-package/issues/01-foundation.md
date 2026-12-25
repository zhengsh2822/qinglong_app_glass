# 01: 地基：版本开关、依赖、构建脚本

**What to build:** 维护者能用一条命令构建出「主题包 / 壁纸包 × 正式 / demo」四种安卓产物，产物名互不覆盖，并且都能编译、安装。此时两个版本的包行为都还是主题版。云构建流程能选版本，iOS 产物名带版本标识和版本号。

**Blocked by:** None (can start immediately)

**Status:** done（2026-12-26。四个安卓产物都构建、装机、启动过：主题 `com.qlapp.qinglong_app.exp` / 壁纸 `com.qlapp.qinglong_app.exp.wallpaper` / 主题 demo `…qinglong_app.demo.exp` / 壁纸 demo `…qinglong_app.demo.wallpaper.exp`；iOS 只能靠云构建验证）

- [x] 构建期常量只有一个入口，全项目只从它引用
- [x] 壁纸版独有且在用的 9 个文件并入；4 个死文件、误放的资源副本、过程文档不带入
- [x] 依赖、着色器、测试按清单并入；`flutter analyze` 0 问题；`flutter test` 全过，用例数到 250
- [x] 构建脚本默认出主题包正式版，可以用参数选版本和渠道；四种产物的名字符合 ADR-0006 且互不覆盖
- [x] 实验包仍带 `.exp` 后缀和「(实验)」字样，不会覆盖设备上的正式 App；版本号不变
- [x] 两个包都能用现有流程装到测试机并启动，桌面名称能分清主题包和壁纸包
