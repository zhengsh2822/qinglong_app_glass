# 经典右侧滑入模式下二级页面 GPU 频率与功耗异常偏高

Status: done（已修复并真机验收通过）
Priority: 高（二级页滚动/点击时 GPU 频率 500~700MHz、功耗 4W+ 峰值 6W，而首页仅 ~338MHz/2.5~2.8W）
Reported: 2026-12-28

## 问题类型

- **经典页面转场壳导致的下层冗余光栅绘制 / 图形渲染性能缺陷（跨设备、跨主题通用）**。

## 复现条件与口径

- **口径校准**：
  - 测试口径机为 **Redmi K80 至尊版（`25060RK16C` / `dali`，天玑 9400+ `MT6991`，Arm Immortalis-G925 MC12）**，非此前 USB 连接的红米 Note12 Turbo；
  - 用户补充明确：**不是单设备问题，所有设备都一样功耗异常**——属代码结构问题，非特定驱动/硬件个例；
  - 高频高功耗发生在**滚动和点击时**（静止时正常），**不分主题模式**（浅色/深色/壁纸在经典转场下都高）；容器展开模式下功耗正常很多。
  - 状态栏性能监视浮层的**功率 W 显示有延迟、不准**（用户指出），不作为功耗口径；GPU 频率以 K80 真实硬件 OPP 频率为准。

## 实测基线与优化后数据（K80 至尊版，官方包无实验钩子、零录屏干扰）

测量方法：adb shell 为 root（`u:r:ksu:s0`），纯内建循环以 **~1200~1500Hz** 读取 `/proc/gpufreqv2/gpufreq_status` 的 `[GPU OPP] Freq`（`devfreq/cur_freq` 在 `governor=dummy` 下恒为 338 不可信），掐头去尾 8% 统计稳态有效 OPP 频率（剔除帧间 26MHz PLL 旁路）；动作由设备端同一脚本连续执行同样滑动。

| 场景（K80，`经典页面转场` 开启） | 修复前有效 OPP 均值 | 修复前 >450MHz 时间占比 | 修复后（`release_24`）有效 OPP 均值 | 修复后 >450MHz 占比 |
|---|---|---|---|---|
| 首页（定时任务）滚动 | ~338 MHz（监控口径） | 0% | **338.3 MHz** | **0.0%** |
| 经典二级页（订阅管理）静止 | ~338 MHz / 85% 时间 GPU 关电 | ~0% | **338.0 MHz**（**94.4% 时间关电**） | **0.0%** |
| 经典二级页（订阅管理）滚动 | **605.7~615.9 MHz**（另一轮 685.7） | **92.4%~93.2%**（最高 806~910） | **338.0 MHz** | **0.0%** |
| 经典二级页连点开关 | **536.4 MHz**（P50 520，>450 93.1%） | 93.1% | 实验对应模式已验证降到 **338.0 MHz**（0% >450） | **0.0%** |
| 壁纸模式经典路由 `WallpaperPageRoute` 滚动 | **504.0 MHz**（P50 494，>450 86.5%） | 86.5% | 实验对应模式已验证降到 **338.0 MHz**（0% >450） | **0.0%** |
| 对照：容器模式同页（订阅管理）滚动 | 容器模式 A/B 前测得有效均值约 432~456 MHz | 45% 左右 | 未改容器分支 | — |

## 根因（真机 A/B 实验一锤定音）

- `ContainerPageRoute` 与 `WallpaperPageRoute` 的经典分支都继承 `PageRoute` 且 **`opaque => false`（恒 false）、`maintainState => true`**：
  - 因为 `opaque=false`，Overlay 不会 `skipCount` 跳过下层，下层首页（带大量卡片/玻璃/液态导航/壁纸或背景）**一直保持 onstage**。
  - 上层经典壳的 `buildPage` 垫了全屏不透明的 `RoutePageBackdrop`，**视觉上已经完全盖住下层**，但下层依旧每帧参与 GPU 光栅绘制。
  - 同时下层还挂着常驻 `delegatedTransition` 包装（`-30%` 视差 `SlideTransition` + 全屏 `ColoredBox(alpha: 0.28)` 压暗混合层），进一步增加全屏混合与光栅开销。
- **临时 A/B release 实验包热切换对照**（同一订阅管理页、同一滚动脚本、零录屏干扰，2 次重复）：
  - mode 0 原样：active_avg **605.7 / 615.9 / 610.1 / 615.4 MHz**（首尾复测重合）。
  - **mode 1 只在稳态把下层隐藏（停画）**：active_avg 直接降到 **338.0 / 338.1 MHz**，>450MHz 为 **0.0%**！
  - mode 2 只去掉视差/压暗壳但下层照画：仍有 **438.1 / 438.8 MHz** —— 说明只拆视差壳不够，核心是**下层整页光栅绘制**。
  - mode 3 只停画不停 Ticker：同样 **338.1 MHz** —— 说明收益来自**停止下层 paint**，而非 Ticker（不过正式实现选择同时暂停 Ticker 进一步省电省 CPU，对齐 `opaque=true` 的平台语义）。

