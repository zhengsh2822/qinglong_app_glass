import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance_migration.dart' show modeWallpaper;
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/module/task/task_bean.dart';
import 'package:qinglong_app/module/task/task_page.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

Widget _host({required int mode, required Widget child}) {
  return ProviderScope(
    key: ValueKey<String>('disabled_color_mode_$mode'),
    overrides: [
      themeProvider.overrideWith(
        (ref) => ThemeViewModel()..changeThemeInstant(mode),
      ),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        return MaterialApp(
          home: ThemeColorsScope(
            colors: ref.watch(themeProvider).themeColor,
            child: Scaffold(
              body: PrismLiquidBackdropHost(
                child: SingleChildScrollView(child: Center(child: child)),
              ),
            ),
          ),
        );
      },
    ),
  );
}

Color _textColor(WidgetTester tester, String text) {
  final found = find.text(text);
  expect(found, findsWidgets, reason: '未找到文案 $text');
  return tester.widget<Text>(found.first).style!.color!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
  });

  testWidgets('禁用卡片文案色：深色与壁纸提亮可读，浅色与白色保持原色不变', (tester) async {
    final bean = TaskBean(
      sId: 'disabled_demo_1',
      name: '禁用示例任务',
      command: 'task demo_disabled.py',
      schedule: '40 6 * * *',
      status: 1,
      isDisabled: 1,
      lastExecutionTime: 1757300000000,
    );

    final cases = <int, Map<String, Color>>{
      modeCyber: <String, Color>{
        'name': const Color(0xFFB4B4BC),
        'time': const Color(0xFFA0A0A8),
        'cron': const Color(0xFFA0A0A8),
        'command': const Color(0xFFA0A0A8),
      },
      modeWallpaper: <String, Color>{
        'name': const Color(0xFFD6D6DA),
        'time': const Color(0xFFC2C2C8),
        'cron': const Color(0xFFC2C2C8),
        'command': const Color(0xFFC2C2C8),
      },
      modeLight: <String, Color>{
        'name': const Color(0xFFB0B0B8),
        'time': const Color(0xFF9A9AA0),
        'cron': const Color(0xFFB0B0B8),
        'command': const Color(0xFFC4C4CC),
      },
      modeWhite: <String, Color>{
        'name': const Color(0xFFB0B0B8),
        'time': const Color(0xFF9A9AA0),
        'cron': const Color(0xFFB0B0B8),
        'command': const Color(0xFFC4C4CC),
      },
    };

    for (final entry in cases.entries) {
      final mode = entry.key;
      final exp = entry.value;
      await tester.pumpWidget(
        _host(
          mode: mode,
          child: Consumer(
            builder: (context, ref, _) => TaskItemCell(
              bean,
              ref,
              checked: false,
              checkedCallback: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull, reason: 'mode=$mode 渲染异常');
      expect(_textColor(tester, '禁用示例任务'), exp['name'], reason: 'name mode=$mode');
      expect(_textColor(tester, 'task demo_disabled.py'), exp['command'],
          reason: 'command mode=$mode');
      expect(_textColor(tester, '40 6 * * *'), exp['cron'],
          reason: 'cron mode=$mode');
      // 不可点运行按钮的颜色与 cron/idle 文案一致（由 _disabledIdleColor 驱动）
      final iconColor = tester.widget<Icon>(find.byIcon(Icons.play_arrow)).color;
      expect(iconColor, exp['cron'], reason: 'run button color mode=$mode');
      // 时间文本位于状态点左侧，非占位 '-'，确认非空且有颜色
      final timeTexts = find
          .byType(Text)
          .evaluate()
          .map((e) => e.widget as Text)
          .where((t) => t.style?.fontSize == 11 && t.data != '已禁用')
          .toList();
      expect(timeTexts, isNotEmpty, reason: '未找到时间文案 mode=$mode');
      expect(timeTexts.first.style!.color, exp['time'],
          reason: 'time mode=$mode');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}
