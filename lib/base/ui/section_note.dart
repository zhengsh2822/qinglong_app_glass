import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/theme.dart';

/// 设置区块共用的一句话功能说明：12sp 次级字色纯文本，不加灰底大卡，
/// 取代原先多处冗长的 `_hintCard` / 分段长说明。
class SectionNote extends ConsumerWidget {
  final String text;

  /// 说明文字与下方内容之间的间距。
  final double bottomGap;

  const SectionNote({
    super.key,
    required this.text,
    this.bottomGap = 10,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color descColor = ref.watch(themeProvider).themeColor.descColor();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(text, style: TextStyle(fontSize: 12, color: descColor)),
        if (bottomGap > 0) SizedBox(height: bottomGap),
      ],
    );
  }
}
