import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance_migration.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slide_action.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';

const Color _cyan = Color(0xFF00F0FF);
const Color _amber = Color(0xFFFFC107);
const Color _normalCyan = Color(0xFF111111);
const Color _normalAmber = Color(0xFF222222);

/// 右滑 2 个、左滑 4 个（和定时任务页一致），浅色外观下只给前两个配了普通色
List<SwipeActionSpec> _start = [
  SwipeActionSpec(
    label: '运行',
    icon: CupertinoIcons.play,
    color: const Color(0xffD25535),
    onTap: () {},
  ),
  SwipeActionSpec(
    label: '日志',
    icon: CupertinoIcons.text_alignleft,
    color: const Color(0xff606467),
    onTap: () {},
  ),
];

List<SwipeActionSpec> _end = [
  SwipeActionSpec(
    label: '编辑',
    icon: CupertinoIcons.pencil,
    color: _cyan,
    normalColor: _normalCyan,
    onTap: () {},
  ),
  SwipeActionSpec(
    label: '置顶',
    icon: CupertinoIcons.pin,
    color: _amber,
    normalColor: _normalAmber,
    onTap: () {},
  ),
  SwipeActionSpec(
    label: '禁用',
    icon: CupertinoIcons.eye_slash,
    color: const Color(0xFF333333),
    onTap: () {},
  ),
  SwipeActionSpec(
    label: '删除',
    icon: CupertinoIcons.delete,
    color: const Color(0xFFFF3D00),
    onTap: () {},
  ),
];

class _Content extends StatelessWidget {
  const _Content(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 96, child: Center(child: Text(text)));
  }
}

/// 和各页面一样的调用：主题版边距 16、置顶新样式、左滑 0.4 / 右滑 0.7、主题版内容另给
SwipeGlassCard _card({bool withThemeParams = true}) => SwipeGlassCard(
  slidableKey: const ValueKey('item'),
  margin: const EdgeInsets.symmetric(horizontal: 12),
  themeMargin: withThemeParams
      ? const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd)
      : null,
  newPinnedStyle: withThemeParams,
  startExtentRatio: withThemeParams ? 0.4 : null,
  endExtentRatio: withThemeParams ? 0.7 : null,
  isPinned: true,
  highlightPinned: true,
  startActions: _start,
  endActions: _end,
  // 真实列表项高度在 80 以上；这里也给够高度，按钮里的图标 + 文字才放得下
  themeChild: (context) => const _Content('主题版内容'),
  child: const _Content('壁纸版内容'),
);

Widget _host({
  required int mode,
  required ThemeColors colors,
  required SwipeGlassCard card,
}) {
  return ProviderScope(
    overrides: [
      themeProvider.overrideWith(
        (ref) => ThemeViewModel()..changeThemeInstant(mode),
      ),
    ],
    child: MaterialApp(
      home: ThemeColorsScope(
        colors: colors,
        child: Scaffold(body: ListView(children: [card])),
      ),
    ),
  );
}

List<AppSlideButton> _buttons(WidgetTester tester) =>
    tester.widgetList<AppSlideButton>(find.byType(AppSlideButton)).toList();

ActionPane _pane(WidgetTester tester) =>
    tester.widget<ActionPane>(find.byType(ActionPane));

/// 把卡片拖开（dx<0 露出左滑面板，dx>0 露出右滑面板），等动画停稳
Future<void> _dragOpen(WidgetTester tester, double dx) async {
  await tester.drag(find.byType(Slidable), Offset(dx, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('赛博：实色卡片外壳 + CyberSlidable，用主题版内容和主题版边距', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeCyber, colors: CyberThemeColors(), card: _card()),
    );

    expect(find.byType(CyberSlidable), findsOneWidget);
    expect(find.byType(ActionPane), findsNothing);
    expect(find.byType(OptimizedFrostedGlass), findsNothing);
    expect(find.text('主题版内容'), findsOneWidget);
    expect(find.text('壁纸版内容'), findsNothing);

    final CapsuleGlowCard shell = tester.widget(find.byType(CapsuleGlowCard));
    expect(
      shell.margin,
      const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
    );
    expect(shell.newPinnedStyle, isTrue);
    expect(shell.isPinned, isTrue);

    // 赛博按钮用 color，不用普通色
    final CyberSlidable slidable = tester.widget(find.byType(CyberSlidable));
    expect(slidable.startActions.length, 2);
    expect(slidable.endActions.length, 4);
    expect(slidable.endActions[0].color, _cyan);
    expect(slidable.endActions[1].color, _amber);
  });

  for (final (int mode, ThemeColors colors) in [
    (modeLight, LightThemeColors()),
    (modeWhite, WhiteThemeColors()),
  ]) {
    testWidgets('外观 $mode：实色卡片外壳 + Slidable 等分按钮，按钮用普通色', (tester) async {
      await tester.pumpWidget(_host(mode: mode, colors: colors, card: _card()));

      // 关着时只是实色卡片，没有赛博滑动层
      expect(find.byType(Slidable), findsOneWidget);
      expect(find.byType(CyberSlidable), findsNothing);
      expect(find.byType(CapsuleGlowCard), findsOneWidget);
      expect(find.text('主题版内容'), findsOneWidget);
      expect(find.text('壁纸版内容'), findsNothing);
      final CapsuleGlowCard shell = tester.widget(find.byType(CapsuleGlowCard));
      expect(
        shell.margin,
        const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      );
      expect(shell.isPinned, isTrue);

      // 左滑 4 个：编辑 / 置顶 / 禁用 / 删除
      await _dragOpen(tester, -600);
      expect(_pane(tester).extentRatio, 0.7);
      expect(_buttons(tester).map((AppSlideButton b) => b.color).toList(), [
        _normalCyan,
        _normalAmber,
        const Color(0xFF333333),
        const Color(0xFFFF3D00),
      ]);
      expect(find.text('编辑'), findsOneWidget);
    });
  }

  testWidgets('浅色右滑：2 个运行停止 / 日志按钮，面板 0.4', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeLight, colors: LightThemeColors(), card: _card()),
    );

    await _dragOpen(tester, 600);
    expect(_pane(tester).extentRatio, 0.4);
    expect(_buttons(tester).map((AppSlideButton b) => b.label).toList(), [
      '运行',
      '日志',
    ]);
  });

  testWidgets('浅色：不传比例时按按钮数自动算面板宽度，不传主题版边距就用 margin', (tester) async {
    await tester.pumpWidget(
      _host(
        mode: modeLight,
        colors: LightThemeColors(),
        card: _card(withThemeParams: false),
      ),
    );

    final CapsuleGlowCard shell = tester.widget(find.byType(CapsuleGlowCard));
    expect(shell.margin, const EdgeInsets.symmetric(horizontal: 12));
    expect(shell.newPinnedStyle, isFalse);

    // 4 个按钮 0.72
    await _dragOpen(tester, -600);
    expect(_pane(tester).extentRatio, 0.72);
    expect(_buttons(tester).length, 4);
  });

  testWidgets('壁纸模式：毛玻璃外壳，主题版参数都不生效', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeWallpaper, colors: WallpaperThemeColors(), card: _card()),
    );

    expect(find.byType(OptimizedFrostedGlass), findsOneWidget);
    expect(find.byType(CapsuleGlowCard), findsNothing);
    expect(find.byType(CyberSlidable), findsOneWidget);
    expect(find.text('壁纸版内容'), findsOneWidget);
    expect(find.text('主题版内容'), findsNothing);
  });
}
