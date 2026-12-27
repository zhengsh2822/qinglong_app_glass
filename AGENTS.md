# AGENTS.md

> 本目录是「青龙 App 双版本合并」实验的工作副本（以主题版为底）。动手前先读上一级目录的三个文件：
> `../合并资料索引.md`、`../docs/双版本合并方案.md`、`../SESSION_MEMORY_COMPACT.md`。
>
> - 只在本地提交，**不要 push 到正式仓库**（`origin` 的 push 地址已禁用）。IPA 云构建用的私有仓库
>   `zhengsh2822/qinglong_app_glass-merge-ipa` 是例外（远程名 `ipa`，维护者 2026-12-27 同意），只在维护者要 IPA 时推。不要改动 `F:\mimo\qinglong_app_glass` 和
>   `F:\mimo\qinglong_app_glass_Wallpaper`；壁纸版只读参照在 `../wall_ref/`。
> - 版本号不动；构建一律走 `build_apk.ps1`。`.exp` 后缀和「(实验)」名称已在 2026-12-28 收尾时去掉，构建出的就是正式包名（`com.qlapp.qinglong_app`），装机会覆盖手机上的正式 App。
> - Flutter 用 `F:\flutter_3.50.3\flutter\bin\flutter.bat`（`PATH` 上的是旧版 3.47.9）。

## Agent skills

### Issue tracker

Issues and specs are tracked as local markdown files under `.scratch/<feature-slug>/`. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: `GLOSSARY.md` at the repo root, ADRs in `docs/adr/`. See `docs/agents/domain.md`.
