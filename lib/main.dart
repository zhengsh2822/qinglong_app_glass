import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:qinglong_app/agent/agent_mcp_server.dart';
import 'package:local_auth/local_auth.dart';
import 'package:logger/logger.dart';
import 'package:qinglong_app/base/ui/keyboard_dismiss_observer.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/loading_widget.dart';
import 'package:qinglong_app/base/ui/lazy_indexed_stack.dart';
import 'package:qinglong_app/base/ui/prism_liquid_dock.dart';
import 'package:qinglong_app/base/ui/container_page_route.dart';
import 'package:qinglong_app/base/ui/version_prompt_guard.dart';
import 'package:qinglong_app/base/ui/page_tap_origin.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/ql_debug_log.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/services/wallpaper_service.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';
import 'package:local_auth_android/local_auth_android.dart';

final getIt = GetIt.instance;
var navigatorState = GlobalKey<NavigatorState>();

/// 主题切换圆形扩散的根快照边界：包含根部 [WallpaperBackground] 与导航器，
/// 快照自带不透明壁纸底、且边界内卡片 BackdropFilter 能采到边界内壁纸（demo 真机验证定型）。
final GlobalKey rootThemeCaptureKey = GlobalKey();

/// 根导航器的 key：根部壁纸层随外观增减时，导航器元素靠它保留、不重建
const Key _rootNavigatorKey = ValueKey<String>('root-navigator');
bool openAuth = false;
var logger = Logger();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 调试日志（debug 构建）：错误钩子 + 文件通道（设备 logcat 被 MIUI 禁用）
  QlDebugLog.init();
  // 底部导航与卡片均已使用 prism_ui 液态玻璃，旧 liquid_glass_easy shader 预加载已移除。
  await SpUtil.getInstance();
  // 首次启动的外观迁移（ADR-0004 / 0007）：从壁纸版升上来且外观值还是旧值时，
  // 改写成壁纸模式并写回；其余情况不动
  migrateAppearanceOnLaunch();
  // 启动瞬间的外观值：同步到全局外观镜像，并决定壁纸服务要不要在 runApp 之前就绪。
  // 壁纸服务多一次存储读取，非壁纸外观不在冷启动路径上等它（切到壁纸模式时再初始化）
  final int startupAppearance = initialThemeMode();
  appearanceMode.value = startupAppearance;
  if (startupAppearance == modeWallpaper) {
    await WallpaperService.instance.ensureInitialized();
  }
  getIt.registerSingleton<MultiAccountUserInfoViewModel>(
    MultiAccountUserInfoViewModel(),
  );
  MultiAccountUserInfoViewModel.payedVIP(typeSVIP);
  getIt.get<MultiAccountUserInfoViewModel>().initVipState();
  openAuth = SpUtil.getBool(spOpenAuth, defValue: false);
  // AI 助手本地 MCP Server 恢复监听（HttpServer 不跨进程存活，开关持久化；
  // 不恢复会出现「显示已启用、端口没开」）
  unawaited(AgentMCPServer.restore());
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // 安卓小白条 + 状态栏沉浸（通用 edgeToEdge 方案，澎湃OS 亦兼容）：两个包都启用，两栏透明。
  // 图标明暗先按启动瞬间的外观值设一次，主题层建好后每次切换外观由 ThemeViewModel 再设
  if (Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  SystemChrome.setSystemUIOverlayStyle(
    systemUiOverlayStyleFor(startupAppearance),
  );
  runApp(ProviderScope(overrides: [themeProvider], child: const QlApp()));
  ErrorWidget.builder = (FlutterErrorDetails flutterErrorDetail) {
    debugPrint('ERRORWIDGET: ${flutterErrorDetail.toString()}');
    return Scaffold(
      backgroundColor: Colors.white,
      body: Builder(
        builder: (context) {
          return GestureDetector(
            onDoubleTap: () {
              showConfirmDialog(
                context,
                title: '温馨提示',
                content: '确定要还原App所有配置吗,本次操作不可逆?',
                danger: true,
              ).then((confirmed) {
                if (confirmed != true) return;
                if (!context.mounted) return;
                SpUtil.clear();
                "已完成,请重启App".toast();
                Navigator.of(context).pop();
              });
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 显示异常本体：FlutterErrorDetails.toString() 只会输出
                    // "Instance of 'FlutterErrorDetails'"，用户截图无法定位问题
                    Text(
                      "报错了:${flutterErrorDetail.exceptionAsString()}",
                      maxLines: 6,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      "请尝试右滑退出页面,或者重启App,如果打开App之后就报错,一直无法进入首页正常操作,请双击这段文字,清空所有本地配置数据(不会删除本地备份的数据文件),恢复App原始状态,注意,此操作不可逆",
                      maxLines: 10,
                      style: TextStyle(color: Color(0xffFB5858)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  };
}

class QlApp extends ConsumerStatefulWidget {
  const QlApp({super.key});

  @override
  ConsumerState<QlApp> createState() => QlAppState();
}

class QlAppState extends ConsumerState<QlApp> with WidgetsBindingObserver {
  double textScaleFactor = 1;
  FontWeight textFontWeight = FontWeight.w400;
  @override
  void initState() {
    textScaleFactor = SpUtil.getDouble(spTextScaleFactor, defValue: 1.0);
    textFontWeight = _readFontWeight();
    super.initState();
    if (Platform.isAndroid) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        fetchAll();
      });
    }
  }

  void fetchAll() {
    // 不再强制 FlutterDisplayMode.setHighRefreshRate() 锁死 120Hz：
    // 交由 HyperOS / 系统刷新率策略按内容自动调度 60/120Hz（滑动/触控提频、静止回落），
    // 配合去除窗口 preferredDisplayModeId 强制覆盖，降低非 LTPO 面板与渲染管线的固定高刷功耗。
    _preheatFonts();
    if (mounted) setState(() {});
  }

  /// 预热字体字形缓存，避免滑动时首次遇到新字符导致微卡
  /// MiSans 每个字重 8MB，包含大量 CJK 字形，首次光栅化会有延迟
  void _preheatFonts() {
    // 包含常用汉字、数字、字母、标点，覆盖大多数 UI 文本
    const preloadText =
        '青龙面板任务脚本订阅依赖环境变量配置系统设置登录账号密码通知推送备份恢复关于仪表盘京东助手悬浮时间扫描字体大小文件排序修改历史记录运行停止启用禁用删除编辑搜索确认取消返回保存0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
    SchedulerBinding.instance.addPostFrameCallback((_) {
      for (final weight in [
        FontWeight.w400,
        FontWeight.w500,
        FontWeight.w600,
      ]) {
        final painter = TextPainter(
          text: TextSpan(
            text: preloadText,
            style: TextStyle(
              fontFamily: 'MiSans',
              fontWeight: weight,
              fontSize: 14,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        );
        painter.layout();
        painter.dispose();
      }
    });
  }

  void updateTextScaleFactor(double target) {
    debugPrint(
      '[字体排查] updateTextScaleFactor called, target=$target, current=$textScaleFactor',
    );
    if (textScaleFactor == target) return;
    textScaleFactor = target;
    SpUtil.putDouble(spTextScaleFactor, textScaleFactor);
    debugPrint(
      '[字体排查] saved spTextScaleFactor=$textScaleFactor, calling setState',
    );
    setState(() {});
  }

  /// 读取全局字体粗细（SP 存 400/500/600/700，默认 w400）
  FontWeight _readFontWeight() {
    final int w = SpUtil.getInt(spTextFontWeight, defValue: 400);
    return switch (w) {
      500 => FontWeight.w500,
      600 => FontWeight.w600,
      700 => FontWeight.w700,
      _ => FontWeight.w400,
    };
  }

  /// 更新全局字体粗细（保存到 SP 并重建）
  void updateTextFontWeight(int weight) {
    if (textFontWeight.value == weight) return;
    textFontWeight = FontWeight(weight);
    SpUtil.putInt(spTextFontWeight, textFontWeight.value);
    ref.read(textWeightProvider.notifier).state = weight;
    setState(() {});
  }

  /// 配置导入后免重启热更新字号缩放与全局字重（不写回 SP，直接读已恢复的 SP 值）
  void reloadTypographyFromSp() {
    textScaleFactor = SpUtil.getDouble(spTextScaleFactor, defValue: 1.0);
    textFontWeight = _readFontWeight();
    ref.read(textWeightProvider.notifier).state = textFontWeight.value;
    if (mounted) setState(() {});
  }

  /// 把全局字重应用到 textTheme / AppBar 标题 / TabBar 标签（全局单一基准，四档全跟随）
  ThemeData _withGlobalFontWeight(ThemeData theme, FontWeight fw) {
    final tt = theme.textTheme;
    TextTheme weighted(TextTheme s) => TextTheme(
      displayLarge: s.displayLarge?.copyWith(fontWeight: fw),
      displayMedium: s.displayMedium?.copyWith(fontWeight: fw),
      displaySmall: s.displaySmall?.copyWith(fontWeight: fw),
      headlineLarge: s.headlineLarge?.copyWith(fontWeight: fw),
      headlineMedium: s.headlineMedium?.copyWith(fontWeight: fw),
      headlineSmall: s.headlineSmall?.copyWith(fontWeight: fw),
      titleLarge: s.titleLarge?.copyWith(fontWeight: fw),
      titleMedium: s.titleMedium?.copyWith(fontWeight: fw),
      titleSmall: s.titleSmall?.copyWith(fontWeight: fw),
      bodyLarge: s.bodyLarge?.copyWith(fontWeight: fw),
      bodyMedium: s.bodyMedium?.copyWith(fontWeight: fw),
      bodySmall: s.bodySmall?.copyWith(fontWeight: fw),
      labelLarge: s.labelLarge?.copyWith(fontWeight: fw),
      labelMedium: s.labelMedium?.copyWith(fontWeight: fw),
      labelSmall: s.labelSmall?.copyWith(fontWeight: fw),
    );
    return theme.copyWith(
      textTheme: weighted(tt),
      appBarTheme: theme.appBarTheme.copyWith(
        titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
          fontWeight: fw,
        ),
        toolbarTextStyle: theme.appBarTheme.toolbarTextStyle?.copyWith(
          fontWeight: fw,
        ),
      ),
      tabBarTheme: theme.tabBarTheme.copyWith(
        labelStyle: theme.tabBarTheme.labelStyle?.copyWith(fontWeight: fw),
        unselectedLabelStyle: theme.tabBarTheme.unselectedLabelStyle?.copyWith(
          fontWeight: fw,
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = ref.watch<ThemeViewModel>(themeProvider).currentTheme;
    final theme = _withGlobalFontWeight(baseTheme, textFontWeight);
    // 主题圆形扩散期间：立即应用新主题，避免与扩散遮罩叠加成双重过渡
    final bool themeRevealActive = ref.watch(themeRevealActiveProvider);
    // 根部壁纸层只看「是否壁纸模式」：其余外观变化不重建它
    final bool isWallpaper = ref.watch(
      themeProvider.select((ThemeViewModel t) => t.isWallpaper),
    );
    // 外观令牌作用域：没有 ref 的组件（无状态组件、静态弹层函数）用 context.themeColors 取值。
    // 在这里 watch（builder 闭包里不能 watch），过渡动画期间随 themeProvider 逐帧更新
    final ThemeColors themeColors = ref.watch(themeProvider).themeColor;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "青龙客户端",
      locale: const Locale('zh', 'CN'),
      navigatorKey: navigatorState,
      // 退场键盘错峰：手势返回/pop 开始瞬间即收键盘，键盘动画与退场动画
      // 时间重叠被吸收，避免"键盘未收起就退出"导致掉帧（并行优化 B 方案）
      // ContainerCollapseTracker：记录收回中的容器展开路由，供收回打断
      // 重开时无缝续播（container_page_route.dart）
      navigatorObservers: [
        KeyboardDismissNavigatorObserver(),
        ContainerCollapseTracker(),
        VersionPromptGuard.instance.navigatorObserver,
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (BuildContext context, Widget? child) {
        // 第三方 UI 包仍使用框架 Material，桥接现代 Theme/本地化给它们
        // ignore: deprecated_member_use
        return MaterialUiCompatibilityBridge(
          child: EasyLoading.init(
            builder: (BuildContext context, Widget? child) {
              EasyLoading.instance.indicatorWidget = const LoadingWidget(
                color: Colors.white,
              );
              final mediaQuery = MediaQuery.of(context);
              // 键盘动画期间 viewInsets 逐帧变化会重新执行本 builder。强制把
              // viewInsets 归零后 MediaQueryData 与上一帧恒等，MediaQuery 的
              // updateShouldNotify 返回 false → 子树不随键盘动画 rebuild
              // （不能再用 RepaintBoundary 包整树：会缓存整屏 surface、且可能
              //   切断液态玻璃 BackdropFilter 的采样链，IMP-2026 教训）
              // PageTapScope：根部记录每次点击命中的视觉卡片矩形，
              // ContainerPageRoute 据此做「从卡片展开」的容器转场
              return PageTapScope(
                child: MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: TextScaler.linear(textScaleFactor),
                    viewInsets: mediaQuery.viewInsets == EdgeInsets.zero
                        ? mediaQuery.viewInsets
                        : EdgeInsets.zero,
                  ),
                  child: ScrollConfiguration(
                    behavior: const ScrollPhysicsConfig(),
                    child: AnimatedTheme(
                      data: theme,
                      duration: themeRevealActive
                          ? Duration.zero
                          : const Duration(milliseconds: 600),
                      curve: Curves.easeInOutCubic,
                      // 根部壁纸层：只在壁纸模式下垫在导航器下面（壁纸模式下各页面底色透明，透出它）；
                      // 其它外观不垫，各页面自带底色。导航器带 key，壁纸层增减时导航器元素不重建。
                      // 外层 RepaintBoundary 是主题扩散的根截图边界：只包视觉层，不包住 MediaQuery。
                      child: ThemeColorsScope(
                        colors: themeColors,
                        child: RepaintBoundary(
                          key: rootThemeCaptureKey,
                          // 方案 A prism 底栏背景捕获宿主：同时包住壁纸层与根导航器（含底栏），
                          // 不挂 Theme/IconTheme/DefaultTextStyle，对全树样式零污染。
                          child: PrismLiquidBackdropHost(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (isWallpaper)
                                  const Positioned.fill(
                                    child: WallpaperBackground(),
                                  ),
                                if (child != null)
                                  KeyedSubtree(
                                    key: _rootNavigatorKey,
                                    child: child,
                                  )
                                else
                                  const SizedBox.shrink(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          )(context, child),
        );
      },
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      theme: theme,
      // 扩散遮罩期间 MaterialApp 内部 AnimatedTheme 也必须即时切色，平时保持默认 200ms
      themeAnimationDuration: themeRevealActive
          ? Duration.zero
          : const Duration(milliseconds: 200),
      home: const MultiAccountPage(),
      // home: LoginPage(),
    );
  }
}

class ScrollPhysicsConfig extends ScrollBehavior {
  const ScrollPhysicsConfig();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    switch (getPlatform(context)) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.android:
        return const BouncingScrollPhysics();
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        return const ClampingScrollPhysics();
    }
  }
}

class MultiAccountPage extends ConsumerStatefulWidget {
  const MultiAccountPage({super.key});

  @override
  ConsumerState<MultiAccountPage> createState() => MultiAccountPageState();
}

class MultiAccountPageState extends ConsumerState<MultiAccountPage>
    with WidgetsBindingObserver {
  /// 当前存活的多账号总控实例（供跨 Navigator 推入的切换账号页在祖先查找失败时兜底切换槽位）
  static MultiAccountPageState? _activeInstance;
  static MultiAccountPageState? get activeInstance => _activeInstance;

  int _index = 0;

  /// 当前激活的账号 index（静态，供 Http.exitLogin 判断是否在后台）
  /// 非激活账号页面按需惰性挂载并关闭 TickerMode，网络失败弹窗延迟到切换时
  static int currentAccountIndex = 0;

  List<Widget> list = [];

  /// 槽位组件代数：仅在做账号排序（重排槽位绑定）时自增，通过 ValueKey 让已挂载槽位重建为新账号页面；
  /// 平时切 tab/切账号不变，已挂载槽位照常保活。
  int _slotGeneration = 0;

  get index => _index;

  /// 当前内存中运行的是否为单实例槽位结构（供配置导入免重启时判断单实例开关是否被改）
  bool get isSingleInstanceMode => list.length == 1;

  bool authenticated = false;

  void updateIndex(int index) {
    if (_index == index) return;
    _index = index;
    currentAccountIndex = index;
    setState(() {});

    // 切换到新账号后，检查该账号是否有待处理的登录失败弹窗
    // 场景：IndexedStack 后台账号断网时 exitLogin 延迟弹窗，切换到此账号时触发
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!getIt.isRegistered<Http>(instanceName: index.toString())) return;
      final http = getIt<Http>(instanceName: index.toString());
      if (http.pendingExitLogin) {
        http.pendingExitLogin = false;
        http.exitLogin();
      }
      // 后台期间面板证书校验失败过：切到本账号后再询问是否信任自签证书，
      // 同意后自动重新加载失败的页面（场景：旧版本登录过自签面板，升级后切过去）
      unawaited(http.resolvePendingCertificatePrompt());
    });
  }

  /// 排序保存后免重启立即生效：按新的 `tokenBeans` 顺序重建槽位会话与已挂载槽位页面绑定。
  ///
  /// 只重建「已经挂载过」的槽位组件（ValueKey 变化触发 `SingleAccountPage` 全新 `initState`、
  /// 重新注册新账号的 Provider 与内层 Navigator），未挂载过的槽位继续保持 `LazyIndexedStack` 惰性。
  void reloadSlotsAfterReorder({String? currentToken, String? currentHost}) {
    final int nextActive = applyReorderedSlotBindings(
      currentToken: currentToken,
      currentHost: currentHost,
    );
    _index = nextActive;
    currentAccountIndex = nextActive;
    setState(() => _slotGeneration++);
  }

  /// 纯逻辑：清理旧 `Http` 连接池、按新 `tokenBeans` 顺序重刷轻量会话元数据，并计算当前应停驻的槽位号。
  static int applyReorderedSlotBindings({
    String? currentToken,
    String? currentHost,
  }) {
    for (int i = 0; i < MultiAccountUserInfoViewModel.maxAccount; i++) {
      final String name = i.toString();
      if (getIt.isRegistered<Http>(instanceName: name)) {
        getIt<Http>(instanceName: name).clear();
        getIt.unregister<Http>(instanceName: name);
      }
      if (getIt.isRegistered<UserInfoViewModel>(instanceName: name)) {
        getIt.unregister<UserInfoViewModel>(instanceName: name);
      }
    }
    SingleAccountPageState.ensureLightweightSlotsRegistered();

    final multi = getIt<MultiAccountUserInfoViewModel>();
    int nextActive = currentAccountIndex;
    if (currentToken != null && currentToken.isNotEmpty) {
      for (int i = 0; i < multi.tokenBeans.length; i++) {
        if (multi.tokenBeans[i].token == currentToken &&
            multi.tokenBeans[i].host == currentHost) {
          nextActive = i;
          break;
        }
      }
    }
    return nextActive.clamp(
      0,
      multi.tokenBeans.isEmpty ? 0 : multi.tokenBeans.length - 1,
    );
  }

  @override
  void dispose() {
    if (identical(_activeInstance, this)) _activeInstance = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  static const String actionRunAll = "runAllTask";
  static const String actionEditConfig = "editConfig";
  static String _action = "";

  static String useAction() {
    return _action;
  }

  static void clearAction() {
    _action = "";
  }

  @override
  void initState() {
    super.initState();
    _activeInstance = this;
    currentAccountIndex = 0;
    // 轻量预注册所有已配置账号槽位的会话元数据（不挂载页面、不建 Http、不联网），
    // 保留 LazyIndexedStack 页面惰性挂载优化，避免未访问槽位在切换页/AI 工具里被误判不存在。
    SingleAccountPageState.ensureLightweightSlotsRegistered();
    if (SpUtil.getBool(spSingleInstance, defValue: false)) {
      list = [const RepaintBoundary(child: SingleAccountPage(index: 0))];
    } else {
      list = List<Widget>.generate(MultiAccountUserInfoViewModel.maxAccount, (
        i,
      ) {
        return RepaintBoundary(child: SingleAccountPage(index: i));
      });
    }
    if (!openAuth) {
      authenticated = true;
    }
    WidgetsBinding.instance.addObserver(this);

    var platformDispatcher = WidgetsBinding.instance.platformDispatcher;
    platformDispatcher.onPlatformBrightnessChanged = () {
      ref.read(themeProvider.notifier).changeThemeWithSystemStatus(false);
    };

    initAuth();
  }

  final LocalAuthentication auth = LocalAuthentication();

  void authMe() {
    auth
        .authenticate(
          localizedReason: "请验证你的身份",
          authMessages: [
            const AndroidAuthMessages(
              signInTitle: '请验证你的身份',
              cancelButton: '取消',
            ),
          ],
        )
        .then((value) {
          authenticated = value;
          setState(() {});
        })
        .catchError((Object e) {
          // 生物识别不可用或底层报错（如设备未录入指纹）：直接放行，
          // 避免用户被永久锁在解锁页
          authenticated = true;
          setState(() {});
          "生物识别不可用，已跳过解锁".toast();
        });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        var key = getIt.get<GlobalKey<NavigatorState>>(
          instanceName: _index.toString(),
        );
        if (key.currentState != null && key.currentState!.canPop()) {
          key.currentState!.pop();
        } else {
          SystemNavigator.pop();
        }
      },
      child: !authenticated
          ? authWidget()
          : (list.length == 1
                ? list.first
                : LazyIndexedStack(
                    index: _index,
                    itemCount: list.length,
                    itemBuilder: (context, i) => RepaintBoundary(
                      key: ValueKey<String>(
                        'account_slot_${i}_$_slotGeneration',
                      ),
                      child: SingleAccountPage(index: i),
                    ),
                  )),
    );
  }

  Widget authWidget() {
    return Center(
      child: GestureDetector(
        onTap: () {
          authMe();
        },
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(
            ref.watch(themeProvider).primaryColor,
            BlendMode.srcIn,
          ),
          child: Image.asset(
            faceID ? "assets/images/faceid.png" : "assets/images/figure.png",
            width: 50,
            height: 50,
          ),
        ),
      ),
    );
  }

  bool faceID = false;

  void initAuth() async {
    if (!openAuth) return;
    final isAvailable = await auth.canCheckBiometrics;
    final isDeviceSupported = await auth.isDeviceSupported();
    if (isAvailable && isDeviceSupported) {
      final List<BiometricType> availableBiometrics = await auth
          .getAvailableBiometrics();
      if (availableBiometrics.contains(BiometricType.face)) {
        faceID = true;
      } else {
        faceID = false;
      }
      setState(() {});

      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        authMe();
      });
    } else {
      authenticated = true;
      setState(() {});
    }
  }
}
