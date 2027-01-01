/// 多轮上下文构建与恢复的共用纯函数（远程档与内置档复用，便于独立单测）。
library;

typedef AgentContextSource = ({bool fromUser, String text, bool hasCandidates});

/// Core 约定的单次请求最大上下文条数。
const int kAgentContextHistoryLimit = 30;

/// 恢复未完成时的默认等待上限：超时后远程档省略 history，绝不误传空数组清空 Core。
const Duration kAgentContextRestoreTimeout = Duration(seconds: 2);

const String kAgentUnconfirmedToolResult =
    '该工具调用在本地历史中缺少对应结果记录，执行状态未知，请勿视为已完成。';

/// 判断是否为确认卡/按钮的机械占位提示，而非助手的正式自然语言回答。
/// 真实执行结果（「已修改…」「已取消：…」「执行失败：…」）不在此列，必须保留。
bool isMechanicalAgentPrompt(String text) {
  final value = text.trim();
  if (value.isEmpty) return false;
  return value == '需要你确认后才能执行以下变更' ||
      value.startsWith('需要你确认后才能执行') ||
      value.startsWith('请点击下方按钮确认执行');
}

/// 把可见对话转换为 Core `history` 格式：
/// - 跳过空文本、带候选列表的卡片与确认卡机械提示；
/// - 保留确认后的真实执行结果与普通用户/助手文本；
/// - [excludeLatestUser] 用于 `_entries` 已加入本次用户消息时排除最后一条，
///   避免同一句用户话同时出现在 `text` 和 `history` 末尾；
/// - 最多取末尾 [limit] 条。
List<Map<String, String>> buildAgentContextHistory(
  Iterable<AgentContextSource> sources, {
  int limit = kAgentContextHistoryLimit,
  bool excludeLatestUser = false,
}) {
  final list = sources.toList(growable: false);
  int end = list.length;
  if (excludeLatestUser && end > 0 && list[end - 1].fromUser) {
    end--;
  }
  final out = <Map<String, String>>[];
  for (int i = 0; i < end; i++) {
    final entry = list[i];
    if (entry.hasCandidates) continue;
    final content = entry.text.trim();
    if (content.isEmpty || isMechanicalAgentPrompt(content)) continue;
    out.add(<String, String>{
      'role': entry.fromUser ? 'user' : 'assistant',
      'content': content,
    });
  }
  if (limit <= 0) return <Map<String, String>>[];
  return out.length > limit
      ? out.sublist(out.length - limit)
      : List<Map<String, String>>.from(out);
}

/// 远程档发送前的 history 决策：
/// - 用户明确点过「清空会话」：强制返回非 null 的 `[]`，清掉 Core 端焦点与继承快照；
/// - 本地历史恢复超时/失败（[restoreCompleted] 为 false）：返回 null，让请求体省略
///   `history` 字段，回退到 Core 服务端会话记忆，绝不误传 `[]` 清上下文；
/// - 其余正常情况：返回当前可见对话（空会话也是非 null 的 `[]`）。
List<Map<String, String>>? resolveAgentSendHistory({
  required bool contextCleared,
  required bool restoreCompleted,
  required Iterable<AgentContextSource> entries,
  bool excludeLatestUser = true,
  int limit = kAgentContextHistoryLimit,
}) {
  if (contextCleared) return const <Map<String, String>>[];
  if (!restoreCompleted) return null;
  return buildAgentContextHistory(
    entries,
    limit: limit,
    excludeLatestUser: excludeLatestUser,
  );
}

/// 等待页面会话（本地 UI 条目 + 后端模型历史）恢复完成。
/// 返回 true 表示在 [timeout] 内完成；超时或异常返回 false。
Future<bool> waitForAgentContextRestore({
  required Future<void>? contextReady,
  Duration timeout = kAgentContextRestoreTimeout,
}) async {
  if (contextReady == null) return true;
  try {
    await contextReady.timeout(timeout);
    return true;
  } catch (_) {
    return false;
  }
}

/// 修复 OpenAI 兼容工具历史中的配对问题（内置档恢复旧会话、确认卡闭环前复用）：
/// - 每个 assistant `tool_calls` 后面必须紧跟对应 `tool_call_id` 的 tool 消息；
/// - 丢弃没有对应 assistant tool_call 的孤立 tool 消息（避免 400）；
/// - 对用户新消息前或历史末尾仍未闭环的 tool_call 补「未执行/结果未知」tool 结果，
///   绝不把未确认写操作伪装成已成功。
List<Map<String, dynamic>> sanitizeAgentToolHistory(
  List<Map<String, dynamic>> history, {
  String missingToolResult = kAgentUnconfirmedToolResult,
}) {
  final out = <Map<String, dynamic>>[];
  final List<String> pendingIds = <String>[];

  void closePending() {
    while (pendingIds.isNotEmpty) {
      final String id = pendingIds.removeAt(0);
      out.add(<String, dynamic>{
        'role': 'tool',
        'tool_call_id': id,
        'content': missingToolResult,
      });
    }
  }

  for (final item in history) {
    final String role = item['role']?.toString() ?? '';
    if (role == 'assistant') {
      closePending();
      final copy = Map<String, dynamic>.from(item);
      final calls = copy['tool_calls'];
      final ids = <String>[];
      if (calls is List) {
        for (final raw in calls) {
          if (raw is! Map) continue;
          final id = raw['id']?.toString() ?? '';
          if (id.isNotEmpty) ids.add(id);
        }
      }
      if (ids.isEmpty) {
        copy.remove('tool_calls');
      } else {
        pendingIds.addAll(ids);
      }
      out.add(copy);
    } else if (role == 'tool') {
      final id = item['tool_call_id']?.toString() ?? '';
      final index = pendingIds.indexOf(id);
      if (index < 0) continue;
      pendingIds.removeAt(index);
      out.add(Map<String, dynamic>.from(item));
    } else if (role == 'user') {
      closePending();
      out.add(Map<String, dynamic>.from(item));
    }
  }
  closePending();
  return out;
}
