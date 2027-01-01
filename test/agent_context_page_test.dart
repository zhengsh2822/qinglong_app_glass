import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/agent/agent_config.dart';
import 'package:qinglong_app/agent/agent_protocol.dart';
import 'package:qinglong_app/agent/agent_session_store.dart';
import 'package:qinglong_app/agent/agent_page.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber;
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/agent_test_server.dart';

/// 替换 TestWidgetsFlutterBinding 默认返回 400 的 mock 覆盖，使用真实本地回环 HttpClient。
class _LocalHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..idleTimeout = const Duration(seconds: 10);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final String remoteKey = AgentSessionStore.keyFor('远程服务', 0, host: '');

  setUp(() async {
    HttpOverrides.global = _LocalHttpOverrides();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    AgentConfigStore.clearSecretCache();
    appearanceMode.value = modeCyber;
    await SpUtil.putInt(spThemeStyle, modeCyber);
    await SpUtil.putString('agent_scopes_v1', 'crons:read,crons');
  });

  tearDown(() {
    HttpOverrides.global = null;
    AgentConfigStore.clearSecretCache();
  });

  Widget buildApp(Widget home) => ProviderScope(
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: home,
    ),
  );

  Finder entryText(String needle) => find.byWidgetPredicate(
    (Widget w) =>
        w is CopyableSelectableText && (w.data ?? '').contains(needle),
    skipOffstage: false,
  );

  Future<void> pumpReal(WidgetTester tester, {int rounds = 5}) async {
    for (int i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> pumpUntilReal(
    WidgetTester tester,
    bool Function() condition, {
    String reason = '',
  }) async {
    for (int i = 0; i < 120; i++) {
      if (condition()) {
        await pumpReal(tester, rounds: 2);
        return;
      }
      await pumpReal(tester, rounds: 1);
    }
    if (condition()) return;
    fail('等待超时：$reason');
  }

  Future<void> tearDownPage(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
  }

  Future<void> sendText(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byTooltip('发送'));
    await tester.pump();
  }

  Future<void> useRemote(AgentTestServer server) async {
    await SpUtil.putString('agent_backend_v1', 'remote');
    await SpUtil.putString('agent_remote_endpoint_v1', server.endpoint);
    AgentConfigStore.clearSecretCache();
  }

  Map<String, dynamic> entryJson({
    required bool fromUser,
    required String text,
    List<Map<String, dynamic>> candidates = const <Map<String, dynamic>>[],
  }) => <String, dynamic>{
    'fromUser': fromUser,
    'text': text,
    'isError': false,
    'candidates': candidates,
  };

  group('AI 页面多轮 history 与远程 sessionId 验收', () {
    testWidgets('重进/重建页面仍带 history 与持久化 sessionId，过滤机械提示且不含本次 text', (
      tester,
    ) async {
      var count = 0;
      final server = await AgentTestServer.start(
        handler: (req) {
          count++;
          return <String, dynamic>{
            'sessionId': count == 1 ? 'sid_core_new' : req.body['sessionId'],
            'events': <Map<String, dynamic>>[
              <String, dynamic>{
                'type': 'message',
                'text': '收到：${req.body['text']}',
              },
            ],
          };
        },
      );
      addTearDown(server.close);
      await useRemote(server);

      await AgentSessionStore.appendEntries(remoteKey, <Map<String, dynamic>>[
        entryJson(fromUser: true, text: '查一下任务A'),
        entryJson(
          fromUser: false,
          text: '找到 1 个候选：',
          candidates: <Map<String, dynamic>>[
            const AgentCandidate(id: '1', title: '任务A').toJson(),
          ],
        ),
        entryJson(fromUser: false, text: '需要你确认后才能执行以下变更'),
        entryJson(fromUser: false, text: '已修改定时任务「A」（ID 123）并回查确认已落库：每天 10 点'),
      ], atIndex: 0);
      await AgentSessionStore.saveRemoteSessionId(remoteKey, 'sid_saved_42');

      await tester.pumpWidget(buildApp(const AgentPage(key: ValueKey(1))));
      await pumpUntilReal(
        tester,
        () => entryText('已修改定时任务「A」').evaluate().isNotEmpty,
        reason: '首屏恢复会话',
      );

      await sendText(tester, '它的附加规则加一个早上8点');
      await pumpUntilReal(
        tester,
        () =>
            server.messageBodies.length == 1 &&
            entryText('收到：它的附加规则加一个早上8点').evaluate().isNotEmpty,
        reason: '第一轮远程回复',
      );

      final body1 = server.messageBodies.single;
      expect(body1['text'], '它的附加规则加一个早上8点');
      expect(body1['sessionId'], 'sid_saved_42');
      final h1 = body1['history'] as List;
      expect(h1, isNotNull);
      expect(h1, <Map<String, dynamic>>[
        <String, String>{'role': 'user', 'content': '查一下任务A'},
        <String, String>{
          'role': 'assistant',
          'content': '已修改定时任务「A」（ID 123）并回查确认已落库：每天 10 点',
        },
      ]);

      // 模拟重进页面：dispose 旧实例与页面后新建实例，sessionId 应从本地持久化读回。
      await tearDownPage(tester);
      await pumpReal(tester, rounds: 5);
      expect(AgentSessionStore.loadRemoteSessionId(remoteKey), 'sid_core_new');

      await tester.pumpWidget(buildApp(const AgentPage(key: ValueKey(2))));
      await pumpUntilReal(
        tester,
        () => entryText('它的附加规则加一个早上8点').evaluate().isNotEmpty,
        reason: '重进页面恢复上次对话',
      );
      await sendText(tester, '它的主定时改成晚上9点');
      await pumpUntilReal(
        tester,
        () =>
            server.messageBodies.length == 2 &&
            entryText('收到：它的主定时改成晚上9点').evaluate().isNotEmpty,
        reason: '第二轮远程回复',
      );

      final body2 = server.messageBodies[1];
      expect(body2['sessionId'], 'sid_core_new');
      final h2 = body2['history'] as List;
      final contents = <String>[
        for (final m in h2) (m as Map)['content'].toString(),
      ];
      expect(contents, contains('它的附加规则加一个早上8点'));
      expect(contents, contains('收到：它的附加规则加一个早上8点'));
      expect(contents, isNot(contains('它的主定时改成晚上9点')));

      await tearDownPage(tester);
    });

    testWidgets('清空会话后第一次发送带 history: [] 且 sessionId 重置，后续恢复正常列表', (
      tester,
    ) async {
      int count = 0;
      final server = await AgentTestServer.start(
        handler: (req) {
          count++;
          return <String, dynamic>{
            'sessionId': 'sid_after_clear_$count',
            'events': <Map<String, dynamic>>[
              <String, dynamic>{'type': 'message', 'text': '全新答复$count'},
            ],
          };
        },
      );
      addTearDown(server.close);
      await useRemote(server);

      await AgentSessionStore.appendEntries(remoteKey, <Map<String, dynamic>>[
        entryJson(fromUser: true, text: '清空前聊的是任务B'),
        entryJson(fromUser: false, text: '任务B 每天 8 点'),
      ], atIndex: 0);
      await AgentSessionStore.saveRemoteSessionId(
        remoteKey,
        'sid_before_clear',
      );

      await tester.pumpWidget(buildApp(const AgentPage()));
      await pumpUntilReal(
        tester,
        () =>
            find.textContaining('当前后端：远程服务').evaluate().isNotEmpty &&
            entryText('清空前聊的是任务B').evaluate().isNotEmpty,
        reason: '清空前后端与旧会话就绪',
      );

      await tester.tap(find.byTooltip('清空会话'));
      await pumpReal(tester, rounds: 8);
      expect((await AgentSessionStore.loadRecent(remoteKey)).total, 0);
      expect(AgentSessionStore.loadRemoteSessionId(remoteKey), isEmpty);

      await sendText(tester, '清空后的全新话题');
      await pumpUntilReal(
        tester,
        () =>
            server.messageBodies.length == 1 &&
            entryText('全新答复1').evaluate().isNotEmpty,
        reason: '清空后第一次远程回复',
      );

      final first = server.messageBodies[0];
      expect(first.containsKey('history'), isTrue);
      expect(first['history'], isA<List<dynamic>>());
      expect(first['history'] as List, isEmpty);
      expect(first['sessionId'], '');

      // Core 分配新 sessionId 后应持久化，并在后续发送中保持；history 只含新话题。
      await pumpUntilReal(
        tester,
        () =>
            AgentSessionStore.loadRemoteSessionId(remoteKey) ==
            'sid_after_clear_1',
        reason: '新 sessionId 持久化',
      );
      await sendText(tester, '它的主定时再改一下');
      await pumpUntilReal(
        tester,
        () => server.messageBodies.length == 2,
        reason: '清空后第二次远程请求',
      );

      final second = server.messageBodies[1];
      expect(second['sessionId'], 'sid_after_clear_1');
      final contents = <String>[
        for (final m in second['history'] as List)
          (m as Map)['content'].toString(),
      ];
      expect(contents, contains('清空后的全新话题'));
      expect(contents, contains('全新答复1'));
      expect(contents, isNot(contains('清空前聊的是任务B')));
      expect(contents, isNot(contains('它的主定时再改一下')));

      await tearDownPage(tester);
    });

    testWidgets('恢复未完成时先等待恢复，不会把空 [] 发给 Core，恢复结果与界面一致', (tester) async {
      final completer = Completer<AgentSessionWindow>();
      bool loaderCalled = false;
      final server = await AgentTestServer.start();
      addTearDown(server.close);
      await useRemote(server);

      await tester.pumpWidget(
        buildApp(
          AgentPage(
            sessionLoader: (key, limit) {
              loaderCalled = true;
              return completer.future;
            },
          ),
        ),
      );
      await pumpUntilReal(
        tester,
        () =>
            loaderCalled &&
            find.textContaining('当前后端：远程服务').evaluate().isNotEmpty,
        reason: '进入本地历史恢复中状态',
      );

      await sendText(tester, '恢复完成后发送');
      await pumpReal(tester, rounds: 5);
      expect(server.messageBodies, isEmpty, reason: '本地历史尚未恢复完成前不应抢先把不完整历史发出去');

      completer.complete(
        const AgentSessionWindow(
          entries: <Map<String, dynamic>>[
            <String, dynamic>{'fromUser': true, 'text': '磁盘里的旧问题'},
            <String, dynamic>{'fromUser': false, 'text': '磁盘里的旧回答'},
          ],
          startIndex: 0,
          total: 2,
        ),
      );

      await pumpUntilReal(
        tester,
        () => server.messageBodies.length == 1,
        reason: '恢复完成后发出请求',
      );
      final body = server.messageBodies.single;
      expect(body['history'], <Map<String, dynamic>>[
        <String, String>{'role': 'user', 'content': '磁盘里的旧问题'},
        <String, String>{'role': 'assistant', 'content': '磁盘里的旧回答'},
      ]);
      expect(entryText('磁盘里的旧问题').evaluate(), isNotEmpty);
      expect(entryText('恢复完成后发送').evaluate(), isNotEmpty);

      await tearDownPage(tester);
    });

    testWidgets('恢复等待超时仍未完成：省略 history 字段（null 兜底），绝不传 []', (tester) async {
      final completer = Completer<AgentSessionWindow>();
      bool loaderCalled = false;
      final server = await AgentTestServer.start();
      addTearDown(server.close);
      await useRemote(server);

      await tester.pumpWidget(
        buildApp(
          AgentPage(
            contextRestoreTimeout: const Duration(milliseconds: 50),
            sessionLoader: (key, limit) {
              loaderCalled = true;
              return completer.future;
            },
          ),
        ),
      );
      await pumpUntilReal(
        tester,
        () =>
            loaderCalled &&
            find.textContaining('当前后端：远程服务').evaluate().isNotEmpty,
        reason: '进入永不完成的恢复状态',
      );

      await sendText(tester, '超时兜底提问');
      // 推进 fake clock 触发 50ms 超时，再泵真实 IO 完成 HTTP 收发。
      await tester.pump(const Duration(milliseconds: 80));
      await pumpUntilReal(
        tester,
        () => server.messageBodies.length == 1,
        reason: '恢复超时后走服务端兜底发送',
      );

      final body = server.messageBodies.single;
      expect(body['text'], '超时兜底提问');
      expect(
        body['history'] is List,
        isFalse,
        reason: '恢复超时绝不能传空数组 [] 清掉 Core 上下文，实际 body=$body',
      );
      expect(body['history'], isNull);

      await tearDownPage(tester);
    });

    testWidgets('点击确认卡后不自动 send；确认结果文本进入下一轮 history 供模型判断', (tester) async {
      int msgCount = 0;
      final server = await AgentTestServer.start(
        handler: (req) {
          if (req.path.endsWith('/v1/agent/confirm')) {
            return <String, dynamic>{
              'events': <Map<String, dynamic>>[
                <String, dynamic>{
                  'type': 'message',
                  'text': '已修改定时任务「任务C」（ID 123）并回查确认已落库',
                },
              ],
            };
          }
          msgCount++;
          if (msgCount == 1) {
            return <String, dynamic>{
              'sessionId': 'sid_confirm_1',
              'events': <Map<String, dynamic>>[
                <String, dynamic>{
                  'type': 'needConfirmation',
                  'text': '需要你确认后才能执行以下变更',
                  'pending': <String, dynamic>{
                    'id': 'act_123',
                    'toolName': 'run_task',
                    'arguments': <String, dynamic>{'id': '123'},
                    'summary': '修改任务C',
                  },
                },
              ],
            };
          }
          return <String, dynamic>{
            'sessionId': req.body['sessionId'],
            'events': <Map<String, dynamic>>[
              <String, dynamic>{'type': 'message', 'text': '是的，已经改好了'},
            ],
          };
        },
      );
      addTearDown(server.close);
      await useRemote(server);

      await tester.pumpWidget(buildApp(const AgentPage()));
      await pumpUntilReal(
        tester,
        () => find.textContaining('当前后端：远程服务').evaluate().isNotEmpty,
        reason: '远程后端就绪',
      );

      await sendText(tester, '把任务C的定时改成晚上9点');
      await pumpUntilReal(
        tester,
        () => find.text('确认执行').evaluate().isNotEmpty,
        reason: '确认卡出现',
      );
      expect(server.messageBodies, hasLength(1));

      await tester.tap(find.text('确认执行'));
      await pumpUntilReal(
        tester,
        () => entryText('已修改定时任务「任务C」').evaluate().isNotEmpty,
        reason: '确认执行结果上屏',
      );
      await pumpReal(tester, rounds: 6);

      // 严禁确认后自动再调 send：此时 /message 仍只有第一次请求。
      expect(server.messageBodies, hasLength(1));
      expect(server.confirmBodies, hasLength(1));
      expect(server.confirmBodies.single['sessionId'], 'sid_confirm_1');
      expect(server.confirmBodies.single['approved'], isTrue);

      await sendText(tester, '改好了吗');
      await pumpUntilReal(
        tester,
        () =>
            server.messageBodies.length == 2 &&
            entryText('是的，已经改好了').evaluate().isNotEmpty,
        reason: '确认后的追问回复',
      );

      final body = server.messageBodies.last;
      final h = body['history'] as List;
      final contents = <String>[
        for (final m in h) (m as Map)['content'].toString(),
      ];
      expect(contents, contains('已修改定时任务「任务C」（ID 123）并回查确认已落库'));
      expect(contents, isNot(contains('需要你确认后才能执行以下变更')));
      expect(contents, isNot(contains('改好了吗')));
      expect(body['sessionId'], 'sid_confirm_1');

      await tearDownPage(tester);
    });

    testWidgets('内置档 builtin 调用路径不变：仍走模型 send，不访问远程 /v1/agent 接口', (
      tester,
    ) async {
      final server = await AgentTestServer.start(
        handler: (req) {
          return <String, dynamic>{
            'choices': <Map<String, dynamic>>[
              <String, dynamic>{
                'message': <String, dynamic>{
                  'role': 'assistant',
                  'content': '内置回复：收到',
                },
              },
            ],
          };
        },
      );
      addTearDown(server.close);

      await tester.runAsync(
        () => AgentConfigStore.save(
          AgentConfig(
            backendType: AgentBackendType.builtin,
            llmBaseUrl: server.endpoint,
            llmApiKey: 'sk-test',
            llmModel: 'test-model',
          ),
        ),
      );
      final builtinKey = AgentSessionStore.keyFor('App 内置', 0, host: '');
      await AgentSessionStore.appendEntries(builtinKey, <Map<String, dynamic>>[
        entryJson(fromUser: true, text: '内置旧问题'),
        entryJson(fromUser: false, text: '内置旧回答'),
      ], atIndex: 0);
      await AgentSessionStore.saveHistory(builtinKey, <Map<String, dynamic>>[
        <String, dynamic>{'role': 'user', 'content': '内置旧问题'},
        <String, dynamic>{'role': 'assistant', 'content': '内置旧回答'},
      ]);

      await tester.pumpWidget(buildApp(const AgentPage()));
      await pumpUntilReal(
        tester,
        () => find.textContaining('当前后端：App 内置').evaluate().isNotEmpty,
        reason: '内置后端就绪',
      );

      await sendText(tester, '内置档你好');
      await pumpUntilReal(
        tester,
        () =>
            server.llmBodies.isNotEmpty &&
            entryText('内置回复：收到').evaluate().isNotEmpty,
        reason: '内置档模型回复',
      );

      expect(server.messageBodies, isEmpty);
      expect(server.confirmBodies, isEmpty);
      final messages = server.llmBodies.single['messages'] as List;
      final contents = <String>[
        for (final m in messages)
          if ((m as Map)['content'] != null) m['content'].toString(),
      ];
      expect(contents, contains('内置旧问题'));
      expect(contents, contains('内置旧回答'));
      expect(contents, contains('内置档你好'));

      await tearDownPage(tester);
    });
  });
}
