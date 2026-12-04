import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';

/// 毛玻璃输入框（G2 连续曲率圆角矩形）
///
/// 统一封装：Container + 描边
/// 输入框嵌在卡片/弹层（本身是圆角矩形）里，用 14 的圆角矩形比胶囊更协调；
/// 胶囊圆角仅保留给独立的顶部搜索框（SearchCell）。
/// 不使用 BackdropFilter，避免高刷新率屏幕 GPU 过载
class GlassTextField extends ConsumerWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final int? maxLines;
  final int? minLines;
  final bool autofocus;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextAlignVertical? textAlignVertical;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final TextInputAction? textInputAction;
  final TextStyle? style;
  final EdgeInsets padding;
  final List<TextInputFormatter>? inputFormatters;

  const GlassTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.maxLines,
    this.minLines,
    this.autofocus = false,
    this.obscureText = false,
    this.keyboardType,
    this.textAlignVertical,
    this.onChanged,
    this.onEditingComplete,
    this.textInputAction,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider).themeMode;
    final isDark = themeMode == modeDark || themeMode == modeCyber;
    // 毛玻璃关闭时背景置为完全不透明（纯色）
    final blurEnabled = ref.watch(blurEffectProvider);
    // 与卡片同色系描边，但宽度更细（0.5 vs 卡片 1.0）
    final borderColor =
        isDark ? CyberColors.borderGlow : AppleColors.cardBorder;
    // 输入框圆角：14 的 G2 连续曲率圆角矩形（卡片 18 / 按钮 12 之间）
    const radius = 14.0;
    final BorderRadius br = BorderRadius.circular(radius);
    final ShapeBorder shape = appCornerBorder(
      borderRadius: br,
      style: AppCornerStyle.continuous,
      side: BorderSide(color: borderColor, width: 0.5),
    );

    return Container(
      decoration: ShapeDecoration(
        shape: shape,
        color:
            isDark
                ? (blurEnabled
                    ? CyberColors.cardBg.withValues(alpha: 0.5)
                    : CyberColors.cardBg)
                : AppleColors.bgSecondary,
      ),
      padding: padding,
      child: TextField(
        contextMenuBuilder: copyableEditableTextMenu,
        controller: controller,
        focusNode: focusNode,
        maxLines: maxLines,
        minLines: minLines,
        autofocus: autofocus,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textAlignVertical: textAlignVertical,
        onChanged: onChanged,
        onEditingComplete: onEditingComplete,
        textInputAction: textInputAction,
        style: style,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          hintText: hintText,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          isDense: true,
        ),
      ),
    );
  }
}
