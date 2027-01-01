// 正式版本号（SemVer `X.Y.Z`）与 GitHub Release 资产选择的纯函数工具。
//
// 只负责「正式版本号比较」；安卓 `versionCode`（括号内构建号）只用于展示与
// 系统覆盖安装校验，绝不参与「是否有新正式版」的判断。

/// 从 GitHub tag（如 `v3.1.0` 或 `3.1.0`）解析正式 SemVer 版本号。
/// 非标准三段正式版本（含预发布后缀、`+` 构建元数据、`ios-v1` 等）返回 null。
String? parseReleaseTag(String? tag) {
  final String s = (tag ?? '').trim().replaceFirst(RegExp(r'^[vV]'), '');
  return RegExp(r'^\d+\.\d+\.\d+$').hasMatch(s) ? s : null;
}

/// 比较两个标准 SemVer（不带 v 前缀）：a 小于 b 返回负数，相等返回 0，a 大于 b 返回正数。
/// 按数字段比较，避免字典序把 `3.10.0` 误判为小于 `3.9.0`。
int compareSemver(String a, String b) {
  final pa = a.split('.').map(int.parse).toList();
  final pb = b.split('.').map(int.parse).toList();
  for (int i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i] < pb[i] ? -1 : 1;
  }
  return 0;
}

/// 远端最新正式 Release 相对本地安装的判定结果。
enum ReleaseUpdateStatus {
  /// 远端正式版本严格高于本地（`cmp > 0`）：有新正式版。
  newerRemote,

  /// 远端与本地正式版本相同（`cmp == 0`）：本地开发迭代不算线上新版。
  upToDate,

  /// 本地正式版本高于线上（`cmp < 0`）：本地领先线上正式版。
  aheadOfRemote,

  /// 远端 tag 不是标准 SemVer，无法识别为正式版。
  invalid,
}

ReleaseUpdateStatus evaluateReleaseUpdate({
  required String? remoteTag,
  required String localVersionName,
}) {
  final String? remoteVer = parseReleaseTag(remoteTag);
  if (remoteVer == null) return ReleaseUpdateStatus.invalid;
  final int cmp = compareSemver(remoteVer, localVersionName);
  if (cmp > 0) return ReleaseUpdateStatus.newerRemote;
  if (cmp < 0) return ReleaseUpdateStatus.aheadOfRemote;
  return ReleaseUpdateStatus.upToDate;
}

/// 「同正式版本」手动检查时的提示文案：
/// 本地开发测试包附带括号构建号便于区分本地迭代；
/// 正式 GitHub 发布包（`IS_FORMAL_RELEASE=true`）只提示「已是最新正式版」，不带括号。
String buildUpToDateMessage({
  required String localBuildCode,
  required bool isFormalRelease,
}) =>
    isFormalRelease ? '已是最新正式版' : '已是最新正式版（本地构建 $localBuildCode）';

/// 按优先级为选中的正式 Release 挑选下载地址：
/// 1. 精确匹配 `qinglong_app_glass_v<remoteVer>.apk`；
/// 2. 否则筛选扩展名为 `.apk` 且名字不含 `demo` 的附件，当且仅当恰好 1 个时选中它；
/// 3. 都没有时兜底返回 [tagReleaseUrl]（该 tag 的 Release 详情页，交给用户手动选择）。
///
/// 永远不会选中 `.sha256`、`.ipa` 或名称含 `demo` 的演示包附件。
String pickReleaseApkUrl({
  required Map<dynamic, dynamic> releaseJson,
  required String remoteVer,
  required String tagReleaseUrl,
}) {
  final String exactName = 'qinglong_app_glass_v$remoteVer.apk';
  final List<Map<dynamic, dynamic>> assets = <Map<dynamic, dynamic>>[];
  final rawAssets = releaseJson['assets'];
  if (rawAssets is List) {
    for (final a in rawAssets) {
      if (a is Map) assets.add(a);
    }
  }

  String? downloadUrlOf(Map<dynamic, dynamic> a) {
    final String url = (a['browser_download_url'] ?? '').toString().trim();
    return url.isEmpty ? null : url;
  }

  for (final a in assets) {
    if (a['name']?.toString() == exactName) {
      final String? url = downloadUrlOf(a);
      if (url != null) return url;
    }
  }

  final List<Map<dynamic, dynamic>> candidates = <Map<dynamic, dynamic>>[
    for (final a in assets)
      if ((a['name']?.toString() ?? '').toLowerCase().endsWith('.apk') &&
          !(a['name']?.toString() ?? '').toLowerCase().contains('demo'))
        a,
  ];
  if (candidates.length == 1) {
    final String? url = downloadUrlOf(candidates.first);
    if (url != null) return url;
  }
  return tagReleaseUrl;
}
