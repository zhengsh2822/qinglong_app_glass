import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/agent/agent_context.dart';
import 'package:qinglong_app/agent/agent_session_store.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  group('远程 history 构建（验收单测 1）', () {
    test('只保留合法用户/助手文本与真实确认结果，排除当前最新用户消息', () {
      final sources = <AgentContextSource>[
        (fromUser: true, text: '  查一下任务A  ', hasCandidates: false),
        (fromUser: false, text: '任务A 当前每天 9 点运行', hasCandidates: false),
        (fromUser: true, text: '    ', hasCandidates: false),
        (fromUser: false, text: '', hasCandidates: false),
        (fromUser: false, text: '找到 3 个候选：', hasCandidates: true),
        (fromUser: false, text: '需要你确认后才能执行以下变更', hasCandidates: false),
        (fromUser: false, text: '请点击下方按钮确认执行本次变更', hasCandidates: false),
        (
          fromUser: false,
          text: '已修改定时任务「A」（ID 123）并回查确认已落库：每天 10 点',
          hasCandidates: false,
        ),
        (fromUser: false, text: '已取消：运行任务A', hasCandidates: false),
        (fromUser: false, text: '执行失败：权限不足', hasCandidates: false),
        (fromUser: true, text: '它的附加规则加一个早上8点', hasCandidates: false),
      ];

      final history = buildAgentContextHistory(
        sources,
        excludeLatestUser: true,
      );

      expect(history, <Map<String, String>>[
        <String, String>{'role': 'user', 'content': '查一下任务A'},
        <String, String>{'role': 'assistant', 'content': '任务A 当前每天 9 点运行'},
        <String, String>{
          'role': 'assistant',
          'content': '已修改定时任务「A」（ID 123）并回查确认已落库：每天 10 点',
        },
        <String, String>{'role': 'assistant', 'content': '已取消：运行任务A'},
        <String, String>{'role': 'assistant', 'content': '执行失败：权限不足'},
      ]);
      expect(history.where((e) => e['content'] == '它的附加规则加一个早上8点'), isEmpty);
      for (final item in history) {
        expect(item['role'], isIn(<String>['user', 'assistant']));
        expect((item['content'] ?? '').trim(), isNotEmpty);
      }
    });

    test('最多保留末尾 30 条，空会话返回非 null 的 []', () {
      final many = <AgentContextSource>[
        for (int i = 0; i < 45; i++)
          (fromUser: i.isEven, text: 'm$i', hasCandidates: false),
      ];
      final history = buildAgentContextHistory(many);
      expect(history, hasLength(30));
      expect(history.first['content'], 'm15');
      expect(history.last['content'], 'm44');
      expect(buildAgentContextHistory(const <AgentContextSource>[]), isEmpty);
      expect(buildAgentContextHistory(const <AgentContextSource>[]), isNotNull);
    });

    test('sendWithHistory 语义决策：清空传 []、恢复超时传 null（省略字段）', () {
      final entries = <AgentContextSource>[
        (fromUser: true, text: '旧对话', hasCandidates: false),
      ];
      final cleared = resolveAgentSendHistory(
        contextCleared: true,
        restoreCompleted: false,
        entries: entries,
        excludeLatestUser: false,
      );
      expect(cleared, isNotNull);
      expect(cleared, isEmpty);

      final timedOut = resolveAgentSendHistory(
        contextCleared: false,
        restoreCompleted: false,
        entries: entries,
        excludeLatestUser: false,
      );
      expect(timedOut, isNull);

      final emptyRestored = resolveAgentSendHistory(
        contextCleared: false,
        restoreCompleted: true,
        entries: const <AgentContextSource>[],
        excludeLatestUser: false,
      );
      expect(emptyRestored, isNotNull);
      expect(emptyRestored, isEmpty);
    });

    test('恢复等待：超时返回 false，按时完成返回 true', () async {
      final never = Completer<void>();
      expect(
        await waitForAgentContextRestore(
          contextReady: never.future,
          timeout: const Duration(milliseconds: 30),
        ),
        isFalse,
      );

      final slowOk = Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        await waitForAgentContextRestore(
          contextReady: slowOk,
          timeout: const Duration(seconds: 1),
        ),
        isTrue,
      );
      expect(await waitForAgentContextRestore(contextReady: null), isTrue);
    });
  });

  group('内置档工具历史配对修复（builtin 不割裂）', () {
    test('保留真实确认 tool 结果，补齐悬空 tool_calls 并丢弃孤立 tool', () {
      final sanitized = sanitizeAgentToolHistory(<Map<String, dynamic>>[
        <String, dynamic>{
          'role': 'tool',
          'tool_call_id': 'orphan',
          'content': 'x',
        },
        <String, dynamic>{
          'role': 'assistant',
          'content': '',
          'tool_calls': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'c1', 'type': 'function'},
            <String, dynamic>{'id': 'c2', 'type': 'function'},
          ],
        },
        <String, dynamic>{
          'role': 'tool',
          'tool_call_id': 'c1',
          'content': '已执行成功',
        },
        <String, dynamic>{'role': 'user', 'content': '改好了吗'},
      ]);

      final roles = sanitized.map((e) => e['role']).toList();
      expect(roles, <String>['assistant', 'tool', 'tool', 'user']);
      expect(sanitized[1]['tool_call_id'], 'c1');
      expect(sanitized[1]['content'], '已执行成功');
      expect(sanitized[2]['tool_call_id'], 'c2');
      expect(sanitized[2]['content'], kAgentUnconfirmedToolResult);
      expect(sanitized.where((e) => e['tool_call_id'] == 'orphan'), isEmpty);
    });
  });

  group('远程 sessionId 持久化与存储锁', () {
    test('sessionId 按会话 key 隔离读写，clear 同步删除 sessionId', () async {
      final keyA = AgentSessionStore.keyFor('远程服务', 0, host: 'a.example.com');
      final keyB = AgentSessionStore.keyFor('远程服务', 0, host: 'b.example.com');
      await AgentSessionStore.saveRemoteSessionId(keyA, 'sid_A');
      await AgentSessionStore.saveRemoteSessionId(keyB, 'sid_B');

      expect(AgentSessionStore.loadRemoteSessionId(keyA), 'sid_A');
      expect(AgentSessionStore.loadRemoteSessionId(keyB), 'sid_B');

      await AgentSessionStore.clear(keyA);
      expect(AgentSessionStore.loadRemoteSessionId(keyA), isEmpty);
      expect(AgentSessionStore.loadRemoteSessionId(keyB), 'sid_B');

      await AgentSessionStore.saveRemoteSessionId(keyB, '   ');
      expect(AgentSessionStore.loadRemoteSessionId(keyB), isEmpty);
    });

    test('并发 append 与 clear 串行执行，clear 后不会复活旧 meta', () async {
      final key = AgentSessionStore.keyFor('远程服务', 1, host: 'c.example.com');
      await AgentSessionStore.appendEntries(key, <Map<String, dynamic>>[
        <String, dynamic>{'fromUser': true, 'text': 'before'},
      ], atIndex: 0);
      await Future.wait(<Future<void>>[
        AgentSessionStore.appendEntries(key, <Map<String, dynamic>>[
          <String, dynamic>{'fromUser': false, 'text': 'inflight'},
        ], atIndex: 1),
        AgentSessionStore.clear(key),
      ]);
      expect((await AgentSessionStore.loadRecent(key)).total, 0);

      // 空历史写入不会为已清空的 key 重建 :meta。
      await AgentSessionStore.saveHistory(key, const <Map<String, dynamic>>[]);
      expect(SpUtil.getString('$key:meta'), isEmpty);
    });
  });
}
