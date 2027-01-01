import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/spring_sheet.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/glow_sheet.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/base/ui/keyboard_inset.dart';
import 'package:qinglong_app/utils/search_text.dart';

/// 过滤选择器选项：同时匹配主标题（如模型 ID）与副标题（如归属方/说明），
/// 复用全项目统一的 [normalizeSearchQuery]/[matchesNormalizedQuery] 规则
/// （忽略大小写与多余空格/全角空格），空关键词返回完整列表。
List<SelectorOption<T>> filterSelectorOptions<T>(
  List<SelectorOption<T>> options,
  String rawQuery,
) {
  final String q = normalizeSearchQuery(rawQuery);
  if (q.isEmpty) return List<SelectorOption<T>>.of(options);
  return <SelectorOption<T>>[
    for (final SelectorOption<T> option in options)
      if (matchesNormalizedQuery(option.label, q) ||
          matchesNormalizedQuery(option.subtitle, q))
        option,
  ];
}

/// 通用底部弹窗选择器（可复用组件）
///
/// 用于替代原生 DropdownButtonFormField 等"顶部下拉"控件，
/// 从底部弹出（[showSpringSheet] 弹簧弹层），风格对齐：
/// - 选择通知方式弹窗（push_setting_page）
/// - 脚本目录选择弹窗（upload_script_widget）
///
/// 设计规范（四种外观共用的部分）：
/// - 顶部 40x4 圆角拖拽条
/// - 标题栏 + 右上角关闭按钮
/// - 标题与列表项字重跟随全局粗细调节（spTextFontWeight）
///
/// 外观分壁纸模式 / 其它外观两种做法（对外接口完全一致；数值差异见下面的私有令牌）：
/// - 壁纸模式：弹窗容器 OptimizedFrostedGlass + forceOpaqueSolid（100% 纯色，不跟随
///   卡片纯色调节），cyber 青色发光边框 / 其他浅灰边框；选项列表最大高度 = 屏幕高 *
///   0.55；选中项 = 主色文字 + 右侧对勾 + 行背景微色，无圆点无分隔线；文案读壁纸版
///   自定义字色
/// - 其它外观（浅色 / 白色 / 赛博，主题版写法）：选项列表最大高度 = 屏幕高 * 0.5；选中项 =
///   主色圆点标记 + 文字高亮 + 右侧对勾 + 行背景微色；分隔线左右对称居中，只在选项之间
///   显示；文案色走 themeProvider（跟随自定义字体色），非赛博强调色用主题 primaryColor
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

/// 弹窗标题栏的上下内边距：壁纸模式 12，其它外观 10（本文件私有令牌，ADR-0009）
final AppToken<double> _titlePadVertical = AppToken(
  light: (c) => 10,
  white: (c) => 10,
  cyber: (c) => 10,
  wallpaper: (c) => 12,
);

/// 弹窗选项列表的最大高度占屏幕高的比例：壁纸模式 0.55，其它外观 0.5
final AppToken<double> _listMaxHeightRatio = AppToken(
  light: (c) => 0.5,
  white: (c) => 0.5,
  cyber: (c) => 0.5,
  wallpaper: (c) => 0.55,
);

