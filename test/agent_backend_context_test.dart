import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/agent/agent_backend_builtin.dart';
import 'package:qinglong_app/agent/agent_backend_remote.dart';
import 'package:qinglong_app/agent/agent_config.dart';
import 'package:qinglong_app/agent/agent_protocol.dart';
import 'package:qinglong_app/agent/agent_tools.dart';

import 'helpers/agent_test_server.dart';

class _FakeToolExecutor extends QingLongToolExecutor {
  final List<String> executed = <String>[];

  _FakeToolExecutor() : super(0, scopes: const <String>{'crons', 'crons:read'});

  @override
  Future<String> execute(String name, Map<String, dynamic> args) async {
    executed.add('$name:$args');
    return '{"ok":true,"name":"${args['name'] ?? '任务A'}","schedule":"0 21 * * *"}';
  }
}

Map<String, dynamic> _openAiText(String text) => <String, dynamic>{
  'choices': <Map<String, dynamic>>[
    <String, dynamic>{
      'message': <String, dynamic>{'role': 'assistant', 'content': text},
    },
  ],
};

void _expectValidToolSequence(List<dynamic> messages) {
  final pending = <String>{};
  for (final raw in messages) {
    final m = Map<String, dynamic>.from(raw as Map);
    final role = m['role']?.toString();
    if (role == 'assistant') {
      expect(
        pending,
        isEmpty,
        reason: 'assistant 前存在未闭环 tool_calls: $messages',
      );
      final calls = m['tool_calls'];
      if (calls is List) {
        for (final c in calls) {
          pending.add(c['id'].toString());
        }
      }
    } else if (role == 'tool') {
      final id = m['tool_call_id']?.toString() ?? '';
      expect(pending.remove(id), isTrue, reason: '孤立 tool 消息: $messages');
    } else {
      expect(pending, isEmpty, reason: '$role 前存在未闭环 tool_calls: $messages');
    }
  }
  expect(pending, isEmpty, reason: '末尾存在悬空 tool_calls: $messages');
}

