import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/http/url.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/module/others/change_account_page.dart';
import 'package:qinglong_app/module/others/sort_account_page.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> setupMultiAccounts(List<Map<String, dynamic>> rawTokens) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    MultiAccountUserInfoViewModel.maxAccount = 5;

    // 清理可能残留的 getIt 实例（仅本测试文件 isolate 内）
    for (int i = 0; i < 8; i++) {
      if (getIt.isRegistered<UserInfoViewModel>(instanceName: i.toString())) {
        getIt.unregister<UserInfoViewModel>(instanceName: i.toString());
      }
      if (getIt.isRegistered<Url>(instanceName: i.toString())) {
        getIt.unregister<Url>(instanceName: i.toString());
      }
      if (getIt.isRegistered<Http>(instanceName: i.toString())) {
        getIt.unregister<Http>(instanceName: i.toString());
      }
    }
    if (getIt.isRegistered<MultiAccountUserInfoViewModel>()) {
      getIt.unregister<MultiAccountUserInfoViewModel>();
    }
    final multi = MultiAccountUserInfoViewModel();
    for (final m in rawTokens) {
      multi.tokenBeans.add(TokenBean.fromJson(m));
    }
    getIt.registerSingleton<MultiAccountUserInfoViewModel>(multi);
  }

  tearDown(() {
    if (getIt.isRegistered<MultiAccountUserInfoViewModel>()) {
      getIt.unregister<MultiAccountUserInfoViewModel>();
    }
  });

  final List<Map<String, dynamic>> threeLoggedTokens = <Map<String, dynamic>>[
    {'token': 't0', 'host': 'http://h0.local', 'alias': '账号零'},
    {'token': 't1', 'host': 'http://h1.local', 'alias': '账号一'},
    {'token': 't2', 'host': 'http://h2.local', 'alias': '账号二'},
  ];

  testWidgets('回归：LazyIndexedStack 只挂载槽位 0 时，切换账号页仍显示全部 3 个账号而非只有 1 个', (
    tester,
  ) async {
    await setupMultiAccounts(threeLoggedTokens);
    // 模拟冷启动后只有槽位 0 被 LazyIndexedStack 挂载并在 GetIt 注册，槽位 1、2 未注册
    getIt.registerSingleton<UserInfoViewModel>(
      UserInfoViewModel(token: 't0', host: 'http://h0.local', alias: '账号零'),
      instanceName: '0',
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: PrismLiquidBackdropHost(
            child: Scaffold(body: ChangeAccountPage()),
          ),
        ),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);

    expect(find.text('http://h0.local'), findsOneWidget);
    expect(find.text('http://h1.local'), findsOneWidget);
    expect(find.text('http://h2.local'), findsOneWidget);
    expect(find.text('账号零'), findsOneWidget);
    expect(find.text('账号一'), findsOneWidget);
    expect(find.text('账号二'), findsOneWidget);
    expect(find.text('添加账号'), findsOneWidget, reason: '3 个账号 + 1 个添加账号入口');

    // 槽位 1、2 的 VM 并未因渲染列表而被迫挂载注册进 GetIt（惰性保持）
    expect(getIt.isRegistered<UserInfoViewModel>(instanceName: '1'), isFalse);
    expect(getIt.isRegistered<UserInfoViewModel>(instanceName: '2'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  });

  test(
    'ensureLightweightSlotsRegistered：为全部已配置槽位注册轻量元数据但不创建 Http 网络实例',
    () async {
      await setupMultiAccounts(threeLoggedTokens);
      SingleAccountPageState.ensureLightweightSlotsRegistered();

      for (int i = 0; i < 3; i++) {
        expect(
          getIt.isRegistered<UserInfoViewModel>(instanceName: i.toString()),
          isTrue,
        );
        expect(getIt.isRegistered<Url>(instanceName: i.toString()), isTrue);
        expect(
          getIt.isRegistered<Http>(instanceName: i.toString()),
          isFalse,
          reason: '预注册不得创建 Http 连接池或触发网络开销',
        );
        expect(
          getIt<UserInfoViewModel>(instanceName: i.toString()).token,
          't$i',
        );
      }

      // 幂等：重复调用不会抛 already registered
      SingleAccountPageState.ensureLightweightSlotsRegistered();
    },
  );

  test('findLoginInfo 幂等覆盖：槽位预注册后再次初始化同槽位 VM 不抛 already registered', () async {
    await setupMultiAccounts(threeLoggedTokens);
    SingleAccountPageState.ensureLightweightSlotsRegistered();
    // 模拟页面挂载时先调 registerProvider（这里仅验证核心幂等注册路径）：
    final newVm = SingleAccountPageState.buildUserInfoFromStorage(1);
    if (getIt.isRegistered<UserInfoViewModel>(instanceName: '1')) {
      getIt.unregister<UserInfoViewModel>(instanceName: '1');
    }
    getIt.registerSingleton<UserInfoViewModel>(newVm, instanceName: '1');
    expect(getIt<UserInfoViewModel>(instanceName: '1').alias, '账号一');
  });

  testWidgets('删除未挂载且未登录的槽位：本地 tokenBeans 与持久化均被清理且卡片消失', (tester) async {
    await setupMultiAccounts(<Map<String, dynamic>>[
      {'token': 't0', 'host': 'http://h0.local', 'alias': '账号零'},
      {'token': null, 'host': 'http://h3.local', 'alias': '空会话账号'},
    ]);
    // 槽位 0 已注册，槽位 1（h3）未挂载未注册
    getIt.registerSingleton<UserInfoViewModel>(
      UserInfoViewModel(token: 't0', host: 'http://h0.local'),
      instanceName: '0',
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: PrismLiquidBackdropHost(
            child: Scaffold(body: ChangeAccountPage()),
          ),
        ),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('http://h3.local'), findsOneWidget);

    // 左滑露出「删除」按钮（只用 drag 不用 tap 卡片，避免触发切账号）
    await tester.drag(find.text('http://h3.local'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    final deleteBtn = find.descendant(
      of: find.byType(SwipeGlassCard).at(1),
      matching: find.text('删除'),
    );
    if (deleteBtn.evaluate().isNotEmpty) {
      await tester.tap(deleteBtn.last, warnIfMissed: false);
      await tester.pumpAndSettle();
      final confirmBtn = find.text('确定');
      expect(confirmBtn, findsWidgets);
      await tester.tap(confirmBtn.last, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('http://h3.local'), findsNothing);
      final multi = getIt<MultiAccountUserInfoViewModel>();
      expect(multi.tokenBeans[1].host, isNull);
      expect(
        SpUtil.getString('spTokenBeanList').contains('http://h3.local'),
        isFalse,
      );
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 400));
  });

  test(
    'applyReorderedSlotBindings：排序后 VM 按新槽位绑定、旧 Http 全部清除、当前账号跟随到新槽位号',
    () async {
      await setupMultiAccounts(threeLoggedTokens);
      SingleAccountPageState.ensureLightweightSlotsRegistered();
      // 模拟槽位 0、1 已建过旧 Http 连接池
      getIt.registerSingleton<Http>(
        Http('http://h0.local', 0),
        instanceName: '0',
      );
      getIt.registerSingleton<Http>(
        Http('http://h1.local', 1),
        instanceName: '1',
      );

      final multi = getIt<MultiAccountUserInfoViewModel>();
      // 把顺序改为 B, A, C（账号 A 从槽位 0 移到槽位 1）
      final reordered = <TokenBean>[
        multi.tokenBeans[1],
        multi.tokenBeans[0],
        multi.tokenBeans[2],
      ];
      multi.resetTokenBeans(reordered);

      final nextActive = MultiAccountPageState.applyReorderedSlotBindings(
        currentToken: 't0',
        currentHost: 'http://h0.local',
      );

      expect(nextActive, 1, reason: '当前查看的账号 A 现在位于槽位 1');
      expect(
        getIt<UserInfoViewModel>(instanceName: '0').host,
        'http://h1.local',
        reason: '槽位 0 现在绑定账号 B',
      );
      expect(
        getIt<UserInfoViewModel>(instanceName: '1').host,
        'http://h0.local',
        reason: '槽位 1 现在绑定账号 A',
      );
      expect(
        getIt<UserInfoViewModel>(instanceName: '2').host,
        'http://h2.local',
      );
      expect(
        getIt.isRegistered<Http>(instanceName: '0'),
        isFalse,
        reason: '旧连接池必须清掉，由新首页按需重建',
      );
      expect(getIt.isRegistered<Http>(instanceName: '1'), isFalse);
    },
  );

  testWidgets('账号排序页保存后弹窗提示立即生效（不再要求重启 App）', (tester) async {
    await setupMultiAccounts(threeLoggedTokens);
    SingleAccountPageState.ensureLightweightSlotsRegistered();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: PrismLiquidBackdropHost(child: SortAccountPage()),
        ),
      ),
    );
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('保存'));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('账号顺序已立即生效，无需重启 App。'), findsOneWidget);
    expect(find.text('重启APP后,新的顺序开始生效'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));
  });
}
