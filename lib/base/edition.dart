/// 唯一正式发布仓库（单版本合并后固定，与当前外观完全无关）。
///
/// 自《发布与版本管理规范》（2026-12-31）实施起，取代 ADR-0010 第 4 条
/// 「壁纸模式用壁纸版仓库」的合并期临时约定：检查更新、下载地址、分享链接统一走它。
const String kReleaseRepo = 'zhengsh2822/qinglong_app_glass';

/// 兼容旧引用的发布仓库 getter：恒返回 [kReleaseRepo]，不再按外观分流。
String get releaseRepo => kReleaseRepo;