void main() {
  group('RemoteAgentBackend 远程协议', () {
    test(
      'initialSessionId、history 三态、/confirm 不额外 send、resetSession',
      () async {
        final server = await AgentTestServer.start(
          handler: (req) {
            if (req.path.endsWith('/v1/agent/confirm')) {
              return <String, dynamic>{
                'sessionId': 'sid_confirm_updated',
                'events': <Map<String, dynamic>>[
                  <String, dynamic>{'type': 'message', 'text': '已修改并回查确认已落库'},
                ],
              };
            }
            return <String, dynamic>{
              'sessionId': 'sid_core_new',
              'events': <Map<String, dynamic>>[
                <String, dynamic>{'type': 'message', 'text': '收到'},
              ],
            };
          },
        );
        addTearDown(server.close);

        final changed = <String>[];
        final live = RemoteAgentBackend(
          config: AgentConfig(
            backendType: AgentBackendType.remote,
            remoteEndpoint: server.endpoint,
            remoteToken: 'tok123',
            useSkill: true,
          ),
          initialSessionId: 'sid_init',
          onSessionIdChanged: changed.add,
        );
        addTearDown(live.dispose);
        final AgentBackend base = live;
        expect(base is ContextAwareAgentBackend, isTrue);

        // 1. sendWithHistory 带非空 history：原样发送并更新 sessionId + 回调持久化。
        await live
            .sendWithHistory(
              '第二句',
              history: <Map<String, String>>[
                <String, String>{'role': 'user', 'content': '第一句'},
              ],
            )
            .toList();
        expect(server.messageBodies, hasLength(1));
        final body1 = server.messageBodies[0];
        expect(body1['sessionId'], 'sid_init');
        expect(body1['useSkill'], isTrue);
        expect(body1['history'], <Map<String, dynamic>>[
          <String, String>{'role': 'user', 'content': '第一句'},
        ]);
        final req1 = server.remoteRequests[0];
        expect(req1.headers['authorization'], 'Bearer tok123');
        expect(req1.headers['content-type'], contains('application/json'));
        expect(live.sessionId, 'sid_core_new');
        expect(changed, contains('sid_core_new'));

        // 2. history: [] 空数组显式发送，不可被当成 null 省略。
        await live
            .sendWithHistory('清空后第一句', sessionId: '', history: const [])
            .toList();
        final body2 = server.messageBodies[1];
        expect(body2['sessionId'], '');
        expect(body2.containsKey('history'), isTrue);
        expect(
          body2['history'],
          isA<List>().having((l) => l.length, 'length', 0),
        );

        // 3. history: null 省略字段（服务端记忆兜底），legacy send 也保持不带 history。
        await live.sendWithHistory('兜底消息', history: null).toList();
        expect(server.messageBodies[2].containsKey('history'), isFalse);
        await live.send('legacy send').toList();
        expect(server.messageBodies[3].containsKey('history'), isFalse);
        expect(server.messageBodies[3]['sessionId'], 'sid_core_new');

        // 4. /confirm 只调确认端点，绝不额外自动 send。
        final beforeConfirmMessages = server.messageBodies.length;
        final confirmEvent = await live.confirm(
          const AgentPendingAction(
            id: 'a1',
            toolName: 'run_task',
            arguments: <String, dynamic>{'id': '1'},
            summary: '运行任务A',
          ),
          true,
        );
        expect(confirmEvent.text, '已修改并回查确认已落库');
        expect(server.messageBodies.length, beforeConfirmMessages);
        expect(server.confirmBodies, hasLength(1));
        expect(server.confirmBodies.single['sessionId'], 'sid_core_new');
        expect(live.sessionId, 'sid_confirm_updated');
        expect(changed.last, 'sid_confirm_updated');

        // 5. resetSession 归零，下一次发送 sessionId 为 ''。
        live.resetSession();
        expect(live.sessionId, '');
        await live.sendWithHistory('新会话', history: const []).toList();
        expect(server.messageBodies.last['sessionId'], '');
      },
    );
  });

  group('BuiltinAgentBackend 上下文闭环（内置档不割裂）', () {
    test('内置档不实现 ContextAwareAgentBackend，send 接口不变', () {
      final builtin = BuiltinAgentBackend(
        config: const AgentConfig(),
        executor: _FakeToolExecutor(),
      );
      addTearDown(builtin.dispose);
      expect(builtin is ContextAwareAgentBackend, isFalse);
    });

    test('只读工具结果写入 _history；确认结果闭环入历史且后续请求 tool 配对合法', () async {
      int call = 0;
      final server = await AgentTestServer.start(
        handler: (req) {
          call++;
          if (req.path.endsWith('/chat/completions')) {
            final tools = req.body['tools'];
            if (tools is List && call == 1) {
              // 第一次模型调用：返回一个需要确认的工具调用。
              return <String, dynamic>{
                'choices': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'message': <String, dynamic>{
                      'role': 'assistant',
                      'content': '',
                      'tool_calls': <Map<String, dynamic>>[
                        <String, dynamic>{
                          'id': 'call_confirm_1',
                          'type': 'function',
                          'function': <String, dynamic>{
                            'name': 'run_task',
                            'arguments': '{"id":"1","name":"任务A"}',
                          },
                        },
                      ],
                    },
                  },
                ],
              };
            }
            if (tools is List) {
              // 新一次 send 的工具阶段：直接给出文本答复。
              return _openAiText('已经改好了');
            }
            // _summarize 无 tools 调用：返回确认执行总结。
            return _openAiText('已修改任务A并回查确认已落库');
          }
          return _openAiText('fallback');
        },
      );
      addTearDown(server.close);

      final executor = _FakeToolExecutor();
      final backend = BuiltinAgentBackend(
        config: AgentConfig(
          llmBaseUrl: server.endpoint,
          llmApiKey: 'k',
          llmModel: 'm',
          scopes: const <String>{'crons', 'crons:read'},
        ),
        executor: executor,
      );
      addTearDown(backend.dispose);

      final events = await backend.send('运行任务A').toList();
      final confirmEvent = events.last;
      expect(confirmEvent.type, AgentEventType.needConfirmation);
      final action = confirmEvent.pending!;
      expect(
        backend.historySnapshot().any((m) => m['tool_calls'] != null),
        isTrue,
      );

      // 点击确认：执行工具 + 一次总结，结果必须写入 _history。
      final confirmed = await backend.confirm(action, true);
      expect(confirmed.text, '已修改任务A并回查确认已落库');
      expect(executor.executed, hasLength(1));
      final snap = backend.historySnapshot();
      expect(
        snap.any(
          (m) =>
              m['role'] == 'tool' &&
              m['tool_call_id'] == 'call_confirm_1' &&
              m['content'].toString().contains('0 21 * * *'),
        ),
        isTrue,
      );
      expect(snap.last['role'], 'assistant');
      expect(snap.last['content'], '已修改任务A并回查确认已落库');

      // 下一轮模型请求：messages 包含确认结果且 tool_calls 配对完整，不再误报未执行。
      final nextEvents = await backend.send('改好了吗').toList();
      expect(nextEvents.last.text, '已经改好了');
      final lastLlm = server.llmBodies.last;
      final messages = lastLlm['messages'] as List;
      _expectValidToolSequence(messages);
      expect(
        messages.any(
          (m) =>
              m is Map &&
              m['role'] == 'tool' &&
              m['content'].toString().contains('已修改任务A并回查确认已落库'),
        ),
        isTrue,
      );
    });

    test('只读工具结果持久化进 _history，绕过确认发新消息自动闭环旧 tool_calls', () async {
      int chatCalls = 0;
      final server = await AgentTestServer.start(
        handler: (req) {
          chatCalls++;
          final tools = req.body['tools'];
          if (chatCalls == 1 && tools is List) {
            return <String, dynamic>{
              'choices': <Map<String, dynamic>>[
                <String, dynamic>{
                  'message': <String, dynamic>{
                    'role': 'assistant',
                    'content': '',
                    'tool_calls': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'id': 'call_read_1',
                        'type': 'function',
                        'function': <String, dynamic>{
                          'name': 'list_tasks',
                          'arguments': '{}',
                        },
                      },
                    ],
                  },
                },
              ],
            };
          }
          if (chatCalls == 2) {
            return _openAiText('任务A 当前每天 9 点');
          }
          if (chatCalls == 3 && tools is List) {
            return <String, dynamic>{
              'choices': <Map<String, dynamic>>[
                <String, dynamic>{
                  'message': <String, dynamic>{
                    'role': 'assistant',
                    'content': '',
                    'tool_calls': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'id': 'call_write_pending',
                        'type': 'function',
                        'function': <String, dynamic>{
                          'name': 'run_task',
                          'arguments': '{"id":"1","name":"任务A"}',
                        },
                      },
                    ],
                  },
                },
              ],
            };
          }
          return _openAiText('好的，先不执行');
        },
      );
      addTearDown(server.close);

      final backend = BuiltinAgentBackend(
        config: AgentConfig(
          llmBaseUrl: server.endpoint,
          llmApiKey: 'k',
          llmModel: 'm',
          scopes: const <String>{'crons', 'crons:read'},
        ),
        executor: _FakeToolExecutor(),
      );
      addTearDown(backend.dispose);

      await backend.send('查任务A').toList();
      final afterRead = backend.historySnapshot();
      expect(
        afterRead.any(
          (m) => m['role'] == 'tool' && m['tool_call_id'] == 'call_read_1',
        ),
        isTrue,
        reason: '只读工具结果必须写入持久化 _history，不能只留在临时 messages',
      );

      final second = await backend.send('改一下任务').toList();
      final pendingAction = second.last.pending;
      expect(pendingAction, isNotNull);

      // 用户不点确认直接发新消息：旧 tool_call 被闭环且 pending 被作废。
      await backend.send('算了，今天先别动').toList();
      final closed = backend.historySnapshot();
      expect(
        closed.any(
          (m) =>
              m['role'] == 'tool' &&
              m['tool_call_id'] == 'call_write_pending' &&
              m['content'].toString().contains('未确认'),
        ),
        isTrue,
      );
      _expectValidToolSequence(
        server.llmBodies.last['messages'] as List<dynamic>,
      );
      final staleConfirm = await backend.confirm(pendingAction!, true);
      expect(staleConfirm.type, AgentEventType.error);
    });

    test('restoreHistory 清理旧版本遗留的悬空 tool_calls 与孤立 tool', () {
      final backend = BuiltinAgentBackend(
        config: const AgentConfig(),
        executor: _FakeToolExecutor(),
      );
      addTearDown(backend.dispose);
      backend.restoreHistory(<Map<String, dynamic>>[
        <String, dynamic>{
          'role': 'assistant',
          'content': '',
          'tool_calls': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'legacy_1', 'type': 'function'},
          ],
        },
        <String, dynamic>{
          'role': 'tool',
          'tool_call_id': 'bad_orphan',
          'content': 'x',
        },
      ]);
      final snap = backend.historySnapshot();
      expect(snap.length, 2);
      expect(snap[1]['role'], 'tool');
      expect(snap[1]['tool_call_id'], 'legacy_1');
    });
  });
}
