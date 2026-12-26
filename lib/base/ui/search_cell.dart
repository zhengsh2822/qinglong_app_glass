import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/appearance.dart';

import '../sp_const.dart';
import '../theme.dart';
import 'optimized_frosted_glass.dart';
import '../../utils/sp_utils.dart';

import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';

/// 固定顶部悬浮搜索框
///
/// 胶囊内容（图标在左 + 文字左对齐 + hint"搜索" + 清除按钮）两包一致，
/// 外壳按 [wallpaperMode] 分流：
///
/// 壁纸包（壁纸版写法）：
///  - 高 44，ClipRRect + BackdropFilter 渐变毛玻璃，模糊度读 spCardBlurSigma（默认 8）
///  - 卡片纯色模式：模糊关闭时搜索框退化为纯色，无 BackdropFilter
///
/// 主题包（对齐 demos/search_bar_demo 的设计）：
///  - 单层胶囊（不再"框中框"），高 38
///  - 苹果模式：纯白不透明背景 + 极浅边框 + 内高光/内发光 + 柔和外投影（悬浮感）
///  - 赛博模式：深色不透明背景 + 青色发光边框 + 青色内发光 + 青色外发光（悬浮感）
///  - 注意：本组件在主题包**不使用 BackdropFilter 毛玻璃**。背景必须不透明，避免半透明 +
///    模糊导致"胶囊"看起来是"空心"，进而产生"下方紧贴色块"的视觉错觉（与底部导航悬浮效果对比）。
class SearchCell extends ConsumerStatefulWidget {
  final TextEditingController controller;

  const SearchCell({super.key, required this.controller});

  @override
  ConsumerState createState() => _SearchCellState();
}

class _SearchCellState extends ConsumerState<SearchCell> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final bool isCyber = theme.usesCyberPalette;
    final Color textColor = ref.watch(themeProvider).themeColor.titleText();
    // 占位色按包分流：壁纸包读壁纸版自定义次字色（壁纸版写法）；
    // 主题包用常量 hintGray（主题版写法）
    final Color hintColor = wallpaperMode
        ? (ref.watch(themeProvider).themeColor.searchDescText())
        : (ref.watch(themeProvider).themeColor.hintText());
    final Color iconColor = ref.watch(themeProvider).themeColor.searchIcon();

    // 胶囊内容（两包一致）：图标在左 + 输入框 + 清除按钮
    Widget content() => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(CupertinoIcons.search, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            contextMenuBuilder: copyableEditableTextMenu,
            controller: widget.controller,
            maxLines: 1,
            textAlign: TextAlign.left,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(fontSize: 14, color: textColor),
            cursorColor: iconColor,
            decoration: InputDecoration(
              hintText: "搜索",
              hintStyle: TextStyle(fontSize: 14, color: hintColor),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
            onSubmitted: (_) {
              FocusManager.instance.primaryFocus?.unfocus();
            },
          ),
        ),
        if (widget.controller.text.isNotEmpty)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              widget.controller.text = "";
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(
                CupertinoIcons.clear_circled_solid,
                size: 16,
                color: iconColor,
              ),
            ),
          ),
      ],
    );

    // ===== 壁纸包：渐变毛玻璃，卡片纯色模式时退化为纯色（壁纸版写法） =====
    if (wallpaperMode) {
      final effectiveSigma = SpUtil.getDouble(spCardBlurSigma, defValue: 8);
      // 卡片纯色模式：模糊关闭时搜索框退化为纯色，无 BackdropFilter
      final bool solidMode = isCardSolidMode();
      final bool isDark = theme.themeMode == modeDark || isCyber;
      // 纯色模式背景：固定 100% 不透明（不跟随卡片不透明度调节），
      // 颜色仍可自定义（spCardSolidColor，-1 时浅色白/深色黑随壁纸深浅）
      final Color solidBgColor = (() {
        final custom = SpUtil.getInt(spCardSolidColor, defValue: -1);
        return custom >= 0
            ? Color(custom)
            : (isDark ? Colors.black : Colors.white);
      })();
      final Color bgColor = ref.watch(themeProvider).themeColor.searchCellBg();
      final Color bgEndColor = ref.watch(themeProvider).themeColor.cardBg();
      final Color borderColor = ref
          .watch(themeProvider)
          .themeColor
          .glowBorder();

      final Widget box = Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: solidMode ? solidBgColor : null,
          gradient: solidMode
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    bgColor.withValues(
                      alpha: ref
                          .watch(themeProvider)
                          .themeColor
                          .searchCellBgAlpha(),
                    ),
                    bgEndColor.withValues(
                      alpha: ref
                          .watch(themeProvider)
                          .themeColor
                          .searchCellBgAlpha(),
                    ),
                  ],
                ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: ref.watch(themeProvider).themeColor.searchCellBorderWidth(),
          ),
        ),
        child: content(),
      );

      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: solidMode
            ? box
            : BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: effectiveSigma,
                  sigmaY: effectiveSigma,
                ),
                child: box,
              ),
      );
    }

    // ===== 主题包：单层不透明胶囊 + 悬浮外投影（主题版写法；不使用 BackdropFilter） =====
    final Color bgColor = ref.watch(themeProvider).themeColor.cardBg();
    final Color borderColor = ref
        .watch(themeProvider)
        .themeColor
        .searchCellBorder();

    // 单层胶囊的悬浮外投影（按模式）
    final List<BoxShadow> boxShadows = ref
        .watch(themeProvider)
        .themeColor
        .searchCellShadows();
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: ref.watch(themeProvider).themeColor.searchCellBorderWidth(),
        ),
        boxShadow: boxShadows,
      ),
      child: content(),
    );
  }
}
