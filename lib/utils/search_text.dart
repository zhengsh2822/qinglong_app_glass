// 搜索关键词规范化与匹配的统一入口（全项目列表搜索共用）。
//
// 约定（2026-12-29 用户拍板「忽略关键词里多余空格」）：
// - 去掉关键词中的全部空白字符（半角空格、全角空格、NBSP、制表/换行等），并转小写；
// - 因此前导空格、尾随空格（如输入法候选上屏自动补的空格）、连续多余空格、误打进词内的
//   空格都不影响搜索（如 ` Flash `、`Flash `、`Fl ash` 都等价于 `flash`）；
// - 纯空白输入规范化后为空串 → 视为未输入，恒匹配（显示完整列表，不筛出诡异结果）；
// - 匹配目标字段时同样忽略大小写与空白差异（快路径先直接 `contains`，未命中才去目标空白重试）。
//
// 注意：仅用于列表/条目搜索；代码编辑器内精确查找（script_edit_page 的代码搜索）不使用本工具。

final RegExp _searchWhitespaceRegex = RegExp(r'\s+');

/// 规范化搜索关键词：转小写并去除全部空白字符。
String normalizeSearchQuery(String raw) =>
    raw.toLowerCase().replaceAll(_searchWhitespaceRegex, '');

/// 用**已规范化**的关键词（[normalizeSearchQuery] 的结果）匹配单个字段文本。
bool matchesNormalizedQuery(String? target, String normalizedQuery) {
  if (normalizedQuery.isEmpty) return true;
  if (target == null || target.isEmpty) return false;
  final String lower = target.toLowerCase();
  if (lower.contains(normalizedQuery)) return true;
  return lower.replaceAll(_searchWhitespaceRegex, '').contains(normalizedQuery);
}

/// 用**已规范化**的关键词匹配任一字段（name / value / command 等字段间为 OR 关系）。
bool matchesAnyNormalizedField(
  Iterable<String?> fields,
  String normalizedQuery,
) {
  if (normalizedQuery.isEmpty) return true;
  for (final String? field in fields) {
    if (matchesNormalizedQuery(field, normalizedQuery)) return true;
  }
  return false;
}

/// 原始关键词直接匹配单个字段（内部先 [normalizeSearchQuery]）。
bool matchesSearchText(String? target, String rawQuery) =>
    matchesNormalizedQuery(target, normalizeSearchQuery(rawQuery));

/// 原始关键词直接匹配任一字段（内部先 [normalizeSearchQuery]）。
bool matchesAnySearchField(Iterable<String?> fields, String rawQuery) =>
    matchesAnyNormalizedField(fields, normalizeSearchQuery(rawQuery));
