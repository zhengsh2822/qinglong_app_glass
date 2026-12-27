import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/routes.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_card.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/container_transform_route.dart';
import 'package:qinglong_app/base/ui/card_transition_source.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';
import 'package:qinglong_app/base/ui/feature_grid.dart';
import 'package:qinglong_app/base/ui/lazy_load_state.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/feature_icons.dart';
import 'package:qinglong_app/module/in_app_purchase_page.dart';
import 'package:qinglong_app/module/others/blur_settings_page.dart';
import 'package:qinglong_app/module/others/change_account_page.dart';
import 'package:qinglong_app/module/others/client_ip_page.dart';
import 'package:qinglong_app/module/others/dependencies/dependency_setting_page.dart';
import 'package:qinglong_app/module/others/sort_account_page.dart';
import 'package:qinglong_app/module/others/storage_retention_page.dart';
import 'package:qinglong_app/module/others/text_size_page.dart';
import 'package:qinglong_app/module/others/update_password_page.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/floating_clock_service.dart';
import 'package:qinglong_app/utils/icloud_utils.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:path/path.dart' as ints;

import '../../main.dart';
import '../appkey/appkey_page.dart';
import '../home/system_bean.dart';
import '../push_setting_page.dart';
import '../scan_page.dart';
import '../task/task_page.dart';
import '../update_max_account_page.dart';

/// 「我的」页顶部卡片的随机诗句字号：深色配色（赛博 / 壁纸模式）12，浅色配色 13
final AppToken<double> _headerDescSizeToken = AppToken.sameWallpaper(
  light: (c) => 13,
  white: (c) => 13,
  cyber: (c) => 12,
);

/// 「我的」页各卡片标题字号：赛博 16，其它外观 17
final AppToken<double> _cardTitleSizeToken = AppToken(
  light: (c) => 17,
  white: (c) => 17,
  cyber: (c) => 16,
  wallpaper: (c) => 17,
);

class OtherPage extends ConsumerStatefulWidget {
  const OtherPage({super.key});

  @override
  OtherPageState createState() => OtherPageState();
}

