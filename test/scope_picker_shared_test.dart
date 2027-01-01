import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/agent/agent_config.dart';
import 'package:qinglong_app/agent/agent_settings_page.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight;
import 'package:qinglong_app/base/ui/app_text_field.dart';
import 'package:qinglong_app/base/ui/scope_picker.dart';
import 'package:qinglong_app/base/ui/selectable_chip.dart';
import 'package:qinglong_app/module/appkey/add_appkey_page.dart';
import 'package:qinglong_app/module/appkey/appkey_viewmodel.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putInt(spThemeStyle, modeCyber);
    appearanceMode.value = modeCyber;
  });

  bool chipSelected(WidgetTester tester, String label) {
    final Finder f = find
        .ancestor(of: find.text(label), matching: find.byType(SelectableChip))
        .first;
    return tester.widget<SelectableChip>(f).selected;
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    final Finder f = find
        .ancestor(of: find.text(label), matching: find.byType(SelectableChip))
        .first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 50));
  }

  test('预设权限映射与截图一致，AppKeyViewModel 委托同一数据源且兼容旧输入', () {
    expect(kScopeOptions.length, 17);
    expect(kScopeOptions.where((o) => o.isReadOnly).length, 8);
    // 截图完整权限 9 项、只读 8 项（无 system:read / 系统信息（只读））
    expect(kScopeOptions.any((o) => o.key == 'system:read'), isFalse);

    for (final ScopeOption o in kScopeOptions) {
      expect(AppKeyViewModel.getScopeNames(<dynamic>[o.key]), <String>[
        o.label,
      ]);
      expect(AppKeyViewModel.getScopeKeys(<String>[o.label]), <String>[o.key]);
    }

    // 保持原未知 key 透传、未知 label 返回空串的兼容契约
    expect(AppKeyViewModel.getScopeNames(<dynamic>['future_key']), <String>[
      'future_key',
    ]);
    expect(AppKeyViewModel.getScopeKeys(<String>['不存在的中文']), <String>['']);
    expect(AppKeyViewModel.getScopeNames(null), isEmpty);
  });

  testWidgets('ScopePicker 复刻截图布局：17 个中文 Chip、无冗长说明和原始 key 标签', (tester) async {
    Set<String> selected = <String>{'crons', 'envs'};
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return SingleChildScrollView(
                  child: ScopePicker(
                    selected: selected,
                    description: '用于内置 AI 助手和本地 MCP 的工具权限；远程服务的权限由远程端决定。',
                    onChanged: (Set<String> next) =>
                        setState(() => selected = next),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SelectableChip), findsNWidgets(17));
    expect(find.text('定时任务'), findsOneWidget);
    expect(find.text('系统信息'), findsOneWidget);
    expect(find.text('仪表盘'), findsOneWidget);
    expect(find.text('定时任务（只读）'), findsOneWidget);
    expect(find.text('仪表盘（只读）'), findsOneWidget);
    expect(find.text('系统信息（只读）'), findsNothing);

    // 不应再出现英文 key 标签或逐项长说明/当前已选汇总
    expect(find.textContaining('crons:read'), findsNothing);
    expect(find.textContaining('只读优先'), findsNothing);
    expect(find.textContaining('元数据'), findsNothing);
    expect(find.text('自定义权限'), findsOneWidget);
    expect(find.text('青龙新增的 scope key，如 subscriptions'), findsOneWidget);
    expect(find.text('添加'), findsOneWidget);
    expect(find.text('用于内置 AI 助手和本地 MCP 的工具权限；远程服务的权限由远程端决定。'), findsOneWidget);

    // 读写/只读互斥切换
    expect(chipSelected(tester, '定时任务'), isTrue);
    expect(chipSelected(tester, '定时任务（只读）'), isFalse);
    await tapChip(tester, '定时任务（只读）');
    expect(selected.contains('crons:read'), isTrue);
    expect(selected.contains('crons'), isFalse);
    expect(chipSelected(tester, '定时任务（只读）'), isTrue);
    expect(chipSelected(tester, '定时任务'), isFalse);

    await tapChip(tester, '定时任务');
    expect(selected.contains('crons'), isTrue);
    expect(selected.contains('crons:read'), isFalse);

    // 自定义 key 添加 / 校验 / 删除
    final Finder input = find.descendant(
      of: find.byKey(const ValueKey<String>('scope-picker-custom-input')),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, 'my_new_scope');
    await tester.tap(
      find.byKey(const ValueKey<String>('scope-picker-add-button')),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(selected.contains('my_new_scope'), isTrue);
    expect(find.text('my_new_scope'), findsOneWidget);

    await tester.enterText(input, 'bad key!');
    await tester.tap(
      find.byKey(const ValueKey<String>('scope-picker-add-button')),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(selected.contains('bad key!'), isFalse);

    await tester.enterText(input, 'apps');
    await tester.tap(
      find.byKey(const ValueKey<String>('scope-picker-add-button')),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(selected.contains('apps'), isFalse);

    await tester.tap(find.text('my_new_scope'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(selected.contains('my_new_scope'), isFalse);
  });

  testWidgets('兼容 AI 历史默认 system:read：归入系统信息选中态且不产生裸自定义标签', (tester) async {
    // 校验默认 scopes 中的 system:read 确实存在此兼容需求
    expect(AgentConfig.defaultScopes.contains('system:read'), isTrue);
    Set<String> selected = <String>{'system:read'};
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) =>
                  ScopePicker(
                    selected: selected,
                    onChanged: (Set<String> next) =>
                        setState(() => selected = next),
                  ),
            ),
          ),
        ),
      ),
    );

    expect(chipSelected(tester, '系统信息'), isTrue);
    expect(
      find.text('system:read'),
      findsNothing,
      reason: '不应把 system:read 显示为裸自定义标签',
    );

    await tapChip(tester, '系统信息');
    expect(selected.contains('system:read'), isFalse);
    expect(selected.contains('system'), isFalse);
    expect(chipSelected(tester, '系统信息'), isFalse);
  });

  testWidgets('应用设置编辑页 AddAppKeyPage 与 AI 共用 ScopePicker，初始回显与切换一致', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AddAppKeyPage(
            bean: <String, dynamic>{
              'name': 'demo',
              'scopes': <String>['crons', 'envs:read'],
            },
          ),
        ),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }

    expect(find.byType(ScopePicker), findsOneWidget);
    expect(find.byType(SelectableChip), findsNWidgets(17));
    expect(chipSelected(tester, '定时任务'), isTrue);
    expect(chipSelected(tester, '环境变量（只读）'), isTrue);

    await tapChip(tester, '环境变量');
    expect(chipSelected(tester, '环境变量'), isTrue);
    expect(chipSelected(tester, '环境变量（只读）'), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('浅色外观下 AI 设置应用授权组件渲染无异常、AppTextField 提示正常', (tester) async {
    await SpUtil.putInt(spThemeStyle, modeLight);
    appearanceMode.value = modeLight;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ScopePicker(
              selected: const <String>{'dashboard:read'},
              description: '简洁说明',
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(chipSelected(tester, '仪表盘（只读）'), isTrue);
    expect(find.byType(AppTextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI 设置页集成：应用授权用简洁标题和一句功能说明，无旧长文案', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp(home: AgentSettingsPage())),
    );
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final Finder pageList = find
        .descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byType(ScopePicker),
      300,
      scrollable: pageList,
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final picker = find.byType(ScopePicker, skipOffstage: false);
    expect(picker, findsOneWidget);
    expect(find.text('应用授权 scopes'), findsNothing);
    expect(find.textContaining('当前已选'), findsNothing);
    expect(find.textContaining('只读优先'), findsNothing);
    final ScopePicker widget = tester.widget<ScopePicker>(picker);
    expect(widget.description, '用于内置 AI 助手和本地 MCP 的工具权限；远程服务的权限由远程端决定。');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });
}
