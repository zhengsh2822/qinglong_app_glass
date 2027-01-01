import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/color_picker_sheet.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/spring_sheet.dart';

import '../../base/sp_const.dart';
import '../../utils/sp_utils.dart';

/// 卡片样式设置页：液态玻璃卡 / 纯色卡两种方案。
class BlurSettingsPage extends ConsumerStatefulWidget {
  const BlurSettingsPage({super.key});

  @override
  ConsumerState<BlurSettingsPage> createState() => _BlurSettingsPageState();
}

class _BlurSettingsPageState extends ConsumerState<BlurSettingsPage> {
  bool _cardGlassEnabled = true;
  double _cardSolidOpacity = 0.45;
  int _cardSolidColor = -1; // -1 = 随主题自动（浅色白 / 深色黑）

  /// 全局字重（build 顶部统一 watch，供各卡片标题/数值使用）
  FontWeight _globalFw = FontWeight.w400;

  @override
  void initState() {
    super.initState();
    _cardGlassEnabled = SpUtil.getBool(spCardGlassEnabled, defValue: true);
    _cardSolidOpacity = SpUtil.getDouble(spCardSolidOpacity, defValue: 0.45);
    _cardSolidColor = SpUtil.getInt(spCardSolidColor, defValue: -1);
  }

  Future<void> _saveCardGlassEnabled(bool value) async {
    await setCardGlassEnabled(ref, value);
    if (!mounted) return;
    setState(() => _cardGlassEnabled = value);
    // 通知主题重建，让读 SP 的非响应式组件（如搜索框纯色/毛玻璃分支）同步刷新
    ref.read(themeProvider).refresh();
  }

  void _saveCardSolidOpacity(double value) {
    _cardSolidOpacity = value;
    SpUtil.putDouble(spCardSolidOpacity, value);
    // 通知主题重建，让卡片纯色底色重新读取不透明度
    ref.read(themeProvider).refresh();
    setState(() {});
  }

  // 当前生效的纯色底色（自定义颜色或随主题自动白/黑）
  Color get _currentSolidColor {
    final isDark =
        ref.read(themeProvider).themeMode == modeDark ||
        ref.read(themeProvider).usesCyberPalette;
    return _cardSolidColor >= 0
        ? Color(_cardSolidColor)
        : (isDark ? Colors.black : Colors.white);
  }

  void _saveCardSolidColor(Color color) {
    _cardSolidColor = color.toARGB32();
    SpUtil.putInt(spCardSolidColor, color.toARGB32());
    ref.read(themeProvider).refresh();
    setState(() {});
  }

  void _resetCardSolidColor() {
    _cardSolidColor = -1;
    SpUtil.putInt(spCardSolidColor, -1);
    ref.read(themeProvider).refresh();
    setState(() {});
  }

  void _showColorPicker() {
    // 统一走弹簧弹层（与其它底部弹层同款手感）
    showSpringSheet(
      context: context,
      builder: (ctx) {
        return ColorPickerSheet(
          initialColor: _currentSolidColor,
          title: "纯色颜色",
          subtitle: "纯色卡背景颜色，默认跟随主题黑白",
          onConfirm: _saveCardSolidColor,
          onReset: _resetCardSolidColor,
        );
      },
    );
  }

  void _reset() {
    _saveCardGlassEnabled(true);
    _saveCardSolidOpacity(0.45);
    _resetCardSolidColor();
  }

  @override
  Widget build(BuildContext context) {
    _globalFw = FontWeight(ref.watch(textWeightProvider));
    final Color accent = ref.watch(themeProvider).primaryColor;
    final Color titleColor = ref.watch(themeProvider).themeColor.titleColor();
    final Color descColor = ref.watch(themeProvider).themeColor.descColor();

    return Scaffold(
      appBar: QlAppBar(
        canBack: true,
        title: "卡片样式",
        actions: [
          GestureDetector(
            onTap: _reset,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Center(
                child: Text(
                  "恢复默认",
                  style: TextStyle(fontSize: 14, color: accent),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 卡片样式开关（毛玻璃卡 prism / 纯色卡）
            GlassCard(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.square_stack_3d_up,
                        size: 16,
                        color: accent,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "卡片样式",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: _globalFw,
                          color: titleColor,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        key: const ValueKey('card_style_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _cardGlassEnabled ? '液态玻璃卡' : '纯色卡',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: _globalFw,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "液态玻璃卡清透有折光质感，纯色卡为简洁纯色背景",
                    style: TextStyle(fontSize: 12, color: descColor),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        "液态玻璃卡",
                        key: const ValueKey('card_glass_switch_label'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: _globalFw,
                          color: titleColor,
                        ),
                      ),
                      const Spacer(),
                      Switch(
                        key: const ValueKey('card_glass_switch'),
                        value: _cardGlassEnabled,
                        activeThumbColor: accent,
                        onChanged: _saveCardGlassEnabled,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 卡片纯色调节卡片：仅在纯色卡模式下显示
            if (!_cardGlassEnabled) ...[
              const SizedBox(height: 15),
              GlassCard(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.square_fill,
                          size: 16,
                          color: accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "卡片纯色",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: _globalFw,
                            color: titleColor,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${(_cardSolidOpacity * 100).round()}%",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _globalFw,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "调节纯色卡背景的不透明度",
                      style: TextStyle(fontSize: 12, color: descColor),
                    ),
                    const SizedBox(height: 12),
                    Slider(
                      value: _cardSolidOpacity,
                      min: 0,
                      max: 1,
                      divisions: 20,
                      activeColor: accent,
                      onChanged: _saveCardSolidOpacity,
                    ),
                    const SizedBox(height: 6),
                    // 纯色颜色选择：适配不同壁纸
                    GestureDetector(
                      onTap: _showColorPicker,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: ShapeDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          shape: appCornerBorder(radius: 12),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 12),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: _currentSolidColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: descColor.withValues(alpha: 0.2),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                _cardSolidColor >= 0
                                    ? CupertinoIcons.check_mark_circled_solid
                                    : Icons.auto_awesome,
                                size: 18,
                                color:
                                    _currentSolidColor.computeLuminance() > 0.5
                                    ? Colors.black54
                                    : Colors.white70,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "纯色颜色",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: _globalFw,
                                      color: titleColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _cardSolidColor >= 0
                                        ? "#${(_cardSolidColor & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}"
                                        : "自动（随主题白/黑）",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: descColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 16,
                              color: descColor,
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
