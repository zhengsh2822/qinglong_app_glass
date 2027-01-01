import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/base_viewmodel.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/routes.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/spring_depth_page_track.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/slidable_close_notifier.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/module/config/config_page.dart';
import 'package:qinglong_app/module/env/env_page.dart';
import 'package:qinglong_app/module/home/panel_version_history.dart';
import 'package:qinglong_app/module/home/system_bean.dart';
import 'package:qinglong_app/module/others/other_page.dart';
import 'package:qinglong_app/module/others/about_page.dart';
import 'package:qinglong_app/module/task/task_page.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/login_helper.dart';
import 'package:qinglong_app/utils/utils.dart';


import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends ConsumerState<HomePage> with TickerProviderStateMixin {
  // 底部 tab 页面轨道：页面连续位置写入 _navTravel 供 SpringDepthPageTrack 跟随。
  // 改用 prism.NavigationDock 后透镜弹簧在底栏内部，这里用同参数弹簧（kPrismDockTravelSpring）
  // 驱动页面轨道位置，保证点击切页、连点打断与底栏透镜时序一致；外部 provider 改 index 也同步跟随。
  // 惰性初始化：initial 值需读 provider，等首次 build 再建
  ValueNotifier<double>? _navTravel;
  AnimationController? _navTravelController;

  void _animateNavTravelTo(double target) {
    final ValueNotifier<double>? nav = _navTravel;
    if (nav == null) return;
    AnimationController? c = _navTravelController;
    if (c == null) {
      final AnimationController created = AnimationController.unbounded(
        vsync: this,
        value: nav.value,
      );
      created.addListener(() {
        final ValueNotifier<double>? v = _navTravel;
        if (v != null) v.value = created.value;
      });
      _navTravelController = created;
      c = created;
    }
    if (!c.isAnimating && (nav.value - target).abs() < 0.001) {
      nav.value = target;
      return;
    }
    final double velocity = c.isAnimating ? c.velocity.clamp(-40.0, 40.0) : 0.0;
    c.stop();
    c.animateWith(SpringSimulation(kPrismDockTravelSpring, nav.value, target, velocity));
  }

  /// 本账号的 Http：用来挂「面板证书被允许」的回调
  Http? _http;

  @override
  void initState() {
    super.initState();
    _slot = SingleAccountPageState.of(context)?.index ?? 0;
    _slots[_slot] = this;
    SingleAccountPageState.of(context)?.registerICloud();
    SingleAccountPageState.of(context)
        ?.registerHttp(SingleAccountPageState.ofUserInfo(context).host!);
    _http = SingleAccountPageState.ofHttp(context);
    _http?.onSelfSignedTrustGranted = _onSelfSignedTrustGranted;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _ensureSystemBean(notify: true);
      // 冷启动主动提醒新版安装包：延迟 5 秒检测一次 GitHub release，
      // 同一版本只提醒一次（autoRemind 内部记录已提醒，避免每次启动重复打扰）
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) {
          AboutPage.checkGithubUpdate(context, autoRemind: true);
        }
      });
    });
  }

  /// 用户在确认弹窗里允许了面板的自签证书。
  ///
  /// 之前取版本号失败时登记的是兜底版本 2.10.13（会走旧接口），所以先重新取
  /// 版本号，再把停在失败态、或还在用兜底版本加载的主页面重新拉起来。
  Future<void> _onSelfSignedTrustGranted() async {
    if (!mounted) return;
    await _ensureSystemBean(notify: true);
    if (!mounted) return;
    final String name = getProviderName(context);
    final List<BaseViewModel> viewModels = <BaseViewModel>[
      ref.read(SingleAccountPageState.ofTaskProvider(context)(name)),
      ref.read(SingleAccountPageState.ofEnvProvider(context)(name)),
      ref.read(SingleAccountPageState.ofConfigProvider(context)(name)),
    ];
    for (final vm in viewModels) {
      if (vm.currentState == PageState.failed ||
          vm.currentState == PageState.loading) {
        vm.retry(context);
      }
    }
  }

  /// 各账号槽位对应的 HomePageState（按槽位下标）。推入导航栈的页面（脚本
  /// 历史、面板升级等）往上找不到 HomePage 祖先，它们的「重试」经
  /// [SingleAccountPageState.retry] → [refreshSystemBean] 回到这里。
  static final Map<int, HomePageState> _slots = <int, HomePageState>{};

  /// 版本号取失败时的提示。只提示当前账号：后台账号在切过去之前不该被
  /// toast 打扰（切过去后失败页自己会显示原因和「重试」）。
  static const String versionFetchFailedTip = "面板版本号获取失败，连接恢复后点「重试」重新获取";

  /// 本账号所在的槽位下标（initState 时确定）。
  late final int _slot;

  /// 页面「重试」前的入口：该账号的版本号还没自动取到过（启动时取失败，
  /// 暂按历史记录或兜底版本运行）就静默重取一次，取到后本账号后面的请求
  /// 立即按真实版本走；已经取到过则不发请求。
  static Future<void> refreshSystemBean(int slot) async {
    final HomePageState? home = _slots[slot];
    if (home == null || !home.mounted || home._systemBeanAutoFetched) return;
    await home._ensureSystemBean(notify: false);
  }

  /// 该账号当前登记的版本号是不是面板自动取到的（false = 取失败后按记录/
  /// 兜底值或用户手填的版本运行）。
  bool get _systemBeanAutoFetched {
    final String name = _slot.toString();
    if (!getIt.isRegistered<SystemBean>(instanceName: name)) return false;
    return getIt<SystemBean>(instanceName: name).fromAutoGet ?? false;
  }

  /// 同一时刻只发一个取版本号的请求，后到的（如重试时的静默刷新）等同一个结果。
  Future<void>? _systemBeanRequest;

  Future<void> _ensureSystemBean({required bool notify}) {
    return _systemBeanRequest ??= _getSystemBean(notify: notify)
        .whenComplete(() => _systemBeanRequest = null);
  }

  bool getSystemBeanSuccess = false;

  void updateSystemBean() {
    setState(() {
      getSystemBeanSuccess = true;
    });
  }

  GlobalKey<TaskPageState> taskKey = GlobalKey();
  GlobalKey<EnvPageState> envKey = GlobalKey();
  GlobalKey<ConfigPageState> configKey = GlobalKey();
  GlobalKey<OtherPageState> meKey = GlobalKey();

  /// 底部导航双击回顶判定：记录上次点击的 tab 与时间
  int _lastNavTapIndex = -1;
  DateTime _lastNavTapAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 双击同一 tab（500ms 内第二次点击当前 tab）时回到该页顶部；
  /// 单击当前 tab 保持无动作，切换 tab 正常切页。
  void _onNavTapRepeated(int index) {
    final now = DateTime.now();
    final isDoubleTap =
        index == _lastNavTapIndex &&
        now.difference(_lastNavTapAt) < const Duration(milliseconds: 500);
    _lastNavTapIndex = index;
    _lastNavTapAt = now;
    if (!isDoubleTap) return;
    switch (index) {
      case 0:
        taskKey.currentState?.move2Top();
        break;
      case 1:
        envKey.currentState?.move2Top();
        break;
      case 2:
        configKey.currentState?.move2Top();
        break;
      case 3:
        meKey.currentState?.move2Top();
        break;
    }
  }

  /// 双击顶部状态栏区域：让当前激活 tab 页面回到顶部
  void _onStatusBarDoubleTap(int homeIndex) {
    switch (homeIndex) {
      case 0:
        taskKey.currentState?.move2Top();
        break;
      case 1:
        envKey.currentState?.move2Top();
        break;
      case 2:
        configKey.currentState?.move2Top();
        break;
      case 3:
        meKey.currentState?.move2Top();
        break;
    }
  }

  /// 取面板版本号并登记为该账号的 SystemBean，登记完放行首页加载。
  ///
  /// [notify] 为 true（启动、允许自签证书后）时，取失败会提示当前账号的
  /// 用户；页面「重试」前的静默刷新传 false——失败页自己会显示原因。
  /// 取到的版本号会写进本地记录；取失败时按该面板的记录（没有则兜底
  /// 2.10.13）运行，但不把兜底值写成记录，重试时再取。
  Future<void> _getSystemBean({required bool notify}) async {
    var bean = await SingleAccountPageState.ofApi(context).system();
    if (!mounted) return;

    final String? host = SingleAccountPageState.ofUserInfo(context).host;
    final String fetched = bean.success
        ? (bean.bean?.version ?? "").trim()
        : "";
    final bool certRejected = bean.code == Http.codeCertificateRejected;
    final bool canNotify = notify && !certRejected && _isCurrentAccount;

    if (fetched.isNotEmpty) {
      PanelVersionHistory.record(host, fetched);
      _registerSystemBean(fetched, autoGet: true);
      return;
    }

    final String? recorded = PanelVersionHistory.lookup(host);
    if (recorded != null) {
      _registerSystemBean(recorded, autoGet: false);
      // 面板连得上、只是没报版本号（旧版面板）：按记录运行就行，重试也不会有
      // 变化，不提示；只有请求本身失败才提示去点「重试」
      if (canNotify && !bean.success) versionFetchFailedTip.toast();
      return;
    }

    if (!bean.success || certRejected || !notify) {
      // 没有任何记录：先按兜底版本运行。不把兜底值写进记录——它不是面板的
      // 真实版本，写进去之后设置页会把它显示成「上次用的版本」。
      // 证书校验失败时真正的版本号要等用户允许自签证书后才取得到（见
      // _onSelfSignedTrustGranted），证书提示已经说明原因，这里不再叠一条。
      if (canNotify) versionFetchFailedTip.toast();
      _registerSystemBean(PanelVersionHistory.fallbackVersion, autoGet: false);
      return;
    }

    // 面板连得上但没返回版本号（旧版面板）：让用户手动填一次
    if (_isCurrentAccount) "获取版本号失败，请手动配置".toast();
    // 取消 = 使用默认版本 2.10.13（与原弹窗行为一致）
    final String? input = await showInputDialog(
      context,
      title: "请输入版本号:",
      hintText: "请输入版本号",
      autofocus: false,
    );
    if (!mounted) return;
    final String version = input?.trim() ?? "";
    if (version.isEmpty) {
      "已默认为2.10.13版本".toast();
      // 用户明确选了默认版本：记下来，下次启动不再询问
      PanelVersionHistory.record(host, PanelVersionHistory.fallbackVersion);
      _registerSystemBean(PanelVersionHistory.fallbackVersion, autoGet: false);
      return;
    }
    PanelVersionHistory.record(host, version);
    _registerSystemBean(version, autoGet: false);
  }

  /// 本账号是否就是用户正在看的那个（IndexedStack 里其余账号在后台）。
  bool get _isCurrentAccount =>
      MultiAccountPageState.currentAccountIndex == _slot;

  void _registerSystemBean(String version, {required bool autoGet}) {
    SingleAccountPageState.of(context)?.registerSystemBean(version, autoGet);
    updateSystemBean();
  }

  @override
  void dispose() {
    // 只摘掉自己挂的回调：Http 可能已被新注册的实例替换
    final Http? http = _http;
    if (http != null &&
        http.onSelfSignedTrustGranted == _onSelfSignedTrustGranted) {
      http.onSelfSignedTrustGranted = null;
    }
    _navTravelController?.dispose();
    _navTravel?.dispose();
    if (identical(_slots[_slot], this)) _slots.remove(_slot);
    MultiAccountPageState.clearAction();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int homeIndex = ref.watch<int>(
      SingleAccountPageState.ofHomeIndexProvider(context)(
        getProviderName(context),
      ),
    );
    // 惰性创建 travel 值（首次 build 时 provider 才可读）；监听 provider 索引变化驱动页面轨道弹簧，
    // 覆盖底栏点击切页与其它入口（如任务页内部跳转）修改 homeIndex 的全部场景。
    _navTravel ??= ValueNotifier<double>(homeIndex.toDouble());
    ref.listen<int>(
      SingleAccountPageState.ofHomeIndexProvider(context)(getProviderName(context)),
      (int? previous, int next) => _animateNavTravelTo(next.toDouble()),
    );
    // 首页是内层 Navigator 唯一路由（外层 MultiAccountPage 的 PopScope 负责系统返回键）：
    // 禁止本路由被 maybePop/系统返回语义单独 pop，否则内层栈变空只剩根层壁纸纯背景。
    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            RepaintBoundary(
              child: Scaffold(
                extendBody: true,
                // 弹簧景深整页切换（B 方案，demos/nav_tab_spring_demo 验收效果）：
                // 页面位移跟随底部胶囊 travel 弹簧（同一物理，滑块与页面像素级同步）
                //
                // 页面保活：轨道惰性挂载后常驻（滚动位置不丢）
                //
                // 功耗优化：轨道内非当前页 TickerMode 自动关闭，
                // 静止时零动画重绘
                body: SpringDepthPageTrack(
                  position: _navTravel!,
                  current: homeIndex,
                  children: [
                    TaskPage(key: taskKey, loading: !getSystemBeanSuccess),
                    EnvPage(key: envKey),
                    ConfigPage(key: configKey),
                    OtherPage(key: meKey),
                  ],
                ),
              ),
            ),
            // 方案 A 液态玻璃底栏：100% 原生 prism.NavigationDock + 项目原版 outlined 字形
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildPrismLiquidNav(context, homeIndex),
            ),
            // 安卓双击状态栏区域回到顶部：
            // 沉浸式 edgeToEdge 下内容延伸到状态栏后方，此处放状态栏高度的
            // 透明双击层，双击即让当前激活 tab 页面回到顶部（仅拦截双击，
            // 高程位于最上层；单击不响应，不影响 AppBar 内按钮）。
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.of(context).padding.top,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: () => _onStatusBarDoubleTap(homeIndex),
                child: const SizedBox(width: double.infinity),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 方案 A 液态玻璃底部导航（100% 原生 `prism.NavigationDock`，图标为项目原版 outlined 精确字形）。
  ///
  /// 保留原有交互与业务语义：
  /// - 点击切换 tab：关闭已展开 Slidable 卡片、重置双击回顶记录并更新 homeIndex；
  /// - 点击当前已选 tab / 500ms 双击当前 tab：`_onNavTapRepeated`（双击回顶）；
  /// - 账号切换统一走页面顶部标题入口，底栏长按「我的」不再弹出账号切换窗（按用户要求移除）；
  /// - 全局毛玻璃开关 `blurEffectProvider`：关闭时底栏走非玻璃实色回退，不建立背景采样；
  /// - 标签颜色沿用未选 `plainText()` / 选中主色青，字重跟随全局 `textWeightProvider`。
  Widget _buildPrismLiquidNav(BuildContext context, int homeIndex) {
    final theme = ref.watch(themeProvider);
    final ThemeColors navColors = theme.themeColor;
    final Color activeColor = theme.primaryColor;
    final Color inactiveColor = navColors.plainText();
    final bool blurEnabled = ref.watch(blurEffectProvider);
    final bool dark = theme.themeMode == modeDark || theme.usesCyberPalette;

    return PrismLiquidDock(
      selectedIndex: homeIndex,
      selectedColor: activeColor,
      unselectedColor: inactiveColor,
      dark: dark,
      blurEnabled: blurEnabled,
      wallpaper: wallpaperMode,
      labelFontWeight: FontWeight(ref.watch(textWeightProvider)),
      onReselected: _onNavTapRepeated,
      onSelected: (int index) {
        final int currentIdx = ref.read<int>(
          SingleAccountPageState.ofHomeIndexProvider(context)(getProviderName(context)),
        );
        if (currentIdx == index) {
          _onNavTapRepeated(index);
          return;
        }
        // 切换 tab：重置双击记录，双击语义只针对"连续两次点击当前 tab"
        _lastNavTapIndex = -1;
        _lastNavTapAt = DateTime.fromMillisecondsSinceEpoch(0);
        // 切换 tab 时关闭所有打开的 Slidable 卡片
        SlidableCloseNotifier.notify();
        ref
            .read(
              SingleAccountPageState.ofHomeIndexProvider(context)(getProviderName(context)).notifier,
            )
            .state = index;
      },
    );
  }

  /// 两步验证（壁纸模式）：壁纸版写法，公共 showInputDialog + mounted 守卫
  Future<void> _twoFactInputDialog(LoginHelper helper) async {
    final String? code = await showInputDialog(
      context,
      title: "两步验证",
      hintText: "请输入code",
      keyboardType: TextInputType.number,
    );
    if (code == null || !mounted) return;
    final int response = await helper.loginTwice(context, code);
    if (!mounted) return;
    dealLoginResponse(helper, response);
  }

  /// 两步验证：壁纸模式走公共 showInputDialog（壁纸版写法）；其它外观保留主题版的
  /// CupertinoAlertDialog——它的输入框带可复制菜单，两版的 showInputDialog 都没有，
  /// 换掉会丢功能（票 01 疑点）。两边都带 mounted 守卫。
  void twoFact(LoginHelper helper) {
    if (wallpaperMode) {
      _twoFactInputDialog(helper);
      return;
    }
    String twoFact = "";
    showCupertinoDialog(
      useRootNavigator: false,
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text("两步验证"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: TextField(
                contextMenuBuilder: copyableEditableTextMenu,
                onChanged: (value) {
                  twoFact = value;
                },
                maxLines: 1,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.fromLTRB(0, 5, 0, 5),
                  hintText: "请输入code",
                ),
                autofocus: true,
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text("取消", style: TextStyle(color: Color(0xff999999))),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          CupertinoDialogAction(
            child: Text(
              "确定",
              style: TextStyle(color: ref.watch(themeProvider).primaryColor),
            ),
            onPressed: () async {
              if (!mounted) return;
              Navigator.of(context).pop(true);
              var response = await helper.loginTwice(context, twoFact);
              if (!mounted) return;
              dealLoginResponse(helper, response);
            },
          ),
        ],
      ),
    ).then((value) {});
  }

  void dealLoginResponse(LoginHelper hepler, int response) {
    if (response == LoginHelper.success) {
      Navigator.of(context).pushReplacementNamed(Routes.routeHomePage);
    } else if (response == LoginHelper.failed) {
      EasyLoading.showError("登录失败，请检查账号");
    } else {
      twoFact(hepler);
    }
  }
}
