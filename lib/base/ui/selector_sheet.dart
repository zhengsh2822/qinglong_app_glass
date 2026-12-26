import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/spring_sheet.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/glow_sheet.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';

/// 通用底部弹窗选择器（可复用组件）
///
/// 用于替代原生 DropdownButtonFormField 等"顶部下拉"控件，
/// 从底部弹出（[showSpringSheet] 弹簧弹层），风格对齐：
/// - 选择通知方式弹窗（push_setting_page）
/// - 脚本目录选择弹窗（upload_script_widget）
///
/// 设计规范（两包共用的部分）：
/// - 顶部 40x4 圆角拖拽条
/// - 标题栏 + 右上角关闭按钮
/// - 标题与列表项字重跟随全局粗细调节（spTextFontWeight）
///
/// 外观按包分流（[kWallpaperEdition]；对外接口两包完全一致）：
/// - 壁纸包：弹窗容器 OptimizedFrostedGlass + forceOpaqueSolid（100% 纯色，不跟随
///   卡片纯色调节），cyber 青色发光边框 / 其他浅灰边框；选项列表最大高度 = 屏幕高 *
///   0.55；选中项 = 主色文字 + 右侧对勾 + 行背景微色，无圆点无分隔线；文案读壁纸版
///   自定义字色
/// - 主题包：选项列表最大高度 = 屏幕高 * 0.5；选中项 = 主色圆点标记 + 文字高亮 +
///   右侧对勾 + 行背景微色；分隔线左右对称居中，只在选项之间显示；文案色走 themeProvider
///   （跟随自定义字体色），非赛博强调色用主题 primaryColor
class SelectorOption<T> {
  final T value;
  final String label;
  final String? subtitle;

  const SelectorOption({
    required this.value,
    required this.label,
    this.subtitle,
  });
}

