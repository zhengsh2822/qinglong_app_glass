import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 毛玻璃输入框（G2 连续曲率圆角矩形）
///
/// 统一封装：Container + 描边 + 聚焦高亮
/// 输入框嵌在卡片/弹层（本身是圆角矩形）里，用 14 的圆角矩形比胶囊更协调；
/// 胶囊圆角仅保留给独立的顶部搜索框（SearchCell）。
/// 描边比卡片更细（0.5 vs 卡片 1.0），聚焦（选中）状态描边高亮为主题色/青色。
///
/// 【合并实验】输入框壳按外观分流：
/// - 其它外观：实色 Container，不使用 BackdropFilter，避免高刷新率屏幕 GPU 过载；
///   跟随「毛玻璃效果」开关，关闭时背景置为完全不透明（纯色）。
/// - 壁纸模式：[OptimizedFrostedGlass] 毛玻璃壳，不给底色，模糊值读壁纸版的卡片模糊设置。
/// 聚焦高亮两个包都有。
class GlassTextField extends ConsumerStatefulWidget {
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

  /// 字重（可选）。传了就同时盖在输入文字和占位提示上，只改字重，
  /// 字号、颜色仍由 [style] 和主题决定；不传则完全沿用原样。
  /// 主题版页面换成这个输入框时，把原来的全局字重（如 `_globalFw`）传进来。
  final FontWeight? fontWeight;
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
    this.fontWeight,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.inputFormatters,
  });

  @override
  ConsumerState<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends ConsumerState<GlassTextField> {
  // 外部未传 focusNode 时内部自建（复用外部则无需管理生命周期）
  FocusNode? _internalFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChanged);
      widget.focusNode?.removeListener(_onFocusChanged);
      _focusNode.addListener(_onFocusChanged);
    }
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider).themeMode;
    // 壁纸模式恒为深色配色（ADR-0002），和赛博一样按深色取值
    final isDark =
        themeMode == modeDark || ref.watch(themeProvider).usesCyberPalette;
    // 与卡片同色系描边，但宽度更细（0.5 vs 卡片 1.0）
    final borderColor =
        isDark ? CyberColors.borderGlow : AppleColors.cardBorder;
    // 聚焦（选中）高亮色：主题主色（赛博 = 青色，非赛博 = 主题色）
    final focusColor = ref.watch(themeProvider).primaryColor;
    // 输入框圆角：14 的 G2 连续曲率圆角矩形（卡片 18 / 按钮 12 之间）
    const radius = 14.0;
    final BorderRadius br = BorderRadius.circular(radius);
    final bool focused = _focusNode.hasFocus;
    final ShapeBorder shape = appCornerBorder(
      borderRadius: br,
      style: AppCornerStyle.continuous,
      side: BorderSide(
        color: focused ? focusColor : borderColor,
        width: focused ? 1 : 0.5,
      ),
    );

    // 字重：传了就同时盖在输入文字和占位提示上（叠加在 style / 主题默认之上），
    // 不传时两者都保持原样
    final FontWeight? fontWeight = widget.fontWeight;
    final TextStyle? textStyle = fontWeight == null
        ? widget.style
        : (widget.style ?? const TextStyle()).copyWith(fontWeight: fontWeight);
    final TextStyle? hintStyle = fontWeight == null
        ? null
        : TextStyle(fontWeight: fontWeight);

    final Widget field = TextField(
      contextMenuBuilder: copyableEditableTextMenu,
      controller: widget.controller,
      focusNode: _focusNode,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textAlignVertical: widget.textAlignVertical,
      onChanged: widget.onChanged,
      onEditingComplete: widget.onEditingComplete,
      textInputAction: widget.textInputAction,
      style: textStyle,
      inputFormatters: widget.inputFormatters,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: hintStyle,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        isDense: true,
      ),
    );

    // 其它外观：实色壳，不使用 BackdropFilter
    if (!wallpaperMode) {
      // 毛玻璃关闭时背景置为完全不透明（纯色）
      final blurEnabled = ref.watch(blurEffectProvider);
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
        padding: widget.padding,
        child: field,
      );
    }

    // 壁纸模式：卡片模糊，SP 有设置时覆盖默认 sigma（用户在设置页调节）
    final effectiveSigma = SpUtil.getDouble(spCardBlurSigma, defValue: 4);

    return OptimizedFrostedGlass(
      sigma: effectiveSigma,
      borderRadius: br,
      cornerStyle: AppCornerStyle.continuous,
      child: Container(
        decoration: ShapeDecoration(shape: shape),
        padding: widget.padding,
        child: field,
      ),
    );
  }
}
