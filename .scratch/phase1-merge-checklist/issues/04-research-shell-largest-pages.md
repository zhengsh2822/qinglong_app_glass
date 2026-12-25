# 外壳差异·最大的 4 个页面：功能点与可封装性

Type: research
Status: resolved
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

## Answer

结论全文：[`research/04-research-shell-largest-pages.md`](../research/04-research-shell-largest-pages.md)。

- 4 个页面的决定都是「外壳合并」，能否被统一封装覆盖都是「部分」（`task_page` 最接近「能」）。风险：`other_page` 高、`login_page` 高、`dependency_page` 中、`task_page` 中。
- 页面骨架层（背景 + Scaffold）两版几乎一致，可完全收敛；卡片与侧滑层接口高度同构，壁纸版的 `SwipeGlassCard` 已证明侧滑卡片能收敛成单组件，约八成可收敛。
- 真正的缺口是第三层——路由与容器转场：二级页路由级的壁纸模糊参数（`blurSigma` / `blurTintColor`）、容器展开时内嵌的 `WallpaperBackground`、`CardTransitionSource` 的经典右滑分支。方案里的「AppPage + AppCard」两层封装不够，需要把「路由 / 转场」抽成第三层统一入口，并统一四套外观的字体色 / 字重令牌。
- 功能漂移（按 ADR-0003 处理，阶段 2 并入）：壁纸版有未回流到主题版的修复——登录页自动补 `http://` 前缀、空域名校验、空槽位按返回键展开账号页、`rawAlias`；「我的」页用 `rawAlias` 编辑别名、头像降采样；依赖页删除后 600ms 防闪。主题版必须保留的功能点——单实例模式下隐藏「AI 助手」入口、四档字重与非赛博自定义字体色、非赛博 / 赛博卡片标题字号、`move2Top` 的滚动动画。
- 对「继续或停在双包」：4 页无一「不能」封装，技术上具备走向单包的可行性；子代理建议阶段 2 先停在双包形态，待路由层的收敛方案明确后再评估。