/// 显示通用底部弹窗选择器
///
/// 弹出后用户选择一个 [SelectorOption.value]，通过 [onSelected] 回调。
/// 如果用户点击空白/关闭按钮，弹窗关闭但 [onSelected] 不会触发。
///
/// [enableSearch] 默认 false（短列表保持原外观）；模型列表等长列表传 true，
/// 会在标题栏下显示搜索输入框、清除按钮、匹配计数与空结果提示，并自动避让键盘。
Future<void> showSelectorSheet<T>({
  required BuildContext context,
  required String title,
  required List<SelectorOption<T>> options,
  required T? selectedValue,
  required ValueChanged<T> onSelected,
  bool enableSearch = false,
  String searchHint = '搜索',
}) async {
  // 同步读取主题状态（在弹窗弹出前一次性读取，避免异步内 ref 失效）
  final container = ProviderScope.containerOf(context);
  final themeModel = container.read(themeProvider);
  // 弹窗字重跟随全局粗细调节（弹窗为瞬时场景，打开时读取一次）
  final FontWeight fw = FontWeight(container.read(textWeightProvider));
  // 弹窗列表项文案：选中态 = 强调色（保持）；未选中态 = 跟随字体色
  //   - 主标题（label）→ 主字体色；副标题（subtitle）→ 次字体色（令牌按外观取值）
  final Color mainTextColor = themeModel.themeColor.titleTextOrTheme();
  final Color subTextColor = themeModel.themeColor.searchDescOrTheme();
  // 强调色：赛博青色；非赛博时壁纸模式 AppleColors.accent，其它外观跟随主题 primaryColor
  final Color accent = themeModel.primaryColor;
  final Color dividerColor = context.themeColors.dividerColor();

  await showSpringSheet<void>(
    context: context,
    builder: (ctx) {
      // 外观只在这里判断一次：壁纸模式和其它外观的选项行结构不同（不是换个取值）。
      // 读打开弹窗时拿到的主题状态（和全局外观镜像同源）
      final bool wallpaper = themeModel.isWallpaper;
      // 标题栏三件套与选项行构建在两个分支（搜索/非搜索）间复用，不各写一份行样式
      final List<Widget> headerChildren = <Widget>[
        const DragHandle(),
        Padding(
          padding: EdgeInsets.symmetric(
            vertical: context.themeColors.resolve(_titlePadVertical),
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
                    color: context.themeColors.selectedText(),
                    fontFamily: context.themeColors.wallpaperFontFamily(),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(ctx).pop(),
                child: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 22,
                  color: context.themeColors.dimIcon(),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 0.5, color: dividerColor),
      ];

      Widget buildItem(
        BuildContext rowContext,
        List<SelectorOption<T>> items,
        int index,
      ) {
        final option = items[index];
        final selected = option.value == selectedValue;
        void choose() {
          Navigator.of(ctx).pop();
          onSelected(option.value);
        }

        // 选项行结构按外观分流：
        // - 壁纸模式（壁纸版写法）：GestureDetector + 行背景微色，无圆点无分隔线
        // - 其它外观（主题版写法）：_SelectorRow，行首圆点标记 + 行间分隔线
        if (wallpaper) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: choose,
            child: Container(
              color: selected
                  ? accent.withValues(alpha: 0.08)
                  : Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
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
                    Icon(CupertinoIcons.checkmark_alt, size: 18, color: accent),
                ],
              ),
            ),
          );
        }
        return _SelectorRow(
          option: option,
          selected: selected,
          mainTextColor: mainTextColor,
          subTextColor: subTextColor,
          dividerColor: dividerColor,
          accent: accent,
          globalFw: fw,
          showDivider: index != items.length - 1,
          onTap: choose,
        );
      }

      if (enableSearch) {
        return KeyboardAvoidingView(
          child: SpringSheetBody(
            child: GlowSheetContainer(
              child: _SearchableSelectorList<T>(
                headerChildren: headerChildren,
                options: options,
                searchHint: searchHint,
                fw: fw,
                mainTextColor: mainTextColor,
                subTextColor: subTextColor,
                accent: accent,
                dividerColor: dividerColor,
                itemBuilder: buildItem,
              ),
            ),
          ),
        );
      }

      return SpringSheetBody(
        child: GlowSheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...headerChildren,
              // 选项列表（最大高度：壁纸模式 55% / 其它外观 50% 屏幕高），超出可滚动
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      MediaQuery.of(context).size.height *
                      context.themeColors.resolve(_listMaxHeightRatio),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: options.length,
                  itemBuilder: (c, i) => buildItem(c, options, i),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 带搜索能力的模型/长列表选择内容（仅在 enableSearch=true 时挂载）。
/// 监听键盘高度变化以动态收紧列表最大高度，与外层 KeyboardAvoidingView 配合：
/// 外层把弹窗顶到键盘上方，内层保证「标题 + 搜索框 + 列表」总高度不超过剩余空间。
class _SearchableSelectorList<T> extends StatefulWidget {
  final List<Widget> headerChildren;
  final List<SelectorOption<T>> options;
  final String searchHint;
  final FontWeight fw;
  final Color mainTextColor;
  final Color subTextColor;
  final Color accent;
  final Color dividerColor;
  final Widget Function(
    BuildContext context,
    List<SelectorOption<T>> items,
    int index,
  ) itemBuilder;

  const _SearchableSelectorList({
    required this.headerChildren,
    required this.options,
    required this.searchHint,
    required this.fw,
    required this.mainTextColor,
    required this.subTextColor,
    required this.accent,
    required this.dividerColor,
    required this.itemBuilder,
  });

  @override
  State<_SearchableSelectorList<T>> createState() =>
      _SearchableSelectorListState<T>();
}

class _SearchableSelectorListState<T>
    extends State<_SearchableSelectorList<T>>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // 键盘高度经 View 原始 inset 变化，main.dart 已把 MediaQuery.viewInsets 归零，
    // 这里只刷新本组件的列表高度上限；搜索 TextField 元素不销毁、不丢焦点。
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final List<SelectorOption<T>> filtered = filterSelectorOptions<T>(
      widget.options,
      _query,
    );
    final double screenH = MediaQuery.of(context).size.height;
    final double ratioMax =
        screenH * context.themeColors.resolve(_listMaxHeightRatio);
    // 预留：标题栏(~50) + 搜索框与计数(~110) + 底部安全区与留白(~40) ≈ 200 逻辑像素
    double listMaxH = screenH - keyboardInsetOf(context) - 200;
    if (listMaxH > ratioMax) listMaxH = ratioMax;
    if (listMaxH < 96) listMaxH = 96;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...widget.headerChildren,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: ShapeDecoration(
              color: widget.mainTextColor.withValues(alpha: 0.05),
              shape: appCornerBorder(
                radius: 12,
                side: BorderSide(color: widget.dividerColor),
              ),
            ),
            child: Row(
              children: [
                Icon(CupertinoIcons.search, size: 16, color: widget.subTextColor),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('selector-sheet-search'),
                    contextMenuBuilder: copyableEditableTextMenu,
                    controller: _searchController,
                    maxLines: 1,
                    textInputAction: TextInputAction.search,
                    onChanged: (String value) => setState(() => _query = value),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    style: TextStyle(
                      fontSize: 14,
                      color: widget.mainTextColor,
                      fontWeight: widget.fw,
                    ),
                    cursorColor: widget.accent,
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: widget.subTextColor,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  GestureDetector(
                    key: const ValueKey<String>(
                      'selector-sheet-search-clear',
                    ),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, top: 6, bottom: 6),
                      child: Icon(
                        CupertinoIcons.clear_circled_solid,
                        size: 16,
                        color: widget.subTextColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (normalizeSearchQuery(_query).isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '共 ${widget.options.length} 项，匹配 ${filtered.length} 项',
                style: TextStyle(fontSize: 11, color: widget.subTextColor),
              ),
            ),
          ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: listMaxH),
          child: filtered.isEmpty
              ? SizedBox(
                  height: 104,
                  child: Center(
                    child: Text(
                      '未找到匹配结果',
                      style: TextStyle(
                        fontSize: 14,
                        color: widget.subTextColor,
                        fontWeight: widget.fw,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: filtered.length,
                  itemBuilder: (c, i) =>
                      widget.itemBuilder(c, filtered, i),
                ),
        ),
      ],
    );
  }
}

