import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/base_state_widget.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/routes.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/card_transition_source.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/empty_widget.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/module/config/add_config_page.dart';
import 'package:qinglong_app/module/config/config_actions.dart';
import 'package:qinglong_app/module/config/config_bean.dart';
import 'package:qinglong_app/module/config/config_detail_page.dart';
import 'package:qinglong_app/utils/utils.dart';

import 'config_viewmodel.dart';

import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';

class ConfigPage extends ConsumerStatefulWidget {
  const ConfigPage({super.key});

  @override
  ConfigPageState createState() => ConfigPageState();
}

class ConfigPageState extends ConsumerState<ConfigPage>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        AutomaticKeepAliveClientMixin {
  // PageView 底部 tab 场景保活：切走不销毁，保留页内状态
  @override
  bool get wantKeepAlive => true;
  BuildContext? childContext;
  String? configContent;
  bool gotoConfigDetailed = false;
  final ScrollController _scrollController = ScrollController();

  /// 双击底部导航"配置"tab / 双击状态栏区域时回到列表顶部
  Future<void> move2Top() async {
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset <= 0) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadConfigData(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      if (MultiAccountPageState.actionEditConfig ==
          MultiAccountPageState.useAction()) {
        gotoConfigDetailed = false;
        loadConfigData(context);
      }
    }
  }

  Future<void> loadConfigData(BuildContext context) async {
    HttpResponse<String> result = await SingleAccountPageState.ofApi(context)
        .content("config.sh");
    if (!context.mounted) return;
    if (result.success && result.bean != null) {
      configContent = result.bean;

      if (MultiAccountPageState.actionEditConfig ==
              MultiAccountPageState.useAction() &&
          !gotoConfigDetailed) {
        gotoConfigDetailed = true;
        Navigator.of(context)
            .pushNamed(
              Routes.routeConfigEdit,
              arguments: {"title": "config.sh", "content": configContent},
            )
            .then((value) {
              if (!context.mounted) return;
              loadConfigData(context);
            });
      }
    }
  }

  /// 重新拉取配置文件列表（删除成功后刷新；列表页 keepAlive 需主动刷新）
  void refreshConfigList() {
    ref
        .read(
          SingleAccountPageState.ofConfigProvider(context)(
            getProviderName(context),
          ).notifier,
        )
        .loadData(context, false);
  }

  /// 长按配置文件卡片 → 更多操作弹层（编辑/分享/下载/删除）
  ///
  /// 自带文件不显示删除项，仅自建文件可删；删除成功后刷新列表。
  void _showActions(BuildContext context, ConfigBean bean) {
    HapticFeedback.mediumImpact();
    showConfigActions(context, bean: bean, onDeleted: refreshConfigList);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // keepAlive 保活（AutomaticKeepAliveClientMixin）
    final _ = ref.watch(themeProvider);
    return Scaffold(
      appBar: QlAppBar(
        canBack: false,
        title: "配置文件",
        actions: [
          CupertinoButton(
            color: Colors.transparent,
            padding: EdgeInsets.zero,
            onPressed: () {
              Navigator.of(context)
                  .push(
                    appPageRoute(builder: (context) => const AddConfigPage()),
                  )
                  .then((value) {
                    if (!context.mounted) return;
                    if (value != null && value == true) {
                      ref
                          .read(
                            SingleAccountPageState.ofConfigProvider(context)(
                              getProviderName(context),
                            ).notifier,
                          )
                          .loadData(context, false);
                    }
                  });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Center(
                child: Icon(
                  CupertinoIcons.add,
                  size: 24,
                  color: Theme.of(context).appBarTheme.iconTheme?.color,
                ),
              ),
            ),
          ),
        ],
      ),
      body: BaseStateWidget<ConfigViewModel>(
        builder: (ref, model, child) {
          List<Widget> list = [];
          for (int i = 0; i < model.list.length; i++) {
            ConfigBean value = model.list[i];

            // 兜底删除用的锚点目录（青龙配置目录下的隐藏辅助目录）不展示给用户
            if (value.title == kConfigDeleteAnchor) continue;

            if (value.title?.toLowerCase() == "config.sh") {
              list.add(
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 长按 → 配置文件更多操作（编辑/分享/下载/删除）
                  onLongPress: () => _showActions(context, value),
                  onDoubleTap: () {
                    Navigator.of(context)
                        .pushNamed(
                          Routes.routeConfigEdit,
                          arguments: {
                            "title": value.title,
                            "content": configContent,
                          },
                        )
                        .then((value) {
                          Future.delayed(const Duration(seconds: 1), () {
                            if (!context.mounted) return;
                            loadConfigData(context);
                          });
                        });
                  },
                  child: ConfigCell(bean: value, onDeleted: refreshConfigList),
                ),
              );
            } else {
              list.add(
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => _showActions(context, value),
                  child: ConfigCell(bean: value, onDeleted: refreshConfigList),
                ),
              );
            }
          }

          final Widget content = model.list.isEmpty
              ? const EmptyWidget()
              : RefreshIndicator(
                  color: Theme.of(context).primaryColor,
                  onRefresh: () async {
                    await loadConfigData(context);
                    if (!context.mounted) return;
                    return model.loadData(context, false);
                  },
                  child: ListView(
                    controller: _scrollController,
                    primary: false,
                    padding: const EdgeInsets.only(
                      bottom: kBottomNavigationBarHeight + 50,
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: list,
                  ),
                );
          // 与环境变量页、定时任务页同一写法：两种外观下保持同一棵树（背景层随外观增减），
          // 切换外观时列表和滚动位置原样保留，不整棵重建
          return AppPage(child: content);
        },
        model: SingleAccountPageState.ofConfigProvider(context)(
          getProviderName(context),
        ),
        onReady: (viewModel) {
          viewModel.loadData(context);
        },
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class ConfigCell extends ConsumerWidget {
  final ConfigBean bean;

  /// 详情页里删除成功返回 true 时回调（用于刷新列表）
  final VoidCallback? onDeleted;

  const ConfigCell({super.key, required this.bean, this.onDeleted});

  @override
  Widget build(BuildContext context, ref) {
    final ThemeColors themeColor = ref.watch(themeProvider).themeColor;
    // 字重：壁纸模式用配置页分组标题字重（深色配色下为 null，跟系统默认），
    // 其它外观跟全局字重设置（四档 400/500/600/700）
    final FontWeight? titleWeight = themeColor.wallpaperFixedWeight(
      themeColor.configTitleWeight(),
      FontWeight(ref.watch(textWeightProvider)),
    );
    final Widget configContent = Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      child: Row(
        children: [
          Expanded(
            child: Text(
              bean.title ?? "",
              maxLines: 1,
              style: TextStyle(
                overflow: TextOverflow.ellipsis,
                // 取色、字体：壁纸模式读壁纸版自定义字色（MiSans），其它外观跟主题取色；
                // 字重见上面的 titleWeight
                color: themeColor.titleTextOrTheme(),
                fontSize: 17,
                fontWeight: titleWeight,
                fontFamily: themeColor.wallpaperFontFamily(),
              ),
            ),
          ),
          Image.asset(
            "assets/images/icon_right.png",
            fit: BoxFit.cover,
            width: 18,
          ),
        ],
      ),
    );

    return SizedBox(
      width: MediaQuery.of(context).size.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 卡片外壳按外观分流：两版 CardTransitionSource 与卡片的嵌套顺序相反，不能并成一份。
          // 壁纸模式 = 转场源包住毛玻璃卡片；其它外观 = CapsuleGlowCard 包住转场源（四种外观都在这条分支）
          if (wallpaperMode)
            Container(
              margin: EdgeInsets.symmetric(
                horizontal: ref.watch(themeProvider).themeColor.cardMargin(),
                vertical: 6,
              ),
              // 卡片共享展开：点击卡片 → 卡片隐藏 → 容器从卡片矩形展开详情页
              child: CardTransitionSource(
                sourceBuilder: (ctx) => configContent,
                pageBuilder: (context) => ConfigDetailPage(bean: bean),
                blurSigma: 6,
                blurTintColor: CyberColors.bg.withValues(alpha: 0.50),
                onResult: (value) {
                  // 详情页里删除成功会 pop(true)：回到列表时同步刷新
                  if (value == true) onDeleted?.call();
                },
                child: ref.watch(cardGlassEnabledProvider)
                    // 壁纸毛玻璃卡：prism 清透棱镜外壳（无青色描边），内部 Material/内容与转场源不动
                    ? PrismLiquidCardShell(
                        radius: AppleColors.radiusCard,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            AppleColors.radiusCard,
                          ),
                          child: configContent,
                        ),
                      )
                    // 纯色卡保留原纯色与描边样式
                    : OptimizedFrostedGlass(
                        sigma: 0, // 纯色卡固定走 cardSolidColor
                        tintColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppleColors.radiusCard),
                        child: Container(
                          decoration: ShapeDecoration(
                            color: Colors.transparent,
                            shape: appCornerBorder(
                              radius: AppleColors.radiusCard,
                              side: BorderSide(
                                color: CyberColors.cardStroke,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppleColors.radiusCard,
                            ),
                            child: configContent,
                          ),
                        ),
                      ),
              ),
            )
          else
            // 卡片共享展开：点击 → 内容隐藏 → 容器从卡片矩形展开配置详情；
            // 卡片外壳（CapsuleGlowCard）保持可见，收回时无缝衔接。
            // configContent 为无状态配置（无 GlobalKey），child 与 source 复用安全
            CapsuleGlowCard.continuous(
              isPinned: false,
              margin: EdgeInsets.symmetric(
                horizontal: AppleColors.spaceMd,
                vertical: 6,
              ),
              child: ClipPath(
                clipper: ShapeBorderClipper(
                  shape: appCornerBorder(radius: AppleColors.radiusCard),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: CardTransitionSource(
                    child: configContent,
                    sourceBuilder: (_) => configContent,
                    pageBuilder: (context) => ConfigDetailPage(bean: bean),
                    // 详情页里删除成功会 pop(true)：回到列表时同步刷新
                    onResult: (value) {
                      if (value == true) onDeleted?.call();
                    },
                  ),
                ),
              ),
            ),
          const SizedBox.shrink(),
        ],
      ),
    );
  }
}