/// 显示通用底部弹窗选择器
///
/// 弹出后用户选择一个 [SelectorOption.value]，通过 [onSelected] 回调。
/// 如果用户点击空白/关闭按钮，弹窗关闭但 [onSelected] 不会触发。
Future<void> showSelectorSheet<T>({
  required BuildContext context,
  required String title,
  required List<SelectorOption<T>> options,
  required T? selectedValue,
  required ValueChanged<T> onSelected,
}) async {
  // 同步读取主题状态（在弹窗弹出前一次性读取，避免异步内 ref 失效）
  final container = ProviderScope.containerOf(context);
  final themeModel = container.read(themeProvider);
  final bool isCyber = themeModel.themeMode == modeCyber;
  // 弹窗字重跟随全局粗细调节（弹窗为瞬时场景，打开时读取一次）
  final FontWeight fw = FontWeight(container.read(textWeightProvider));
  // 弹窗列表项文案：选中态 = 强调色（保持）；未选中态 = 跟随字体色
  //   - 主标题（label）→ 主字体色；副标题（subtitle）→ 次字体色
  // 壁纸包：壁纸版写法（CyberColors.titleWhite / descColor 读壁纸版自定义字色）；
  // 主题包：主题版写法（走 themeProvider 的 themeColor）
  final Color mainTextColor = kWallpaperEdition
      ? (isCyber ? CyberColors.titleWhite : AppleColors.textPrimary)
      : themeModel.themeColor.titleColor();
  final Color subTextColor = kWallpaperEdition
      ? (isCyber ? CyberColors.descColor : AppleColors.textSecondary)
      : themeModel.themeColor.descColor();
  // 强调色：赛博青色；非赛博时壁纸包 AppleColors.accent，主题包跟随主题 primaryColor
  final Color accent = isCyber
      ? CyberColors.cyan
      : (kWallpaperEdition ? AppleColors.accent : themeModel.primaryColor);
  final Color dividerColor = isCyber
      ? const Color(0x22FFFFFF)
      : const Color(0xFFE5E5EA);

  await showSpringSheet<void>(
    context: context,
    builder: (ctx) {
      return SpringSheetBody(
        child: GlowSheetContainer(
          isCyber: isCyber,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 拖动条：壁纸包写死赛博（壁纸版写法）；主题包跟随当前外观
              kWallpaperEdition
                  ? const DragHandle(isCyber: true)
                  : DragHandle(isCyber: isCyber),
              Padding(
                // 标题栏上下内边距：壁纸包 12 / 主题包 10
                padding: const EdgeInsets.symmetric(
                  vertical: kWallpaperEdition ? 12.0 : 10.0,
                  horizontal: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: fw,
                          color: isCyber
                              ? CyberColors.cyan
                              : AppleColors.textPrimary,
                          fontFamily: kWallpaperEdition ? 'MiSans' : null,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 22,
                        color: isCyber
                            ? CyberColors.titleWhite.withValues(alpha: 0.5)
                            : Colors.black.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 0.5, color: dividerColor),
              // 选项列表（最大高度：壁纸包 55% / 主题包 50% 屏幕高），超出可滚动
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height *
                      (kWallpaperEdition ? 0.55 : 0.5),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final selected = option.value == selectedValue;
                    // 选项行外观按包分流：
                    // - 壁纸包（壁纸版写法）：GestureDetector + 行背景微色，无圆点无分隔线
                    // - 主题包（主题版写法）：_SelectorRow，行首圆点标记 + 行间分隔线
                    if (kWallpaperEdition) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Navigator.of(ctx).pop();
                          onSelected(option.value);
                        },
                        child: Container(
                          color: selected
                              ? accent.withValues(alpha: 0.08)
                              : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      option.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: fw,
                                        color: selected ? accent : mainTextColor,
                                        fontFamily: 'MiSans',
                                      ),
                                    ),
                                    if (option.subtitle != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        option.subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: subTextColor,
                                          fontFamily: 'MiSans',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(
                                  CupertinoIcons.checkmark_alt,
                                  size: 18,
                                  color: accent,
                                ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _SelectorRow(
                      option: option,
                      selected: selected,
                      isCyber: isCyber,
                      mainTextColor: mainTextColor,
                      subTextColor: subTextColor,
                      dividerColor: dividerColor,
                      accent: accent,
                      globalFw: fw,
                      showDivider: index != options.length - 1,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        onSelected(option.value);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 选项行（主题包写法）：行首单选圆点标记 + 文字高亮 + 右侧对勾 + 行背景微色，
/// 行间分隔线左右对称居中、只在选项之间显示。
/// 壁纸包不走这个类，用 itemBuilder 里内联的 GestureDetector 行。
class _SelectorRow<T> extends StatelessWidget {
  final SelectorOption<T> option;
  final bool selected;
  final bool isCyber;
  final Color mainTextColor;
  final Color subTextColor;
  final Color dividerColor;
  final Color accent;
  final FontWeight globalFw;
  final bool showDivider;
  final VoidCallback onTap;

  const _SelectorRow({
    required this.option,
    required this.selected,
    required this.isCyber,
    required this.mainTextColor,
    required this.subTextColor,
    required this.dividerColor,
    required this.accent,
    required this.globalFw,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: selected ? accent.withValues(alpha: 0.08) : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Row(
                children: [
                  // 选中标记圆点
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? accent : Colors.transparent,
                      border: Border.all(
                        color: selected
                            ? accent
                            : (isCyber
                                  ? Colors.white.withValues(alpha: 0.25)
                                  : Colors.black.withValues(alpha: 0.25)),
                        width: selected ? 0 : 1.5,
                      ),
                    ),
                    child: selected
                        ? Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 12,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            // 选项文案跟随全局字体粗细（选中态仅靠颜色/对勾区分）
                            fontWeight: globalFw,
                            color: selected ? accent : mainTextColor,
                          ),
                        ),
                        if (option.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            option.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: subTextColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(CupertinoIcons.checkmark_alt, size: 18, color: accent),
                ],
              ),
            ),
          ),
        ),
        // 分隔线左右对称居中，只在选项之间显示
        if (showDivider)
          Divider(height: 0.5, indent: 46, endIndent: 46, color: dividerColor),
      ],
    );
  }
}

/// 弹窗选择器触发卡片
///
/// 整张卡显示当前选中值的文字，点击后弹出 [showSelectorSheet] 让用户重新选择。
/// 圆角与其他卡片一致（18），与下拉框外观区分。
/// 卡片外壳按包分流（[kWallpaperEdition]）：壁纸包 GlassCard / 主题包 OtherPageCard。
class SelectorFieldCard extends ConsumerWidget {
  final String hintText;
  final String currentValue;
  final String emptyHint;
  final VoidCallback onTap;

  const SelectorFieldCard({
    super.key,
    required this.hintText,
    required this.currentValue,
    required this.emptyHint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isCyber = ref.watch(themeProvider).themeMode == modeCyber;
    // 字重跟随全局粗细调节
    final FontWeight fw = FontWeight(ref.read(textWeightProvider));
    final String displayText = currentValue.isEmpty ? emptyHint : currentValue;

    final Widget content = Row(
      children: [
        Expanded(
          child: Text(
            displayText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: fw,
              // 选择器当前显示值：非空时跟随主字体色，空值占位跟随次字体色
              color: currentValue.isEmpty
                  ? ref.watch(themeProvider).themeColor.descColor()
                  : ref.watch(themeProvider).themeColor.titleColor(),
              fontFamily: kWallpaperEdition ? 'MiSans' : null,
            ),
          ),
        ),
        Icon(
          CupertinoIcons.chevron_down,
          size: 16,
          color: isCyber ? CyberColors.cyan : null,
        ),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // 触发卡片外壳按包分流（参数各按两版原来的写法）：
      // 壁纸包 GlassCard / 主题包 OtherPageCard
      child: kWallpaperEdition
          ? GlassCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 12,
              ),
              child: content,
            )
          : OtherPageCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 12,
              ),
              child: content,
            ),
    );
  }
}