/// 选项行（其它外观，主题版写法）：行首单选圆点标记 + 文字高亮 + 右侧对勾 + 行背景微色，
/// 行间分隔线左右对称居中、只在选项之间显示。
/// 壁纸模式不走这个类，用 itemBuilder 里内联的 GestureDetector 行。
class _SelectorRow<T> extends StatelessWidget {
  final SelectorOption<T> option;
  final bool selected;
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                            : (context.themeColors.dragHandleColor()),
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
                            style: TextStyle(fontSize: 12, color: subTextColor),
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
/// 卡片外壳按外观取：壁纸模式 [GlassCard] / 其它外观 [OtherPageCard]（普通圆角，
/// 不是 [AppCard] 的连续曲率卡片，保持原样）。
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
    // 外壳按外观取：壁纸模式和其它外观用的卡片圆角曲线不同，只在这一个分支里判断
    final bool wallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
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
              fontFamily: ref
                  .watch(themeProvider)
                  .themeColor
                  .wallpaperFontFamily(),
            ),
          ),
        ),
        Icon(
          CupertinoIcons.chevron_down,
          size: 16,
          color: ref.watch(themeProvider).themeColor.accentOrNull(),
        ),
      ],
    );

    // 外壳按外观取（两版原来的写法）：壁纸模式毛玻璃；其它外观普通圆角的 OtherPageCard
    final Widget card;
    if (wallpaper) {
      card = GlassCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: content,
      );
    } else {
      card = OtherPageCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: content,
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}
