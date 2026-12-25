/// 【合并实验】版本开关：一份源码产出两个包。
///
/// - 主题包（默认）：不传 `WALLPAPER_EDITION`，行为与合并前的主题版一致。
/// - 壁纸包：构建时传 `--dart-define=WALLPAPER_EDITION=true`，行为与合并前的壁纸版一致。
///
/// 这是阶段 2（双包形态）的过渡做法；阶段 3 把按它分支的外壳代码收成统一入口之后，
/// 全项目应当搜不到它（见 docs/adr/0005）。
///
/// 全项目只允许在这里读取 `WALLPAPER_EDITION`，其它地方一律引用 [kWallpaperEdition]。
const bool kWallpaperEdition = bool.fromEnvironment('WALLPAPER_EDITION');
