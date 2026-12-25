# 外壳差异·次大的 6 个页面：功能点与可封装性

Type: research
Status: resolved
Blocked by: —

## Question

与「最大的 4 个页面」那张票相同的 5 个问题，对象是下面 6 个页面（括号里是差异行数）：

- module/scan_page.dart（580）
- module/others/jdck/jdck_page.dart（571）
- module/subscribe/add_subscribe_page.dart（549）
- module/setting_page.dart（515）——设置页；主题版 795 行、壁纸版 328 行
- module/env/env_page.dart（515）
- module/others/change_account_page.dart（494）

特别关注：设置页两边体量差一倍多，要查清壁纸版少掉的是哪些设置项、是拆到了别处还是没有。

## Answer

2026-12-26 由子代理只读两版源码与 git 历史得出，未运行任何构建。完整结论（逐条带 `文件:行号` 证据）见 [research/05-research-shell-large-pages.md](../research/05-research-shell-large-pages.md)。

| 路径 | 决定 | 能否被统一封装覆盖 | 风险 |
|---|---|---|---|
| module/scan_page.dart | 两边合并 | 能 | 高：两套检测算法，行为会变，需用户确认 |
| module/others/jdck/jdck_page.dart | 两边合并 | 部分 | 中 |
| module/subscribe/add_subscribe_page.dart | 外壳合并 | 能 | 低 |
| module/setting_page.dart | 两边合并 | 部分 | 中 |
| module/env/env_page.dart | 两边合并 | 部分 | 中 |
| module/others/change_account_page.dart | 外壳合并 | 部分 | 中 |

要点：

- **扫描页是两套算法，从未互相同步**：主题版静态读脚本源码提取依赖（b489c98，带「只扫描定时任务的脚本」开关）；壁纸版遍历定时任务读运行日志，并用轮次令牌 `_scanGeneration` 防止旧循环回写（a21d616）。合并后必有一版行为改变，**要用户拍板**（留到票 09 一并讨论）。
- **设置页壁纸版少掉的 4 项**（白色主题、深色模式、毛玻璃效果、跟随系统）全是外观开关，不是漏做、也没有拆到别处；壁纸版强制赛博外观用不上，它的壁纸设置在壁纸版独有的 `wallpaper_setting_page.dart`，入口在「我的」页。
- **环境变量页**：主题版注释说不再「滑动关闭时换 key 重建子树」，代码却仍在换 key（每次关滑动都重建整棵列表、丢滚动位置）；壁纸版已去掉，合并时带过去。搜索走 `EnvBean.matchSearch`（主题版）比壁纸版页内内联更一致。
- **漂移方向是双向的**：壁纸版带着主题版缺的修复（设置页退出登录用 `rawAlias`、京东助手页恢复弹窗的 `mounted` 守卫），主题版带着壁纸版缺的（全局字重、搜索框锁高、「毛玻璃效果」开关控制下拉卡、强调色跟随主题色）。
- **两层封装（页面骨架 + 卡片）覆盖不到的部分**：① 转场路由——环境变量页 4 处、切换账号页 1 处；② 滑动卡——环境变量页、切换账号页，壁纸版 `SwipeGlassCard` 把容器和滑出操作合成一个组件；③ 弹层蒙版与下拉弹层（京东助手页）；④ 色值出口——壁纸版 3 页在赛博下写死 `CyberColors`，主题版走 themeProvider；⑤ 设置项集合随外观模式变化（页面内容，封装管不到）。
- 壁纸版这 6 页里有 5 页仍保留赛博分支和 `CyberBackground`，因它强制赛博，非赛博分支多是死代码。
- **顺带发现事实表有缺陷**：「最近提交」三列因脚本去重判断用错了键，实际记录的是「首次提交」。已修复 `tools/merge/merge_facts.py` 并重生成事实表，逐列比对只有这三列变化（差异段 主题版 145 行 / 壁纸版 144 行，单侧段 15 行），其余列一字未变。
