import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/ui/elastic_reorder_list.dart';

class _Harness extends StatefulWidget {
  const _Harness();

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  List<int> items = <int>[0, 1, 2, 3, 4];
  int? oldIndex;
  int? newIndex;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 600,
          child: ElasticReorderList<int>(
            items: items,
            itemKey: (int i) => ValueKey<int>(i),
            itemBuilder: (BuildContext c, int i, int index) {
              return Container(
                height: 100,
                alignment: Alignment.center,
                color: Colors.primaries[i % Colors.primaries.length],
                child: Text('item-$i'),
              );
            },
            onReorder: (int o, int n) {
              setState(() {
                oldIndex = o;
                newIndex = n;
                int target = n;
                if (target > o) target -= 1;
                final int item = items.removeAt(o);
                items.insert(target, item);
              });
            },
          ),
        ),
      ),
    );
  }
}

Future<void> _drag(
  WidgetTester tester,
  Offset start,
  double dy, {
  int steps = 10,
}) async {
  final TestGesture g = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 400));
  for (int i = 0; i < steps; i++) {
    await g.moveBy(Offset(0, dy / steps));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  for (int i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('向下拖 3 格：onReorder 索引符合框架约定且顺序生效', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    await tester.pump();
    final _HarnessState state = tester.state(find.byType(_Harness));

    final Offset start = tester.getCenter(find.text('item-1'));
    await _drag(tester, start, 300);

    expect(state.oldIndex, 1);
    expect(state.newIndex, 4); // finalPos 3 → newIndex = 3 + 1
    expect(state.items, <int>[0, 2, 3, 1, 4]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('拖到列表最底部：能插到最后一位（边界修复）', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    await tester.pump();
    final _HarnessState state = tester.state(find.byType(_Harness));

    final Offset start = tester.getCenter(find.text('item-0'));
    await _drag(tester, start, 600);

    expect(state.oldIndex, 0);
    expect(state.newIndex, 5); // finalPos 4 → newIndex = 5
    expect(state.items, <int>[1, 2, 3, 4, 0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('拖到列表最顶部：能插到第一位', (WidgetTester tester) async {
    await tester.pumpWidget(const _Harness());
    await tester.pump();
    final _HarnessState state = tester.state(find.byType(_Harness));

    final Offset start = tester.getCenter(find.text('item-4'));
    await _drag(tester, start, -600);

    expect(state.oldIndex, 4);
    expect(state.newIndex, 0);
    expect(state.items, <int>[4, 0, 1, 2, 3]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('未越过阈值松手：不触发重排', (WidgetTester tester) async {
    await tester.pumpWidget(const _Harness());
    await tester.pump();
    final _HarnessState state = tester.state(find.byType(_Harness));

    final Offset start = tester.getCenter(find.text('item-2'));
    await _drag(tester, start, 20);

    expect(state.oldIndex, isNull);
    expect(state.items, <int>[0, 1, 2, 3, 4]);
    expect(tester.takeException(), isNull);
  });

  group('外层滚动协调器被重建（页面切换外观的回归）', () {
    testWidgets(
      '外层换成新控制器实例后：列表跟到新控制器上，滚动位置不丢',
      (WidgetTester tester) async {
        final ScrollController first = ScrollController();
        final ScrollController second = ScrollController();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 600,
                child: ElasticReorderList<int>(
                  items: const <int>[0, 1, 2, 3, 4, 5, 6, 7],
                  itemKey: (int i) => ValueKey<int>(i),
                  controller: first,
                  itemBuilder: (BuildContext c, int i, int index) =>
                      SizedBox(height: 100, child: Text('item-$i')),
                  onReorder: (int o, int n) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        Scrollable innerScrollable() => tester.widget<Scrollable>(
          find.descendant(
            of: find.byType(ElasticReorderList<int>),
            matching: find.byType(Scrollable),
          ),
        );
        ScrollableState innerState() => tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(ElasticReorderList<int>),
            matching: find.byType(Scrollable),
          ),
        );

        expect(identical(innerScrollable().controller, first), isTrue);
        // 滚到列表中段（8 项各 100 高、视口 600 高，可滚动范围 0～200）
        innerState().position.jumpTo(150);
        await tester.pump();
        expect(innerState().position.pixels, 150);

        // 外面把控制器换成同类型的新实例
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                height: 600,
                child: ElasticReorderList<int>(
                  items: const <int>[0, 1, 2, 3, 4, 5, 6, 7],
                  itemKey: (int i) => ValueKey<int>(i),
                  controller: second,
                  itemBuilder: (BuildContext c, int i, int index) =>
                      SizedBox(height: 100, child: Text('item-$i')),
                  onReorder: (int o, int n) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        // 布局完成后的那一帧才把位置落回去
        await tester.pump();

        expect(identical(innerScrollable().controller, second), isTrue);
        expect(second.hasClients, isTrue);
        expect(innerState().position.pixels, 150);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '控制器收回（传回 null）后改用自建的，原外部控制器上不再挂着位置',
      (WidgetTester tester) async {
        final ScrollController external = ScrollController();
        Widget build(ScrollController? controller) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: ElasticReorderList<int>(
                items: const <int>[0, 1, 2],
                itemKey: (int i) => ValueKey<int>(i),
                controller: controller,
                itemBuilder: (BuildContext c, int i, int index) =>
                    SizedBox(height: 100, child: Text('item-$i')),
                onReorder: (int o, int n) {},
              ),
            ),
          ),
        );

        await tester.pumpWidget(build(external));
        await tester.pump();
        expect(external.hasClients, isTrue);

        await tester.pumpWidget(build(null));
        await tester.pump();
        await tester.pump();

        expect(
          external.hasClients,
          isFalse,
          reason: '列表已不归外部控制器管，外部销毁时不应再带着列表的位置',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'NestedScrollView 重建、内容区靠全局键保活时：内层 Scrollable 再次挂载不抛空值',
      (WidgetTester tester) async {
        // 复现环境变量页 / 定时任务页的结构：内容区（RefreshIndicator 全局键）
        // 在外层包装增减时被保活，列表用 PrimaryScrollController.maybeOf 接入嵌套滚动
        await tester.pumpWidget(const _NestedHarness(wrapped: false));
        await tester.pump();

        Scrollable innerScrollable() => tester.widget<Scrollable>(
          find.descendant(
            of: find.byType(ElasticReorderList<int>),
            matching: find.byType(Scrollable),
          ),
        );
        ScrollableState innerState() => tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(ElasticReorderList<int>),
            matching: find.byType(Scrollable),
          ),
        );

        final ScrollController before = innerScrollable().controller!;
        innerState().position.jumpTo(300);
        await tester.pump();
        final double pixelsBefore = innerState().position.pixels;

        // 外面多包一层 → NestedScrollView 整个重建，换了一个新的内层控制器
        await tester.pumpWidget(const _NestedHarness(wrapped: true));
        await tester.pump();
        await tester.pump();

        // 再触发一次内层 Scrollable 的 didChangeDependencies：
        // 修复前它还拿着已销毁的旧控制器，这一步在框架的
        // _NestedScrollController.attach 里抛 Null check operator used on a null value
        await tester.pumpWidget(
          const _NestedHarness(wrapped: true, textScale: 1.1),
        );
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);

        final ScrollController after = innerScrollable().controller!;
        expect(identical(after, before), isFalse);
        expect(after.hasClients, isTrue);
        expect(innerState().position.pixels, pixelsBefore);
      },
    );
  });
}

/// 复现「页面外层包装随外观增减 + 内容区靠全局键保活」的最小结构。
///
/// [wrapped] 为 true 时 NestedScrollView 外面多一层 Stack（相当于赛博外观下的
/// CyberBackground 包装），切换 [wrapped] 会让 NestedScrollView 整个重建，
/// 而 RefreshIndicator 这一枝靠全局键原样保留。
class _NestedHarness extends StatefulWidget {
  const _NestedHarness({required this.wrapped, this.textScale = 1});

  final bool wrapped;
  final double textScale;

  @override
  State<_NestedHarness> createState() => _NestedHarnessState();
}

class _NestedHarnessState extends State<_NestedHarness> {
  final GlobalKey<RefreshIndicatorState> refreshKey =
      GlobalKey<RefreshIndicatorState>();

  @override
  Widget build(BuildContext context) {
    final Widget content = NestedScrollView(
      headerSliverBuilder: (BuildContext c, bool innerBoxIsScrolled) =>
          const <Widget>[SliverToBoxAdapter(child: SizedBox(height: 60))],
      body: RefreshIndicator(
        key: refreshKey,
        onRefresh: () async {},
        child: Builder(
          builder: (BuildContext context) => ElasticReorderList<int>(
            items: const <int>[0, 1, 2, 3, 4, 5, 6, 7],
            itemKey: (int i) => ValueKey<int>(i),
            controller: PrimaryScrollController.maybeOf(context),
            itemBuilder: (BuildContext c, int i, int index) =>
                SizedBox(height: 300, child: Text('nested-item-$i')),
            onReorder: (int o, int n) {},
          ),
        ),
      ),
    );
    final Widget body = widget.wrapped
        ? Stack(
            children: <Widget>[
              const Positioned.fill(child: ColoredBox(color: Colors.black)),
              Positioned.fill(child: content),
            ],
          )
        : content;
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(800, 1200),
          textScaler: TextScaler.linear(widget.textScale),
        ),
        child: Scaffold(body: body),
      ),
    );
  }
}