## 关键 SDK 细节与安全契约（修复不能踩的雷）

1. **必须包在 `delegatedTransition` 的 `secondaryAnimation` 参数上，而不是 `buildTransitions` 里**：SDK `ModalRoute._buildFlexibleTransitions` 在上层存在 `delegatedTransition` 时，会把传给下层 `buildTransitions` 的 `secondaryAnimation` 换成恒 0 的 `ProxyAnimation`；只有 `delegatedTransition` 回调参数里的才是真实的覆盖进度。
2. **门控用 `value` 而非 `status`**（release_211 教训）：Android 预测性返回手势直接改 `controller.value` 而 `animation.status` 可能仍为 `completed`。`secondaryAnimation` 是挂在直接上层 `animation` 上的 `ProxyAnimation` 逐值跟随，`ModalScope._listenable` merge 了 `secondaryAnimation` 所以 value 变化即重建：一旦 `secondaryAnimation.value < 0.9999`（不足 1 像素位移）下层立即恢复可见。
3. **不改 `opaque`、不动路由 `offstage`**：避免 Overlay `skipCount` 在手势期间误跳下层。
4. **固定树形状不卸载子树**：`Visibility(visible: ..., maintainState: true, maintainAnimation: false)` 在 `visible` true/false 切换时只改 `Offstage`/`TickerMode`/`ExcludeFocus` 的参数，Element/State 树原样保留（单测用同一 State 实例 identity 断言覆盖）。恢复可见时视差位移按当前 value 连续插值，无跳变。

## 修复内容（规则 #3 同类收口与去重）

- 新建共用可复用组件 `lib/base/ui/classic_transition_shell.dart`：
  - `buildClassicLowerDelegatedTransition({secondaryAnimation, child})`：原 `-30%` 视差 + `0.28*t` 压暗壳原样保留（转场中 100% 不变），外面包固定树形状 `Visibility`（稳态隐藏停画停 Ticker）。
  - `buildClassicUpperSlideTransition({animation, child})`：统一上层右侧滑入 `SlideTransition`。
- `ContainerPageRoute` 与 `WallpaperPageRoute` 原先各有一份**完全重复**的 `_classicDelegatedTransition` 与 `delegatedTransition` 闭包、以及重复的上层 `SlideTransition` 写法——已全部收口到该共用文件，两路由类直接复用；`WallpaperPageRoute` 经典边缘侧滑返回手势 Stack 原样保留。

## 门禁、构建与验证

- `flutter analyze`：No issues found!（0 问题）。
- `flutter test`：**352 passed**（347 + 新增 `test/classic_transition_shell_test.dart` 5 项，覆盖稳态隐藏、value-only status=completed 立即恢复、多轮 State 不重建、转场中可见、上层壳稳态位移）。
- 配色终检：改动文件无旧紫字面量残留。
- 临时 A/B 实验文件 `gpu_ab_lab.dart` 及备份改动已**全部清理还原**，未留在正式代码与正式包中。
- 正式包 **`release_24`**（按 `build_apk.ps1` 先 `flutter clean` 后同参数构建：`--flavor prod --release --no-shrink --target-platform android-arm64 --no-tree-shake-icons`，版本 `3.0.0+300`，`LOCAL_BUILD_NO=24`）：
  - SHA-256：`dfebfc55a5d2a46c54768677692f6ee5f4fdeb3555cda0f8ab732fa84881983c`
  - 已 `adb install -r -d` 安装到 K80 至尊版 Success（未卸载），并复制到 `apk_output/` 与桌面。
- 在官方 `release_24` 上复核：经典订阅管理滚动有效均值 **338.0 MHz（>450% = 0%）**；经典静止 GPU 关电占比 **94.4%**；首页滚动 **338.3 MHz**。

## Comments

- 2026-12-30 00:25 完成根因真机 A/B 定位、两类经典路由收口修复、`release_24` 构建与 K80 安装及官方包频率复测。K80 已恢复原外观（浅色 + 经典转场 ON + 代码显示行号 ON 等原开关），恢复 adbd USB 模式（关闭临时 5555 网络端口），测试临时文件已清理。代码未 commit。
- 待用户在 K80 上手动复核：
  1. 经典右滑模式下二级页滚动、点击时 GPU 频率与功耗表现（同时对比浅色/深色/壁纸主题）；
  2. 推入、返回（含侧滑返回、Android 预测性返回手势打断/取消）动画视觉是否与之前一致、无闪烁或残影。
- 2026-12-30 00:32 **用户真机验收通过**：用户在 K80 上实测确认「功耗明显低很多，普遍频率都在 338 左右或更低」。状态置为 `done`。代码保持未 commit（等待用户明确提交指令）。
- 2026-12-30 00:40 **跨机型追加确认（红米 Note12 Turbo）**：用户把 `release_24` 装到 Note12 Turbo 测试流畅度，反馈「确实流畅不少了，之前在运行实例和触发记录页面滚动都丢帧严重」。说明该修复在 Adreno 平台同样消除了经典二级页下层冗余光栅导致的掉帧，非仅天玑/Mali 个案。
