# 05 页面收敛（子代理分批）

Status: done（2026-12-27）

做法：主会话做地基和公共代码，两个子代理分批（外壳类 13 个文件、度量与组件类 10 个文件），
主会话逐个核对 diff 后提交。三步：

- 09d3729 第一步：`wallpaperMode ? 甲 : 乙` 取色三目 48 处换令牌；输入框统一入口 AppTextField 11 处。
- 8edbb13 第二步（64 个文件）：账号区（登录 / 切换账号 / 我的 / 账号排序 / 推送设置 / 首页底部导航）
  和子代理两批；AppCard.listItem；cyber_dialog.dart 删除。
- d92de98 第三步（6 个文件）：任务页 / 关于页 / 仪表盘 / 京东账号页 / 字号页。

保留的 `wallpaperMode`：壁纸专属功能入口显隐、路由类选择、侧滑 key 与删除中状态、字号页隐藏分段、
京东助手蒙版 / 删除确认弹窗 / 下拉外壳、上传脚本区等组件树不同的结构分支。
装机核对：release_19 四种外观 175 张截图全部看过，无异常。

依据：`../spec.md`。

## Goal

页面收敛（子代理分批）。

## Files

- 103 个含 isCyber 或 kWallpaperEdition 的文件，按批分给子代理

## Steps

1. 每批不超过 5 个文件；去掉页面里的 `isCyber` 与外壳三目，改走统一入口与令牌；每批跑 analyze 并抽页装机核对。

## Acceptance

- 见 spec.md 的 Testing Decisions；本票范围内的文件 analyze 0 问题。