class OtherPageState extends ConsumerState<OtherPage>
    with LazyLoadState<OtherPage>, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  var toggleValue = false;
  String? userIcon;
  String userName = "青龙客户端";
  var desc = "欢迎使用青龙客户端".obs;
  Map<String, dynamic> poetData = {};

  /// 功能按钮字重（build 顶部 watch textWeightProvider，跟随全局四档调节）
  FontWeight _featureFw = FontWeight.w400;

  @override
  void initState() {
    super.initState();
    delLogsByExperiedDate();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  final ScrollController _scrollController = ScrollController();
  GlobalKey<RefreshIndicatorState> refreshKey = GlobalKey();

  /// 顶部账号卡片的共享转场源（仅头像/名称区域触发）
  final GlobalKey _userHeaderKey = GlobalKey();
  bool _accountOpening = false;

  /// 顶部卡片的颜色 / 字号 / 字重缓存：转场源内容在点击回调里构建，
  /// 那时不能调用 ref.watch，所以在 build 里按令牌取好缓存在这里（两种外壳都读它）。
  Color _headerTitleColor = CyberColors.titleWhite;
  Color _headerDescColor = CyberColors.descColor;
  double _headerDescSize = 13;
  double _cardTitleSize = 17;
  FontWeight _headerFw = FontWeight.w600;
  Color _featurePrimaryColor = CyberColors.cyan;
  Color _featureTitleColor = CyberColors.titleWhite;

  Future<void> move2Top() async {
    if (_scrollController.offset !=
        _scrollController.position.minScrollExtent) {
      await scrollToTop();
    } else {
      if (refreshKey.currentState?.mounted ?? false) {
        await refreshKey.currentState?.show();
      }
    }
  }

  Future<void> scrollToTop() async {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    );
  }

  /// 长按修改账号名称（别名）
  void _editAlias() {
    final userInfo = SingleAccountPageState.ofUserInfo(context);
    final currentIndex = SingleAccountPageState.of(context)?.index ?? 0;
    // 使用 rawAlias 获取真实别名（不回退到 host），避免 initialValue 显示成 host
    final currentAlias = userInfo.rawAlias ?? "";
    showInputDialog(
      context,
      title: '修改名称',
      hintText: '请输入名称',
      initialValue: currentAlias,
      inputFormatters: [LengthLimitingTextInputFormatter(20)],
    ).then((newAlias) {
      if (newAlias == null) return;
      final trimmed = newAlias.trim();
      if (trimmed == currentAlias) return;
      final alias = trimmed.isEmpty ? null : trimmed;
      userInfo.updateToken(
        currentIndex,
        userInfo.host,
        userInfo.token,
        userInfo.useSecretLogined,
        alias,
      );
      // 同步更新 historyAccounts，若没有匹配 host 的 bean 则新建一个保存
      final multiVM = getIt<MultiAccountUserInfoViewModel>();
      bool found = false;
      for (final bean in multiVM.historyAccounts) {
        if (bean.host == userInfo.host) {
          bean.alias = alias;
          multiVM.save2HistoryAccount(bean);
          found = true;
          break;
        }
      }
      if (!found) {
        multiVM.save2HistoryAccount(
          UserInfoBean(
            host: userInfo.host,
            alias: alias,
            userName: userInfo.userName,
            password: userInfo.passWord,
            useSecretLogined: userInfo.useSecretLogined,
          ),
        );
      }
      "名称已更新".toast();
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final themeState = ref.watch(themeProvider);
    // 顶卡的颜色 / 字号 / 字重按令牌取好缓存（原因见字段注释）
    _headerTitleColor = themeState.themeColor.adaptiveTitle();
    _headerDescColor = themeState.themeColor.adaptiveDesc();
    _headerDescSize = themeState.themeColor.resolve(_headerDescSizeToken);
    _cardTitleSize = themeState.themeColor.resolve(_cardTitleSizeToken);
    // 全局字重：壁纸模式下顶卡 / 卡片标题用固定 w600，其它外观跟随全局设置
    final FontWeight globalFw = FontWeight(ref.watch(textWeightProvider));
    _headerFw = themeState.themeColor.wallpaperFixedWeight(
      FontWeight.w600,
      globalFw,
    )!;
    _featurePrimaryColor = themeState.primaryColor;
    _featureTitleColor = themeState.themeColor.titleColor();
    // 功能按钮字重跟随全局设置（我的页各功能入口统一）
    _featureFw = globalFw;
    Widget body = RefreshIndicator(
      key: refreshKey,
      onRefresh: () async {
        await loadPoet();
      },
      child: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top,
            // 与其他三个底部 Tab 页一致：仅预留导航栏高度 + 标准留白
            bottom: kBottomNavigationBarHeight + 50,
          ),
          child: Column(
            children: [
              // 顶部用户信息区（替代原 250px 图片色块，使用毛玻璃卡片）
              _buildUserHeader(),
              // 卡片间距对齐列表页标准（12px，此前 spaceLg 明显宽于其他页）
              const SizedBox(height: 12),
              // APP功能介绍
              _buildAppIntroCard(),
              const SizedBox(height: 12),
              // 账号设置/第三方功能
              _buildMultiAccountCard(),
              const SizedBox(height: 12),
              // 高级功能
              _buildAdvancedCard(),
              const SizedBox(height: 12),
              // 日志管理
              _buildLogCard(),
              const SizedBox(height: 12),
              // 基础功能
              _buildBasicCard(),
            ],
          ),
        ),
      ),
    );
    // 其它外观：赛博模式垫 CyberBackground（底部光影）；壁纸模式不包，直接透出全局壁纸层（壁纸版写法）
    body = AppPage(child: body);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      // 壁纸模式恒透明（全局壁纸层透出）；其它外观按主题版取底色
      backgroundColor: ref.watch(themeProvider).themeColor.pageBg(),
      body: body,
    );
  }

  /// 顶部头像/名称区域 → 切换账号页（共享容器转场）
  ///
  /// 仅该区域触发；下方仪表盘/订阅/脚本/依赖保持主项目原有 onTap，
  /// 不并入账号页触发区，避免误触。
  void _openAccountPageFromHeader() {
    if (SpUtil.getInt(spVIP, defValue: typeNormal) == typeNormal) {
      Navigator.of(context).push(
        appPageRoute(
          builder: (context) => const InAppPurchasePage(fromDirectly: true),
        ),
      );
      return;
    }
    if (SpUtil.getBool(spSingleInstance, defValue: false)) {
      return;
    }

    final RenderBox? box =
        _userHeaderKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      // 布局未完成时保持原行为，避免点击失效
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation1, animation2) =>
              const ChangeAccountPage(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
      return;
    }

    final Rect rect = box.localToGlobal(Offset.zero) & box.size;
    final Widget sourceChild = _buildWallpaperUserHeaderContent();

    HapticFeedback.lightImpact();
    setState(() => _accountOpening = true);

    Navigator.of(context)
        .push(
          ContainerTransformRoute(
            sourceRect: rect,
            sourceChild: sourceChild,
            // 容器里的壁纸层和底色按当前外观取（壁纸模式：展开容器内必须带壁纸
            // 框架，不能回落成纯色底——壁纸版原样，见 routeAccountBackdrop）
            followAppearance: true,
            sourceBlurSigma: SpUtil.getDouble(spCardBlurSigma, defValue: 10),
            pageBuilder: (context, animation) =>
                ChangeAccountPage(animation: animation),
          ),
        )
        .whenComplete(() {
          if (mounted) {
            setState(() => _accountOpening = false);
          }
        });
  }

  /// 顶部用户信息区。卡壳按外观分流：
  /// - 壁纸模式：透明毛玻璃卡片，全卡作为转场视觉源；点击入口只在头像/名称区域。
  /// - 其它外观：主题版卡片，整张卡片包在 CardTransitionSource 里（账号页的转场源）。
  Widget _buildUserHeader() {
    // 其它外观：主题版写法——点击后卡片内容隐藏、容器从卡片矩形展开账号页，返回时收回原处（与五列表页同款）
    if (!wallpaperMode) {
      return OtherPageCard.continuous(
        margin: const EdgeInsets.fromLTRB(
          AppleColors.spaceMd,
          AppleColors.spaceMd,
          AppleColors.spaceMd,
          0,
        ),
        padding: const EdgeInsets.fromLTRB(15, 20, 15, 15),
        child: CardTransitionSource(
          child: _buildUserHeaderContent(),
          sourceBuilder: (ctx) => _buildUserHeaderContent(),
          pageBuilder: (context) => const ChangeAccountPage(),
        ),
      );
    }
    return Opacity(
      opacity: _accountOpening ? 0 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
        child: KeyedSubtree(
          key: _userHeaderKey,
          child: GlassCard(
            sigma: 10,
            child: _buildWallpaperUserHeaderContent(),
          ),
        ),
      ),
    );
  }

  /// 顶部账号卡片内容（不含内边距的 Column）。
  ///
  /// 两版对内边距的处理不同，所以拆成两层：
  /// - 壁纸模式：[_buildWallpaperUserHeaderContent] 把内边距（15, 20, 15, 15）放进内容里，
  ///   可见卡片和共享转场的源内容共用它，两处必须一致；
  /// - 其它外观：内边距由 [OtherPageCard] 的 padding 提供，卡片内容和转场源内容都是这个 Column（主题版写法）。
  Widget _buildUserHeaderContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          // 非会员点击推 VIP 页；单实例模式占位消费点击（不进账号页）。
          // 会员且多账号：其它外观置 null，让外层 CardTransitionSource 接管（整张卡片作为转场源）；
          // 壁纸模式走 _openAccountPageFromHeader（仅头像/名称区域作为转场源）
          onTap: _userHeaderOnTap(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipPath(
                clipper: ShapeBorderClipper(shape: appCornerBorder(radius: 18)),
                child: (userIcon != null && userIcon!.isNotEmpty)
                    ? Image.network(
                        userIcon!,
                        width: 60,
                        height: 60,
                        cacheWidth: 120,
                        cacheHeight: 120,
                        errorBuilder: (_, __, ___) {
                          return Image.asset(
                            getImageByVIPLogo(),
                            width: 60,
                            height: 60,
                          );
                        },
                      )
                    : Image.asset(getImageByVIPLogo(), width: 60, height: 60),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 5),
                    GestureDetector(
                      onLongPress: () => _editAlias(),
                      child: Text(
                        (SingleAccountPageState.ofUserInfo(context).alias ==
                                    null ||
                                SingleAccountPageState.ofUserInfo(context)
                                    .alias!
                                    .isEmpty)
                            ? userName
                            : SingleAccountPageState.ofUserInfo(context).alias!,
                        maxLines: 1,
                        style: TextStyle(
                          // 颜色 / 字重读 build 里的缓存（见字段注释）
                          color: _headerTitleColor,
                          fontSize: 18,
                          fontWeight: _headerFw,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Obx(
                      () => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (poetData.isEmpty) return;
                          // 与官方一致：点击随机更换诗句，而非跳转详情页
                          loadPoet();
                        },
                        child: Text(
                          desc.value,
                          style: TextStyle(
                            color: _headerDescColor,
                            fontSize: _headerDescSize,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildFeatureButton(
              title: "仪表盘",
              leading: const FeatureIconView(
                AppFeatureIcon.dashboard,
                size: 28,
              ),
              iconSize: 28,
              fontSize: 15,
              onTap: () {
                Navigator.of(context).pushNamed(Routes.routeDashboard);
              },
            ),
            _buildFeatureButton(
              title:
                  getIt<SystemBean>(
                    instanceName:
                        (SingleAccountPageState.of(context)?.index ?? 0)
                            .toString(),
                  ).isUpperVersion2_13_0()
                  ? "订阅管理"
                  : "拉库管理",
              leading: const FeatureIconView(
                AppFeatureIcon.subscribe,
                size: 28,
              ),
              iconSize: 28,
              fontSize: 15,
              onTap: () {
                if (getIt<SystemBean>(
                  instanceName: (SingleAccountPageState.of(context)?.index ?? 0)
                      .toString(),
                ).isUpperVersion2_13_0()) {
                  Navigator.of(context).pushNamed(Routes.routeSubscribeList);
                } else {
                  Navigator.of(context).push(
                    appPageRoute(
                      builder: (context) =>
                          const TaskPage(onlyShowPullRepo: true),
                    ),
                  );
                }
              },
            ),
            _buildFeatureButton(
              title: "脚本管理",
              leading: const FeatureIconView(AppFeatureIcon.script, size: 28),
              iconSize: 28,
              fontSize: 15,
              onTap: () {
                Navigator.of(context).pushNamed(Routes.routeScript);
              },
            ),
            _buildFeatureButton(
              title: "依赖管理",
              leading: const FeatureIconView(
                AppFeatureIcon.dependency,
                size: 28,
              ),
              iconSize: 28,
              fontSize: 15,
              onTap: () {
                Navigator.of(context).pushNamed(Routes.routeDependency);
              },
            ),
          ],
        ),
      ],
    );
  }

  /// 壁纸模式顶部卡片内容：内边距（15, 20, 15, 15）随内容走。
  /// 可见卡片和共享转场的源内容共用它，两处必须一致（壁纸版写法）。
  Widget _buildWallpaperUserHeaderContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 15),
      child: _buildUserHeaderContent(),
    );
  }

  /// 顶部头像/名称区域的点击：
  /// - 非会员 → 推 VIP 页；单实例模式 → 占位消费点击，不进账号页；
  /// - 会员且多账号：其它外观返回 null，让外层 CardTransitionSource 接管（整张卡片展开账号页）；
  ///   壁纸模式返回 [_openAccountPageFromHeader]（仅头像/名称区域作为转场源）。
  VoidCallback? _userHeaderOnTap() {
    if (SpUtil.getInt(spVIP, defValue: typeNormal) == typeNormal) {
      return () {
        Navigator.of(context).push(
          appPageRoute(
            builder: (context) => const InAppPurchasePage(fromDirectly: true),
          ),
        );
      };
    }
    if (SpUtil.getBool(spSingleInstance, defValue: false)) {
      // 单实例模式：空回调占位消费点击
      return () {};
    }
    return wallpaperMode ? _openAccountPageFromHeader : null;
  }

  /// APP功能介绍卡片
  Widget _buildAppIntroCard() {
    void openIntro() {
      Navigator.of(context)
          .push(
            appPageRoute(
              builder: (context) => const InAppPurchasePage(fromDirectly: true),
            ),
          )
          .then((value) {
            setState(() {});
          });
    }

    final Widget content = Row(
      children: [
        Text(
          "APP功能介绍",
          style: TextStyle(
            fontWeight: _headerFw,
            fontSize: _cardTitleSize,
            color: ref.watch(themeProvider).themeColor.titleColor(),
          ),
        ),
        const Spacer(),
      ],
    );
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      sigma: 10,
      onTap: openIntro,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
      child: content,
    );
  }

  /// 多帐号设置/第三方功能卡片
  Widget _buildMultiAccountCard() {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      sigma: 10,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            "账号设置/第三方功能",
            style: TextStyle(
              fontWeight: FontWeight(ref.watch(textWeightProvider)),
              fontSize: _cardTitleSize,
              color: ref.watch(themeProvider).themeColor.titleColor(),
            ),
          ),
          const SizedBox(height: 10),
          // 功能按钮每行最多 4 个、行内 spaceEvenly 居中。两版容器不同：壁纸版是单行 Row，
          // 主题版是 FeatureGrid（每行就是一个 Row(spaceEvenly)，入口不超过 4 个时布局一致）；
          // 统一用主题版的 FeatureGrid，超过 4 个入口时自动换行不溢出
          FeatureGrid(
            children: [
              _buildFeatureButton(
                title: "多账号数",
                icon: CupertinoIcons.infinite,
                onTap: () {
                  if (SpUtil.getBool(spSingleInstance, defValue: false)) {
                    '请先进入 系统设置 关闭单实例模式'.toast();
                    return;
                  }
                  Navigator.of(context).push(
                    appPageRoute(
                      builder: (context) => const UpdateMaxAccountPage(),
                    ),
                  );
                },
              ),
              if (!SpUtil.getBool(spSingleInstance, defValue: false))
                _buildFeatureButton(
                  title: "账号排序",
                  icon: CupertinoIcons.arrow_swap,
                  onTap: () {
                    Navigator.of(context).push(
                      appPageRoute(
                        builder: (context) => const SortAccountPage(),
                      ),
                    );
                  },
                ),
              _buildFeatureButton(
                title: "京东助手",
                icon: CupertinoIcons.gift,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeJdck);
                },
              ),
              // 悬浮时间依赖 Android 系统悬浮窗（WindowManager + 悬浮窗权限），
              // iOS 不允许第三方 App 创建系统悬浮窗，故 iOS 侧不展示该入口
              if (!Platform.isIOS)
                _buildFeatureButton(
                  title: "悬浮时间",
                  icon: CupertinoIcons.clock,
                  onTap: () async {
                    final started = await FloatingClockService.toggleFloating();
                    if (!started) {
                      '请授予悬浮窗权限后再次点击'.toast();
                    } else {
                      '悬浮时钟已开启'.toast();
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 高级功能卡片
  Widget _buildAdvancedCard() {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      sigma: 10,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            "高级功能",
            style: TextStyle(
              fontWeight: FontWeight(ref.watch(textWeightProvider)),
              fontSize: _cardTitleSize,
              color: ref.watch(themeProvider).themeColor.titleColor(),
            ),
          ),
          const SizedBox(height: 10),
          FeatureGrid(
            children: [
              _buildFeatureButton(
                title: "扫描依赖",
                icon: CupertinoIcons.doc_text_search,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(
                      builder: (context) => const ScanPage(),
                      blurred: true,
                    ),
                  );
                },
              ),
              _buildFeatureButton(
                title: "字体大小",
                icon: CupertinoIcons.textformat_size,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(builder: (context) => const TextSizePage()),
                  );
                },
              ),
              _buildFeatureButton(
                title: "文件备份",
                icon: CupertinoIcons.cloud_upload,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeFileBackup);
                },
              ),
              // 主题版：单实例模式下隐藏「AI 助手」入口（配合按账号槽位隔离策略）；壁纸版无条件展示
              if (wallpaperMode ||
                  !SpUtil.getBool(spSingleInstance, defValue: false))
                _buildFeatureButton(
                  title: "AI 助手",
                  icon: Icons.auto_awesome_outlined,
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      Routes.routeAgent,
                      arguments: SingleAccountPageState.ofIndex(context),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// 日志管理卡片（主题版新增）：任务/登录/通知日志 + 日志清理频率
  Widget _buildLogCard() {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      sigma: 10,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            "日志管理",
            style: TextStyle(
              fontWeight: FontWeight(ref.watch(textWeightProvider)),
              fontSize: _cardTitleSize,
              color: ref.watch(themeProvider).themeColor.titleColor(),
            ),
          ),
          const SizedBox(height: 10),
          FeatureGrid(
            children: [
              _buildFeatureButton(
                title: "任务日志",
                icon: CupertinoIcons.square_stack_3d_down_right,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeTaskLog);
                },
              ),
              _buildFeatureButton(
                title: "登录日志",
                icon: CupertinoIcons.text_badge_checkmark,
                onTap: () {
                  if (SingleAccountPageState.ofUserInfo(context)
                      .useSecretLogined) {
                    "使用client_id方式登录无法获取登录日志".toast();
                  } else {
                    Navigator.of(context).pushNamed(Routes.routeLoginLog);
                  }
                },
              ),
              _buildFeatureButton(
                title: "通知日志",
                icon: CupertinoIcons.bell_fill,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeNotifyLog);
                },
              ),
              _buildFeatureButton(
                title: "日志设置",
                icon: CupertinoIcons.gobackward_30,
                onTap: () {
                  _delLog(context);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// 基础功能卡片
  Widget _buildBasicCard() {
    // 这三个入口的有无和位置两版不同，先建成变量再按包摆放：
    // - 「IP 与代理」：主题版排在「修改密码」之前；壁纸版排在「应用设置」之后；
    // - 「壁纸设置」「模糊调节」：壁纸模式专属入口，其它外观没有。
    final Widget ipButton = _buildFeatureButton(
      title: "IP 与代理",
      icon: CupertinoIcons.arrow_left_right_circle,
      onTap: () {
        Navigator.of(context)
            .push(appPageRoute(builder: (context) => const ClientIpPage()));
      },
    );
    final Widget wallpaperSettingButton = _buildFeatureButton(
      title: "壁纸设置",
      icon: CupertinoIcons.photo,
      onTap: () {
        Navigator.of(context).pushNamed(Routes.routeWallpaperSetting);
      },
    );
    final Widget blurButton = _buildFeatureButton(
      title: "模糊调节",
      icon: CupertinoIcons.circle_grid_3x3,
      onTap: () {
        Navigator.of(context)
            .push(appPageRoute(builder: (context) => const BlurSettingsPage()));
      },
    );
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      sigma: 10,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            "基础功能",
            style: TextStyle(
              fontWeight: FontWeight(ref.watch(textWeightProvider)),
              fontSize: _cardTitleSize,
              color: ref.watch(themeProvider).themeColor.titleColor(),
            ),
          ),
          const SizedBox(height: 10),
          FeatureGrid(
            children: [
              _buildFeatureButton(
                title: "系统设置",
                icon: CupertinoIcons.shield_lefthalf_fill,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeSetting);
                },
              ),
              _buildFeatureButton(
                title: "依赖设置",
                icon: CupertinoIcons.cube_box,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(
                      builder: (context) => const DependencySettingPage(),
                    ),
                  );
                },
              ),
              _buildFeatureButton(
                title: "存储清理",
                icon: CupertinoIcons.trash,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(
                      builder: (context) => const StorageRetentionPage(),
                    ),
                  );
                },
              ),
              // 「IP 与代理」主题版排在「修改密码」之前（壁纸版排在「应用设置」之后，见下方展开式）
              if (!wallpaperMode) ipButton,
              _buildFeatureButton(
                title: "修改密码",
                icon: CupertinoIcons.lock_shield,
                onTap: () {
                  if (SingleAccountPageState.ofUserInfo(context)
                      .useSecretLogined) {
                    "使用client_id方式登录无法修改密码".toast();
                  } else {
                    Navigator.of(context).push(
                      appPageRoute(
                        builder: (context) => const UpdatePasswordPage(),
                      ),
                    );
                  }
                },
              ),
              _buildFeatureButton(
                title: "通知设置",
                icon: CupertinoIcons.envelope,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(builder: (context) => const PushSettingPage()),
                  );
                },
              ),
              _buildFeatureButton(
                title: "应用设置",
                icon: CupertinoIcons.gear_alt,
                onTap: () {
                  Navigator.of(context).push(
                    appPageRoute(builder: (context) => const AppKeyPage()),
                  );
                },
              ),
              // 壁纸模式专属入口，壁纸版原来的位置：「IP 与代理」之后、「关于软件」之前
              if (wallpaperMode) ...[
                ipButton,
                wallpaperSettingButton,
                blurButton,
              ],
              _buildFeatureButton(
                title: "关于软件",
                icon: CupertinoIcons.info_circle,
                onTap: () {
                  Navigator.of(context).pushNamed(Routes.routeAbout);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 「日志设置」：立即弹窗（用默认值 30 占位），通过 valueLoader 异步加载当前频率，
  /// 避免冷启动首次点击时"等网络请求才弹窗"的延迟感。
  void _delLog(BuildContext context) async {
    final days = await showFrequencyDialog(
      context,
      title: '日志删除频率',
      initialValue: 30,
      maxValue: 1000,
      valueLoader: () async {
        var response = await SingleAccountPageState.ofApi(context).logDel();
        if (response.success) {
          final bean = response.bean;
          if (bean != null) {
            final freq =
                bean.info?.logRemoveFrequency ??
                bean.frequency ??
                bean.info?.frequency;
            if (freq != null) {
              return freq;
            }
          }
        }
        return null;
      },
    );
    if (days != null) {
      commitLogDel(days);
    }
  }

  void commitLogDel(int time) async {
    var response = await SingleAccountPageState.ofApi(context).logDelTime(time);
    if (response.success) {
      "修改成功".toast();
    } else {
      response.message?.toast();
    }
  }

  /// 统一功能按钮组件（支持矢量图标 / 图片 / 图标）
  /// 顶部4按钮用矢量图标 [leading]（FeatureIconView 28x28）+fontSize15，其余用图标24x24+fontSize16
  Widget _buildFeatureButton({
    required String title,
    required GestureTapCallback onTap,
    Widget? leading,
    String? imagePath,
    IconData? icon,
    double iconSize = 24,
    double fontSize = 16,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null)
                leading
              else if (imagePath != null)
                Image.asset(
                  imagePath,
                  width: iconSize,
                  height: iconSize,
                  fit: BoxFit.contain,
                )
              else
                Icon(icon, color: _featurePrimaryColor, size: iconSize),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  // 显式指定 MiSans：CupertinoButton 默认 DefaultTextStyle 为
                  // CupertinoSystemText(inherit:false)，不指定会回退系统字体导致字重映射异常（粗一级）
                  fontFamily: 'MiSans',
                  fontSize: fontSize,
                  fontWeight: _featureFw,
                  color: _featureTitleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String getImageByVIPLogo() {
    return "assets/images/ql.png";
  }

  @override
  void onLazyLoad() async {
    var response = await SingleAccountPageState.ofApi(context).user();
    if (!mounted) return;

    if (response.success) {
      userIcon = response.bean?.avatar;
      userName = response.bean?.username ?? "青龙客户端";
      if (userIcon != null && userIcon!.isNotEmpty) {
        userIcon =
            "${SingleAccountPageState.ofUserInfo(context).host}/api/static/$userIcon";
      }
      setState(() {});
    }
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      loadPoet();
    });
  }

  void delLogsByExperiedDate() async {
    try {
      int before = SpUtil.getInt(
        spLocalBackUpFileExperiedTime,
        defValue: getDefaultLogExperiedTime(),
      );
      String now = DateFormat('yyyy-MM-dd').format(DateTime.now());

      Directory directory = Directory(
        "${await FileUtil(SingleAccountPageState.of(context)?.index ?? 0).localPath}/",
      );

      List<FileSystemEntity> list = directory.listSync();

      for (FileSystemEntity file in list) {
        String date = ints.basename(file.path);
        var a = DateTime.tryParse(date);
        var b = DateTime.tryParse(now);

        if (a != null && b != null) {
          if (b.difference(a).inDays > before) {
            if (await file.exists()) {
              await file.delete(recursive: true);
            }
          }
        }
      }
    } catch (e) {
      // 静默处理：日志清理失败不影响应用使用
    }
  }

  Future<void> loadPoet() async {
    try {
      Dio dio = Dio(
        BaseOptions(
          receiveTimeout: Duration(milliseconds: 10000),
          connectTimeout: Duration(milliseconds: 10000),
        ),
      );

      if (!SpUtil.haveKey(spPoetToken)) {
        var tokenResponse = await dio.get("https://v2.jinrishici.com/token");

        if (tokenResponse.statusCode == 200) {
          String? token = tokenResponse.data["data"];
          if (token != null && token.isNotEmpty) {
            SpUtil.putString(spPoetToken, token);
          }
        }
      }

      var response = await dio.get(
        "https://v2.jinrishici.com/one.json",
        options: Options(
          headers: {
            "X-User-Token": SpUtil.getString(spPoetToken, defValue: ""),
          },
        ),
      );
      if (response.statusCode == 200) {
        poetData.clear();
        poetData.addAll(response.data as Map<String, dynamic>);
        desc.value = poetData["data"]?["content"]?.toString() ?? "欢迎使用青龙客户端";
      }
    } catch (e) {
      /* ignore: failure is non-critical */
    }
  }
}

int getDefaultLogExperiedTime() {
  int count = 5;
  if (SpUtil.getInt(spVIP, defValue: typeNormal) == typeVIP) {
    count = 5;
  } else {
    count = 30;
  }
  return count;
}
