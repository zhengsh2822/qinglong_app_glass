import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber;
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/version_prompt_guard.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingDialogObserver extends NavigatorObserver {
  int promptPushCount = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (VersionPromptGuard.isPromptRoute(route)) promptPushCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initSp() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, modeCyber);
    appearanceMode.value = modeCyber;
  }

  tearDown(() {
    appearanceMode.value = modeCyber;
  });

  group('shouldAutoRemindForVersion 原提醒规则保持不变', () {
    test('手动刷新（autoRemind=false）有新版本时恒提示，不受已提醒记录影响', () {
      expect(
        shouldAutoRemindForVersion(
          autoRemind: false,
          newByNo: true,
          newByTime: false,
          githubNo: 25,
          remindNo: 99,
          latestEpoch: 1000,
          remindAt: 999999,
        ),
        isTrue,
      );
    });

    test('冷启动自动提醒：未提醒过的序号/时间版本才提示', () {
      expect(
        shouldAutoRemindForVersion(
          autoRemind: true,
          newByNo: true,
          newByTime: false,
          githubNo: 26,
          remindNo: 25,
          latestEpoch: 2000,
          remindAt: 1000,
        ),
        isTrue,
      );
      expect(
        shouldAutoRemindForVersion(
          autoRemind: true,
          newByNo: false,
          newByTime: true,
          githubNo: 0,
          remindNo: 0,
          latestEpoch: 2000,
          remindAt: 1000,
        ),
        isTrue,
      );
    });

    test('冷启动自动提醒：同一版本已提醒过则不再打扰（序号与时间两条路径）', () {
      expect(
        shouldAutoRemindForVersion(
          autoRemind: true,
          newByNo: true,
          newByTime: false,
          githubNo: 25,
          remindNo: 25,
          latestEpoch: 2000,
          remindAt: 0,
        ),
        isFalse,
      );
      expect(
        shouldAutoRemindForVersion(
          autoRemind: false,
          newByNo: false,
          newByTime: true,
          githubNo: 0,
          remindNo: 0,
          latestEpoch: 2000,
          remindAt: 2000,
        ),
        isTrue,
      );
      expect(
        shouldAutoRemindForVersion(
          autoRemind: true,
          newByNo: false,
          newByTime: true,
          githubNo: 0,
          remindNo: 0,
          latestEpoch: 2000,
          remindAt: 2000,
        ),
        isFalse,
      );
    });
  });

  group('VersionPromptGuard 互斥与路由生命周期', () {
    test('检测进行中并发触发只执行一次，结束后恢复正常触发', () async {
      final guard = VersionPromptGuard();
      final gate = Completer<void>();
      int runCount = 0;
      final results = <Future<bool>>[];

      results.add(
        guard.runExclusive(() async {
          runCount++;
          await gate.future;
        }),
      );
      // 同一微任务帧内模拟快速连点/双击
      for (int i = 0; i < 5; i++) {
        results.add(
          guard.runExclusive(() async {
            runCount++;
          }),
        );
      }

      expect(guard.isChecking, isTrue);
      expect(guard.isBusy, isTrue);
      expect(runCount, 1);

      gate.complete();
      final List<bool> accepted = await Future.wait(results);
      expect(accepted, <bool>[true, false, false, false, false, false]);
      expect(runCount, 1);
      expect(guard.isBusy, isFalse);

      await guard.runExclusive(() async {
        runCount++;
      });
      expect(runCount, 2);
    });

    test('任务抛异常时锁在 finally 释放，不会永久卡死', () async {
      final guard = VersionPromptGuard();
      await expectLater(
        guard.runExclusive(() async {
          throw StateError('模拟网络层未捕获异常');
        }),
        throwsA(isA<StateError>()),
      );
      expect(guard.isBusy, isFalse);
      expect(await guard.runExclusive(() async {}), isTrue);
    });

    test('弹窗路由 didRemove（removeRoute 直接移除路径）时立即释放占用', () async {
      final guard = VersionPromptGuard();
      final route = RawDialogRoute<void>(
        pageBuilder: (c, a, s) => const SizedBox.shrink(),
        settings: const RouteSettings(
          name: VersionPromptGuard.githubDialogRouteName,
        ),
      );

      guard.navigatorObserver.didPush(route, null);
      expect(guard.hasOpenDialog, isTrue);
      expect(await guard.runExclusive(() async {}), isFalse);

      guard.navigatorObserver.didRemove(route, null);
      expect(guard.hasOpenDialog, isFalse);
      expect(guard.isBusy, isFalse);
      expect(await guard.runExclusive(() async {}), isTrue);
    });

    test('未打版本提示标签的普通路由不占用版本守卫', () async {
      final guard = VersionPromptGuard();
      final normal = RawDialogRoute<void>(
        pageBuilder: (c, a, s) => const SizedBox.shrink(),
        settings: const RouteSettings(name: '/normal_dialog'),
      );
      guard.navigatorObserver.didPush(normal, null);
      expect(guard.hasOpenDialog, isFalse);
      expect(guard.isBusy, isFalse);
      guard.navigatorObserver.didRemove(normal, null);
    });
  });

  group('真实 showConfirmDialog 弹窗集成测试', () {
    Future<void> pumpHost(
      WidgetTester tester,
      VersionPromptGuard guard,
      _CountingDialogObserver counter,
    ) async {
      await initSp();
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData.dark(),
            navigatorObservers: <NavigatorObserver>[
              guard.navigatorObserver,
              counter,
            ],
            home: const Scaffold(body: Center(child: Text('关于软件测试页'))),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> fireFakeGithubCheck({
      required VersionPromptGuard guard,
      required BuildContext context,
      required Duration networkDelay,
      required List<bool?> results,
    }) {
      return guard.runExclusive(() async {
        await Future<void>.delayed(networkDelay);
        if (!context.mounted) return;
        final bool? confirmed = await showConfirmDialog(
          context,
          title: '发现新版安装包',
          content: '名称：测试版本',
          cancelLabel: '稍后',
          confirmLabel: '获取安装包',
          routeTag: VersionPromptGuard.githubDialogRouteName,
        );
        results.add(confirmed);
      });
    }

    testWidgets('连点/双击/并发刷新与弹窗显示期重复触发只弹一张卡片，关闭后手动再刷正常再弹', (tester) async {
      final guard = VersionPromptGuard();
      final counter = _CountingDialogObserver();
      final List<bool?> results = <bool?>[];
      await pumpHost(tester, guard, counter);
      final BuildContext ctx = tester.element(find.text('关于软件测试页'));

      // 第 1 次点击 + 同一帧并发 5 次（双击/连续快速点击）——不立即 await 弹窗 Future
      final List<Future<void>> allRuns = <Future<void>>[];
      for (int i = 0; i < 6; i++) {
        allRuns.add(
          fireFakeGithubCheck(
            guard: guard,
            context: ctx,
            networkDelay: const Duration(milliseconds: 50),
            results: results,
          ),
        );
      }

      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(const Duration(milliseconds: 500)); // 播完入场动画

      expect(counter.promptPushCount, 1);
      expect(find.text('发现新版安装包'), findsOneWidget);
      expect(guard.hasOpenDialog, isTrue);

      // 弹窗显示期间再点 3 次
      for (int i = 0; i < 3; i++) {
        allRuns.add(
          fireFakeGithubCheck(
            guard: guard,
            context: ctx,
            networkDelay: Duration.zero,
            results: results,
          ),
        );
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(counter.promptPushCount, 1);
      expect(find.text('发现新版安装包'), findsOneWidget);

      // 点击「稍后」关闭弹窗：进入 400ms 退场动画
      await tester.tap(find.text('稍后'));
      await tester.pump(); // pop 触发，弹窗 Future 完成、_running 释放
      await tester.pump(const Duration(milliseconds: 100)); // 退场中途

      expect(guard.isBusy, isTrue, reason: '退场动画未结束时应继续保持互斥');
      expect(guard.hasOpenDialog, isTrue);
      // 退场途中再次刷新也不能叠新弹窗
      allRuns.add(
        fireFakeGithubCheck(
          guard: guard,
          context: ctx,
          networkDelay: Duration.zero,
          results: results,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(counter.promptPushCount, 1);

      // 等退场动画播完（AnimationStatus.dismissed 触发释放）
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('发现新版安装包'), findsNothing);
      expect(guard.isBusy, isFalse, reason: '退场完成后守卫必须自动释放');
      expect(results, <bool?>[false], reason: '选稍后返回 false');

      // 关闭后手动再次刷新：按原有手动规则正常再弹一张（且同一时间只有一张）
      final Future<void> secondRun = fireFakeGithubCheck(
        guard: guard,
        context: ctx,
        networkDelay: const Duration(milliseconds: 50),
        results: results,
      );
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('发现新版安装包'), findsOneWidget);
      expect(counter.promptPushCount, 2);

      // 点「获取安装包」按钮正常回传 true 并关闭
      await tester.tap(find.text('获取安装包'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(results.last, isTrue);
      expect(find.text('发现新版安装包'), findsNothing);
      expect(guard.isBusy, isFalse);
      await secondRun;
      await Future.wait(allRuns);
    });

    testWidgets('两类版本弹窗（安装包/面板服务端）共用守卫，弹一个时另一个也不会叠上来', (tester) async {
      final guard = VersionPromptGuard();
      final counter = _CountingDialogObserver();
      await pumpHost(tester, guard, counter);
      final BuildContext ctx = tester.element(find.text('关于软件测试页'));

      final Future<void> first = guard.runExclusive(() async {
        await showConfirmDialog(
          ctx,
          title: '发现新版安装包',
          content: '安装包卡片',
          routeTag: VersionPromptGuard.githubDialogRouteName,
        );
      });
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('发现新版安装包'), findsOneWidget);

      // 弹着安装包卡片时尝试弹面板版本卡片：被拒绝
      await guard.runExclusive(() async {
        await showConfirmDialog(
          ctx,
          title: '青龙服务端发现新版本 2.24.0',
          content: '面板卡片',
          routeTag: VersionPromptGuard.panelDialogRouteName,
        );
      });
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('青龙服务端发现新版本 2.24.0'), findsNothing);
      expect(find.text('发现新版安装包'), findsOneWidget);
      expect(counter.promptPushCount, 1);

      // 关闭第一张后允许弹面板版本卡片（若用户随后手动点服务端行）
      await tester.tap(find.text('取消'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await first;

      final Future<void> panelRun = guard.runExclusive(() async {
        await showConfirmDialog(
          ctx,
          title: '青龙服务端发现新版本 2.24.0',
          content: '面板卡片',
          routeTag: VersionPromptGuard.panelDialogRouteName,
        );
      });
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('青龙服务端发现新版本 2.24.0'), findsOneWidget);
      expect(counter.promptPushCount, 2);

      // 收尾清理
      await tester.tap(find.text('取消'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await panelRun;
      expect(guard.isBusy, isFalse);
    });
  });
}
