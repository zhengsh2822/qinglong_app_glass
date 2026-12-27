import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/base/ui/glass_text_field.dart';

/// 输入框的统一入口（ADR-0005 的「输入框入口」）：按外观取壳，页面不再写
/// `wallpaperMode ? GlassTextField(...) : TextField(...)`。
///
/// - 壁纸模式：毛玻璃 [GlassTextField]（透过输入框能看到壁纸，模糊值跟随卡片模糊设置）；
/// - 其它外观：主题版的 [TextField]——可复制的选中菜单 + [InputDecoration] 占位文字。
///
/// 参数取两种壳的公共部分；[padding] 只有毛玻璃壳用得上（其它外观沿用主题版输入框的默认内边距），
/// [decoration] 只对主题版 TextField 生效（不给就是只带占位文字的默认装饰），
/// [style] 两个壳都用（字体 / 颜色按外观有差别时由页面传令牌取到的样式）。
/// 回调：两个壳都接 [onChanged] / [onSubmitted]；毛玻璃壳没有 onSubmitted，
/// 页面给了 [onSubmitted] 时转成它的 onEditingComplete（原页面就是这么成对写的）。
class AppTextField extends ConsumerWidget {
  const AppTextField({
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
    this.onSubmitted,
    this.textInputAction,
    this.inputFormatters,
    this.padding,
    this.style,
    this.decoration,
  });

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

  /// 按回车 / 完成键：两个壳都生效
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  /// 输入格式限制（两个壳都生效）
  final List<TextInputFormatter>? inputFormatters;

  /// 只对毛玻璃壳生效的内边距
  final EdgeInsets? padding;

  /// 输入文字样式（两个壳都生效）
  final TextStyle? style;

  /// 只对主题版 TextField 生效的装饰
  final InputDecoration? decoration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    if (wallpaper) {
      final ValueChanged<String>? submitted = onSubmitted;
      return GlassTextField(
        controller: controller,
        focusNode: focusNode,
        hintText: hintText,
        maxLines: maxLines,
        minLines: minLines,
        autofocus: autofocus,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textAlignVertical: textAlignVertical,
        onChanged: onChanged,
        onEditingComplete: submitted == null
            ? null
            : () => submitted(controller?.text ?? ''),
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        style: style,
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
    }
    return TextField(
      contextMenuBuilder: copyableEditableTextMenu,
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      minLines: minLines,
      textAlignVertical: textAlignVertical,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      style: style,
      decoration: decoration ?? InputDecoration(hintText: hintText),
      autofocus: autofocus,
      obscureText: obscureText,
    );
  }
}
