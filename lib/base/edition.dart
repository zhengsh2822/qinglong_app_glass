import 'package:qinglong_app/base/appearance.dart';

/// 发布仓库地址（版本专属内容）。ADR-0008：先按外观保留两套——壁纸模式下关于页、应用内
/// 更新检测、分享链接用壁纸版仓库，其余外观用主题版仓库。合并后的发布方式定下来后只改这里。
const String kThemeReleaseRepo = 'zhengsh2822/qinglong_app_glass';
const String kWallpaperReleaseRepo = 'zhengsh2822/qinglong_app_glass_Wallpaper';

/// 当前外观对应的发布仓库（`owner/repo`）
String get releaseRepo => wallpaperMode ? kWallpaperReleaseRepo : kThemeReleaseRepo;
