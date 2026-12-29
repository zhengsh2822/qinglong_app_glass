# 0010 单包构建：构建期版本开关删除，仓库地址按外观保留

- 状态：已采纳（2026-12-27）
- 关联：0002、0004、0005、0006、0007、0008、0009

## 背景

阶段 2 做成双包形态：一份源码靠构建期常量和 `--dart-define` 在构建时选主题外观或壁纸外观（ADR-0006）。ADR-0005 把目标定为单包形态：一个安装包，外观（含壁纸模式）在 App 里切换。阶段 3 做成了它：外观值新增壁纸（ADR-0007），壁纸模式开关在系统设置里（ADR-0008），页面里的手写外观分支换成了统一入口和令牌（ADR-0009）。

## 决定

1. **一份源码只出一个包。** 构建脚本、安卓 Gradle、iOS 云构建里不再有版本开关：`build_apk.ps1` 没有 `-Edition` 参数，不再传任何版本相关的 `--dart-define`；Gradle 不再从 dart-defines 解析版本；iOS 云构建没有版本输入。
2. **外观在运行时选。** 用户在「系统设置」里切换浅色 / 白色主题 / 深色模式 / 壁纸模式，不用重启。组件读 `themeProvider`；拿不到 `ref` 的代码读全局镜像 `appearanceMode` / `wallpaperMode`。
3. **包名与产物名回到单包。** 正式渠道包名 `com.qlapp.qinglong_app`，demo 渠道 `com.qlapp.qinglong_app.demo`；产物名不再带 `_Wallpaper`。实验期两个渠道的实验包带 `.exp` 后缀（`com.qlapp.qinglong_app.exp`、`com.qlapp.qinglong_app.demo.exp`）；维护者验收后已于 2026-12-28 去掉。
4. **仓库地址按外观保留两套**（ADR-0008）：壁纸模式下关于页、更新检测、分享链接用壁纸版仓库，其余外观用主题版仓库，只在 `lib/base/edition.dart` 一处。发布方式定下来后只改这一处。
5. **两个页面路由类保留。** 壁纸模式用 `WallpaperPageRoute`，其它外观用 `ContainerPageRoute`：两者是两种不同的转场设计（壁纸版带卡片模糊和二级页模糊，主题版带容器展开和可打断续播），不是同一个东西的两份实现。页面一律经统一出口 `appPageRoute` 拿路由，不在页面里选路由类。
   - **2026-12-29 补记（账号页契约并轨）**：早期「切换账号」页原本零时长直推，后来单独做了 `ContainerTransformRoute` 共享容器；11 月引入「经典页面转场（右侧滑入）」开关时只接了 `ContainerPageRoute` / `WallpaperPageRoute`，账号专属路由没并轨（如「我的」壁纸头部、标题入口 `pushAccountPageFromTitle`）。现统一收口到 `account_page_transition.dart` 的 `pushAccountFlowRoute`：经典开关开启时账号页与添加账号登录页也走 `appPageRoute` 右侧滑入（源卡片不隐藏）；关闭时保留 `ContainerTransformRoute` 共享容器展开。布局未完成兜底不再用 `Duration.zero` 硬切。登录成功进首页的全屏替换与底部「我的」长按弹窗直接切账号不属于此类推页，保持原样。

## 后果

- 全项目的源码、构建脚本里搜不到阶段 2 的构建期版本常量；`.scratch/` 里各阶段的规格和早期 ADR 里的提及是历史记录。
- `com.qlapp.qinglong_app.exp.wallpaper` 不再产出；是否卸载由维护者决定。
- 合并后的发布方式（发到哪个仓库、Release 怎么发）仍待维护者决定，不在本决策内。
