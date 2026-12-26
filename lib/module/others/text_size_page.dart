
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/commit_button.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/color_picker_sheet.dart';
import 'package:qinglong_app/base/ui/glass_segmented_tab.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';
import 'package:qinglong_app/base/ui/spring_scroll_view.dart';
import 'package:qinglong_app/base/ui/spring_sheet.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/utils/extension.dart';

import '../../base/sp_const.dart';
import '../../utils/sp_utils.dart';

class TextSizePage extends ConsumerStatefulWidget {
  const TextSizePage({super.key});

  @override
  ConsumerState<TextSizePage> createState() => _TextSizePageState();
}

class _TextSizePageState extends ConsumerState<TextSizePage>
    with TickerProviderStateMixin {
  double textScaleFactor = 1.0;
  /// 全局字体粗细（四档 400/500/600/700），默认 400
  int fontWeight = 400;
  late TabController _tabController;
  // 壁纸包：单组颜色，存壁纸版自己的两个键（spPrimaryTextColor / spSecondaryTextColor）
  Color? _primaryTextColor;
  Color? _secondaryTextColor;

  @override
  void initState() {
    textScaleFactor = SpUtil.getDouble(spTextScaleFactor, defValue: 1.0);
    fontWeight = SpUtil.getInt(spTextFontWeight, defValue: 400);
    if (kWallpaperEdition) {
      // 壁纸包：单组颜色，读取壁纸版自己的两个键
      _loadCustomColors();
    }
    // 默认显示当前主题模式对应的分段：赛博模式→赛博，否则→主题版
    final bool isCyberNow =
        ref.read(themeProvider).themeMode == modeCyber ||
        ref.read(themeProvider).themeMode == modeDark;
    _tabController = TabController(
      length: 2,
      vsync: this,
      // 壁纸包固定深色组（分段已隐藏）
      initialIndex: kWallpaperEdition ? 1 : (isCyberNow ? 1 : 0),
    );
    _lastGroupIndex = _tabController.index;
    _tabController.addListener(_onTabChanged);
    super.initState();
  }

  int _lastGroupIndex = 0;

  void _onTabChanged() {
    // 仅在分段 index 真正变化时重建预览/颜色卡片，避免动画期间重复 setState
    if (_tabController.index != _lastGroupIndex) {
      _lastGroupIndex = _tabController.index;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 当前选中的分段：0=主题版（非赛博），1=赛博
  bool get _isCyberGroup => _tabController.index == 1;

  // —— 当前分段的自定义颜色（Color?，未设置为 null）——
  Color? get _primaryCustom =>
      _isCyberGroup
          ? ref.watch(themeProvider).cyberPrimaryTextColor
          : ref.watch(themeProvider).themePrimaryTextColor;
  Color? get _secondaryCustom =>
      _isCyberGroup
          ? ref.watch(themeProvider).cyberSecondaryTextColor
          : ref.watch(themeProvider).themeSecondaryTextColor;

  /// 当前分段的预览主色（未设置自定义时用该组默认色）
  Color get _previewPrimary =>
      _primaryCustom ??
      (_isCyberGroup ? kCyberPrimaryTextDefault : kThemePrimaryTextDefault);
  /// 当前分段的预览次色
  Color get _previewSecondary =>
      _secondaryCustom ??
      (_isCyberGroup ? kCyberSecondaryTextDefault : kThemeSecondaryTextDefault);

  /// 壁纸包用：读取壁纸版自己的两个颜色键（不改名、不迁移）
  void _loadCustomColors() {
    final p = SpUtil.getInt(spPrimaryTextColor, defValue: -1);
    final s = SpUtil.getInt(spSecondaryTextColor, defValue: -1);
    _primaryTextColor = p >= 0 ? Color(p) : null;
    _secondaryTextColor = s >= 0 ? Color(s) : null;
  }

  void _savePrimaryColor(Color? color) {
    if (kWallpaperEdition) {
      // 壁纸包：单组颜色，走壁纸版自己的键；ThemeViewModel 内部会 notifyListeners 让全局重建
      _primaryTextColor = color;
      ref.read(themeProvider).setCustomPrimaryTextColor(color);
    } else {
      final t = ref.read(themeProvider);
      if (_isCyberGroup) {
        t.setCyberPrimaryTextColor(color);
      } else {
        t.setThemePrimaryTextColor(color);
      }
    }
    setState(() {});
  }

  void _saveSecondaryColor(Color? color) {
    if (kWallpaperEdition) {
      // 壁纸包：单组颜色，走壁纸版自己的键；ThemeViewModel 内部会 notifyListeners 让全局重建
      _secondaryTextColor = color;
      ref.read(themeProvider).setCustomSecondaryTextColor(color);
    } else {
      final t = ref.read(themeProvider);
      if (_isCyberGroup) {
        t.setCyberSecondaryTextColor(color);
      } else {
        t.setThemeSecondaryTextColor(color);
      }
    }
    setState(() {});
  }

  /// 重置字体设置：字体大小回标准 + 粗细回标准 + 主/次字体颜色恢复默认
  void _resetFontSettings() {
    textScaleFactor = 1;
    fontWeight = 400;
    _savePrimaryColor(null);
    _saveSecondaryColor(null);
    // 与颜色一致：立即持久化并全局生效，避免只重置本地未保存
    final app = context.findAncestorStateOfType<QlAppState>();
    app?.updateTextScaleFactor(1);
    app?.updateTextFontWeight(400);
  }

  /// 当前粗细档位文案（四档）
  String get _fontWeightLabel {
    return switch (fontWeight) {
      500 => "常规 (w500)",
      600 => "中等 (w600)",
      700 => "粗体 (w700)",
      _ => "标准 (w400)",
    };
  }

  void _showColorPicker(bool isPrimary) {
    // 壁纸包：单组颜色，默认色取当前主/次字体色；
    // 主题包：默认色跟随当前分段（主题版/赛博），避免赛博模式下主题版分段显示赛博色
    final Color defaultColor =
        kWallpaperEdition
            ? (isPrimary
                ? ref.read(themeProvider).themeColor.titleColor()
                : ref.read(themeProvider).themeColor.descColor())
            : (isPrimary ? _previewPrimary : _previewSecondary);
    final Color? custom =
        kWallpaperEdition
            ? (isPrimary ? _primaryTextColor : _secondaryTextColor)
            : (isPrimary ? _primaryCustom : _secondaryCustom);
    final Color initialColor = custom ?? defaultColor;

    showSpringSheet(
      context: context,
      builder: (ctx) {
        // 共享取色弹层（两包共用）
        return ColorPickerSheet(
          initialColor: initialColor,
          title: "选择颜色",
          subtitle: "主字体用于标题/任务名，次字体用于时间/描述/命令",
          onConfirm: (color) {
            if (isPrimary) {
              _savePrimaryColor(color);
            } else {
              _saveSecondaryColor(color);
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    return MediaQuery(
      data: MediaQueryData.fromView(View.of(context)),
      child: Scaffold(
        // 壁纸包底色透明（由主题层统一给）；主题包保持主题版写法
        backgroundColor:
            kWallpaperEdition ? Colors.transparent : theme.themeColor.bg2Color(),
        appBar: QlAppBar(
          canBack: true,
          title: "字体设置",
          actions: [
            CupertinoButton(
              onPressed: _resetFontSettings,
              padding: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Text(
                  "重置",
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).appBarTheme.iconTheme?.color,
                  ),
                ),
              ),
            ),
            CommitButton(
              onTap: () {
                context
                    .findAncestorStateOfType<QlAppState>()
                    ?.updateTextScaleFactor(textScaleFactor);
                context
                    .findAncestorStateOfType<QlAppState>()
                    ?.updateTextFontWeight(fontWeight);
                // 保存后留在字体设置页：全局字体变化会触发整树重建，
                // 若此时路退回"我的"页，重建 + 退场动画叠加必然掉帧；
                // 就地停留在本页，重建过程感知不到路转即无卡顿
                "已保存".toast();
              },
            ),
          ],
        ),
        body: SpringScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 分段切换：主题版 / 赛博（壁纸包只有一组深色：隐藏分段、固定深色组）
              if (!kWallpaperEdition) ...[
                GlassSegmentedTab(
                  tabs: const ["浅色", "深色"],
                  tabController: _tabController,
                ),
                const SizedBox(height: 4),
              ],

              // 卡片1：预览（3 行内容 + 右上角时间）
              _shellCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                child: MediaQuery(
                  data: MediaQueryData.fromView(
                    View.of(context),
                  ).copyWith(textScaler: TextScaler.linear(textScaleFactor)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "测试任务",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight(fontWeight),
                                color: kWallpaperEdition
                                    ? theme.customPrimaryTextColor
                                    : _previewPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "10 1-23/3 * * *",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight(fontWeight),
                                color: kWallpaperEdition
                                    ? theme.customSecondaryTextColor
                                    : _previewSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "task test/test.js",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight(fontWeight),
                                color: kWallpaperEdition
                                    ? theme.customSecondaryTextColor
                                    : _previewSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          "6/12 12:00",
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            color: kWallpaperEdition
                                ? theme.customSecondaryTextColor
                                : _previewSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 卡片2：字体大小调整
              _shellCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("A", style: TextStyle(fontSize: 12)),
                        const Text("A", style: TextStyle(fontSize: 22)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoSlider(
                        key: const Key('slider'),
                        value: textScaleFactor,
                        max: 1.4,
                        min: 0.6,
                        onChanged: (double value) {
                          textScaleFactor = value;
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: CupertinoButton(
                        onPressed: () {
                          textScaleFactor = 1;
                          setState(() {});
                        },
                        padding: EdgeInsets.zero,
                        child: Text(
                          "标准",
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 卡片2.5：字体粗细调整（四档：w400/w500/w600/w700，与字体大小滑块同风格）
              _shellCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text("细", style: TextStyle(fontSize: 14)),
                        Text("粗", style: TextStyle(fontSize: 20)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoSlider(
                        key: const Key('weight_slider'),
                        value: ((fontWeight - 400) / 100).toDouble(),
                        max: 3,
                        min: 0,
                        divisions: 3,
                        onChanged: (double value) {
                          fontWeight = 400 + (value.round() * 100);
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        _fontWeightLabel,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 卡片3：字体颜色自定义（主题包按当前分段；壁纸包单组）
              _shellCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kWallpaperEdition
                          ? "字体颜色"
                          : (_isCyberGroup ? "深色模式字体颜色" : "浅色模式字体颜色"),
                      style: TextStyle(
                        fontSize: 17,
                        color: kWallpaperEdition
                            ? theme.customPrimaryTextColor
                            : _previewPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "主字体用于标题/任务名，次字体用于时间/描述/命令",
                      style: TextStyle(
                        fontSize: 13,
                        color: kWallpaperEdition
                            ? theme.customSecondaryTextColor
                            : _previewSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildColorRow(
                      title: "主字体颜色",
                      color: kWallpaperEdition
                          ? (_primaryTextColor ?? theme.themeColor.titleColor())
                          : _previewPrimary,
                      onTap: () => _showColorPicker(true),
                    ),
                    kWallpaperEdition
                        ? const Divider(height: 1, color: Color(0x33FFFFFF))
                        : Divider(
                          height: 1,
                          color: theme.themeColor.settingBordorColor(),
                        ),
                    _buildColorRow(
                      title: "次字体颜色",
                      color: kWallpaperEdition
                          ? (_secondaryTextColor ?? theme.themeColor.descColor())
                          : _previewSecondary,
                      onTap: () => _showColorPicker(false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColorRow({
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = ref.watch(themeProvider);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  color: kWallpaperEdition
                      ? theme.customPrimaryTextColor
                      : _previewPrimary,
                ),
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                shape: appCornerBorder(
                  radius: 10,
                  side: kWallpaperEdition
                      ? const BorderSide(color: Color(0x33FFFFFF), width: 1)
                      : BorderSide(
                        color: theme.themeColor.settingBordorColor(),
                        width: 1,
                      ),
                ),
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: kWallpaperEdition
                  ? theme.customSecondaryTextColor
                  : _previewSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// 卡片外壳按包分流：壁纸包用壁纸版的 GlassCard，主题包保持主题版的 OtherPageCard。
Widget _shellCard({required EdgeInsets padding, required Widget child}) =>
    kWallpaperEdition
        ? GlassCard(padding: padding, child: child)
        : OtherPageCard.continuous(padding: padding, child: child);
