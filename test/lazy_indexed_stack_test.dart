import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/ui/lazy_indexed_stack.dart';

class _ProbeSlot extends StatefulWidget {
  final int index;
  final ValueNotifier<List<int>> buildLog;

  const _ProbeSlot({required this.index, required this.buildLog});

  @override
  State<_ProbeSlot> createState() => _ProbeSlotState();
}

class _ProbeSlotState extends State<_ProbeSlot> {
  @override
  void initState() {
    super.initState();
    widget.buildLog.value = [...widget.buildLog.value, widget.index];
  }

  @override
  Widget build(BuildContext context) =>
      Text('slot-${widget.index}-enabled:${TickerMode.valuesOf(context).enabled}', key: ValueKey('slot-${widget.index}'));
}

void main() {
  testWidgets('LazyIndexedStack 只挂载当前槽位，切换后惰性挂载且旧槽位 State 保活并关 TickerMode', (tester) async {
    final ValueNotifier<List<int>> log = ValueNotifier<List<int>>(<int>[]);
    addTearDown(log.dispose);
    final ValueNotifier<int> index = ValueNotifier<int>(0);
    addTearDown(index.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<int>(
          valueListenable: index,
          builder: (_, i, __) => LazyIndexedStack(
            index: i,
            itemCount: 4,
            itemBuilder: (context, i) => _ProbeSlot(index: i, buildLog: log),
          ),
        ),
      ),
    );

    expect(log.value, [0], reason: '初始只挂载 index=0，其余槽位不得提前 initState');
    expect(find.textContaining('slot-1-'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('slot-0'))).data, contains('enabled:true'));

    // 切到 slot 2
    index.value = 2;
    await tester.pump();
    expect(log.value, [0, 2]);
    expect(tester.widget<Text>(find.byKey(const ValueKey('slot-0'), skipOffstage: false)).data, contains('enabled:false'), reason: '切走后旧槽位仍保活但 TickerMode 关闭');

    // 切回 slot 0，验证 TickerMode 包装值正确（slot0 true，slot2 false）
    index.value = 0;
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const ValueKey('slot-0'))).data, contains('enabled:true'));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('slot-2'), skipOffstage: false)).data,
      contains('enabled:false'),
      reason: '非当前账号槽位即使保活挂载，子树内读到的 TickerMode 也必须是 false',
    );

    // 再切 slot 3，仍未访问过的 slot 1 不挂载
    index.value = 3;
    await tester.pump();
    expect(log.value, [0, 2, 3]);
  });
}
