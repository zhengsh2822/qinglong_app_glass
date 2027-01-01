import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/http/url.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';
import 'package:qinglong_app/base/ui/card_transition_source.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/account_page_transition.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/optimized_frosted_glass.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/ui/prism_liquid_card.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/base/ui/shared_page_entrance.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

import '../../main.dart';
import '../login/login_page.dart';

class ChangeAccountPage extends ConsumerStatefulWidget {
  /// 共享容器转场传入的路由动画；为 null 时走普通二级页形态、不做分段入场
  /// （经典右侧滑入走 `appPageRoute` 时传入的就是 null，非经典容器展开传入路由动画）。
  /// 非空时页面不再自绘背景，背景由转场容器提供。
  final Animation<double>? animation;

  const ChangeAccountPage({super.key, this.animation});

  @override
  ConsumerState<ChangeAccountPage> createState() => _ChangeAccountPageState();
}

class _ChangeAccountPageState extends ConsumerState<ChangeAccountPage> {
  /// 添加账号卡片（共享转场源）
  final GlobalKey _addAccountKey = GlobalKey();
  bool _addAccountOpening = false;

  @override
  void initState() {
    super.initState();

    FocusManager.instance.primaryFocus?.unfocus();

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      if (MultiAccountUserInfoViewModel.maxAccount == 1 &&
          SpUtil.getInt(spVIP, defValue: typeNormal) != typeNormal) {
        "请杀掉App重新进入,即可启用多账号切换功能".toast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = getIt<MultiAccountUserInfoViewModel>();
    // 有效账号槽位以本地持久化 tokenBeans 的 host 非空为准（不依赖槽位页面是否被 LazyIndexedStack 挂载）。
    // 注意：tokenBeans 是按"槽位下标"定位的，删除后槽位会留空，
    // 所以列表展示 index 与槽位 index 必须分开，避免串位。
    final List<int> usedSlots = [];
    for (int i = 0; i < viewModel.tokenBeans.length; i++) {
      if ((viewModel.tokenBeans[i].host ?? "").isEmpty) continue;
      usedSlots.add(i);
    }
    // 第一个空闲槽位 → 唯一的"添加账号"入口；槽位满了就不显示（避免出现两个添加按钮）
    int? freeSlot;
    for (int i = 0; i < MultiAccountUserInfoViewModel.maxAccount; i++) {
      if (!usedSlots.contains(i)) {
        freeSlot = i;
        break;
      }
    }
    final int itemCount = usedSlots.length + (freeSlot == null ? 0 : 1);
    final Animation<double>? entrance = widget.animation;

    /// 共享转场时按区间做透明度 + 轻微位移的错峰入场；
    /// 普通入口（animation 为空）保持原样，不额外包裹。
    Widget stagger(
      Widget child, {
      required double start,
      required double end,
      double offsetY = 0,
    }) {
      if (entrance == null) return child;
      return _AccountPageStagger(
        animation: entrance,
        start: start,
        end: end,
        offsetY: offsetY,
        child: child,
      );
    }

    final Widget scaffold = Scaffold(
      // 页面底色：壁纸模式恒透明（背景由壁纸层提供）；共享容器转场自带整页底色时也透明
      backgroundColor: entrance != null
          ? Colors.transparent
          : ref.watch(themeProvider).themeColor.pageBgWallpaperClear(),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // 系统栏图标明暗：旧深色值 / 赛博 / 壁纸模式用浅色图标
        value:
            (ref.watch(themeProvider).themeMode == modeDark ||
                ref.watch(themeProvider).usesCyberPalette)
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: SingleChildScrollView(
          child: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: stagger(
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).pop();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: kToolbarHeight,
                        ),
                        child: Icon(
                          CupertinoIcons.clear_thick,
                          size: 24,
                          color: ref
                              .watch(themeProvider)
                              .themeColor
                              .accentOrNull(),
                        ),
                      ),
                    ),
                    start: 0.40,
                    end: 0.68,
                    offsetY: 8,
                  ),
                ),
                const SizedBox(height: 10),
                stagger(
                  Text(
                    "轻触账号以切换身份使用",
                    style: TextStyle(
                      color: ref
                          .watch(themeProvider)
                          .themeColor
                          .mutedDescText(),
                      fontSize: 13,
                    ),
                  ),
                  start: 0.45,
                  end: 0.73,
                  offsetY: 10,
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 30),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      Widget item;
                      if (index >= usedSlots.length) {
                        item = addAccount(context, freeSlot!);
                      } else {
                        final int slot = usedSlots[index];
                        final userInfo =
                            getIt.isRegistered<UserInfoViewModel>(
                              instanceName: slot.toString(),
                            )
                            ? getIt<UserInfoViewModel>(
                                instanceName: slot.toString(),
                              )
                            : SingleAccountPageState.buildUserInfoFromStorage(
                                slot,
                              );
                        item = GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final navState = context
                                .findAncestorStateOfType<
                                  MultiAccountPageState
                                >();
                            _popAndSwitchSlot(navState, slot);
                          },
                          child: _buildAccountCard(userInfo, slot),
                        );
                      }
                      return stagger(
                        item,
                        start: 0.50 + index * 0.05,
                        end: 0.78 + index * 0.05,
                        offsetY: 16,
                      );
                    },
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemCount: itemCount,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // 共享容器转场自带整页底色，不能再叠加 CyberBackground；
    // 其它入口（animation 为空）保持原赛博背景。
    if (entrance == null) {
      return AppPage(child: scaffold);
    }
    return scaffold;
  }

  /// 先退出切换账号页，等本路由退出动画播完（dismissed）后再切底层账号槽位。
  ///
  /// 不再写死 480ms：容器展开是 480ms、经典右侧滑入是 400ms，按路由实际反向动画完成时刻切层，
  /// 既不拖慢经典滑入，也不会在收回途中光栅化新账号层挤占动画。若 pop 被外部打断（未到 dismissed），
  /// 1200ms 兜底超时仍保证本次点击的账号切换生效且只执行一次。
  void _popAndSwitchSlot(MultiAccountPageState? navState, int slot) {
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    final Animation<double>? anim = route?.animation;
    bool switched = false;

    void switchOnce() {
      if (switched) return;
      switched = true;
      // 祖先链找不到时（例如跨层导航器推入），用 MultiAccountPageState 存活实例兜底，保证切换一定生效
      final MultiAccountPageState? target =
          (navState != null && navState.mounted)
          ? navState
          : MultiAccountPageState.activeInstance;
      if (target != null && target.mounted) {
        target.updateIndex(slot);
      }
    }

    void onStatus(AnimationStatus status) {
      if (status == AnimationStatus.dismissed) switchOnce();
    }

    Navigator.of(context).pop();
    if (anim == null || anim.status == AnimationStatus.dismissed) {
      switchOnce();
      return;
    }
    anim.addStatusListener(onStatus);
    Future<void>.delayed(const Duration(milliseconds: 1200), switchOnce);
  }

  /// 构建账号卡片（赛博/非赛博统一布局，仅颜色不同）
  Widget _buildAccountCard(UserInfoViewModel userInfo, int index) {
    final child = _buildCell(userInfo, index);

    if (userInfo.host == null || userInfo.host!.isEmpty) {
      return child;
    }

    // 卡片内容：透明 Material + InkWell 圆角 18（各外观共用）
    final Widget cardContent = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: child,
    );

    return SwipeGlassCard(
      slidableKey: ValueKey(userInfo.host),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      // 非壁纸外观（主题版这页的写法）：整张卡片一起滑走，按钮露在卡片外；
      // 浅色的删除按钮只显示图标，圆角 12、上下留白 6
      themeStyle: ThemeSwipeStyle.cardSlides,
      endExtentRatio: 0.22,
      normalButtonRadius: 12,
      normalButtonInnerGap: 6,
      endActions: [
        SwipeActionSpec(
          label: '删除',
          icon: CupertinoIcons.delete,
          color: const Color(0xFFFF3D5C),
          normalColor: const Color(0xffEA4D3E),
          showNormalLabel: false,
          onTap: () => _confirmDelete(userInfo, index),
        ),
      ],
      child: cardContent,
    );
  }

  /// 确认删除（统一弹窗）
  void _confirmDelete(UserInfoViewModel model, int index) {
    if (model.token != null && model.token!.isNotEmpty) {
      "请先退出登录，再删除".toast();
      return;
    }
    showConfirmDialog(
      context,
      title: '温馨提示',
      content: '确定删除吗?',
      danger: true,
    ).then((confirmed) {
      if (confirmed == true) {
        final viewModel = getIt<MultiAccountUserInfoViewModel>();
        // 仅当没有其它槽位使用同一 host 时才清理历史记录：
        // 否则会连带删掉同 host 的其它账号历史（本次实机复现：两个槽位同 host）
        final bool sharedByOtherSlot = viewModel.tokenBeans.asMap().entries.any(
          (e) => e.key != index && e.value.host == model.host,
        );
        if (!sharedByOtherSlot) {
          viewModel.removeHistoryAccount(model.host);
        }
        // 槽位单例若未挂载（LazyIndexedStack 未实例化），直接清理本地 tokenBeans 持久化槽位；
        // 已注册单例则走 clearCurrentInfo 同时重置内存与 Http 连接池。
        if (getIt.isRegistered<UserInfoViewModel>(
          instanceName: index.toString(),
        )) {
          getIt<UserInfoViewModel>(instanceName: index.toString())
              .clearCurrentInfo(index);
        } else {
          viewModel.removeTokenBean(index);
          if (getIt.isRegistered<Url>(instanceName: index.toString())) {
            getIt.unregister<Url>(instanceName: index.toString());
          }
        }
        setState(() {});
      }
    });
  }

  /// 账号单元格内容（赛博/非赛博统一布局：host + alias + 状态指示器）
  Widget _buildCell(UserInfoViewModel model, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  model.host ?? "",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: ref
                        .watch(themeProvider)
                        .themeColor
                        .wallpaperFontFamily(),
                    color: ref.watch(themeProvider).themeColor.adaptiveTitle(),
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  model.alias ?? "",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ref.watch(themeProvider).themeColor.adaptiveDesc(),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildStatus(model),
        ],
      ),
    );
  }

  /// 状态指示器（赛博/非赛博统一：圆点 + 文本）
  Widget _buildStatus(UserInfoViewModel model) {
    final bool loggedIn = model.token != null && model.token!.isNotEmpty;
    final Color color = loggedIn
        ? (ref.watch(themeProvider).themeColor.successAccentColor())
        : (ref.watch(themeProvider).themeColor.dangerSoftColor());
    final String text = loggedIn ? "已登录" : "未登录";
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: ref.watch(themeProvider).themeColor.glowShadow(color),
          ),
        ),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }

  /// 添加账号：从卡片共享展开到登录页（统一跟随「经典页面转场」开关：
  /// 经典开右侧滑入登录页，经典关保留共享容器展开；同导航器，返回时收回卡片）
  void _openAddAccountPage(int index, Color accentColor) {
    final RenderBox? box =
        _addAccountKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      // 兜底：保持原业务行为（直接切到空槽位并收起切换账号页）
      context.findAncestorStateOfType<MultiAccountPageState>()?.updateIndex(
        index,
      );
      Navigator.of(context).pop();
      return;
    }

    final Rect rect = box.localToGlobal(Offset.zero) & box.size;
    const double sigma = kFixedGlassBlurSigma;

    HapticFeedback.lightImpact();
    pushAccountFlowRoute(
      context: context,
      sourceRect: rect,
      sourceChild: _buildAddAccountContent(accentColor),
      followAppearance: true,
      sourceBlurSigma: sigma,
      sourceHighlightOpacity: 0,
      sourceBorderColor: const Color(0xFF00F0FF),
      pageBuilder: (context, animation) => AccountIndexScope(
        index: index,
        child: animation == null
            ? LoginPage(fromAddNewAccount: true, targetAccountIndex: index)
            : SharedPageEntrance(
                animation: animation,
                child: LoginPage(
                  fromAddNewAccount: true,
                  targetAccountIndex: index,
                ),
              ),
      ),
      onContainerStart: () {
        if (mounted) setState(() => _addAccountOpening = true);
      },
      onContainerEnd: () {
        if (mounted) setState(() => _addAccountOpening = false);
      },
    );
  }

  /// 添加账号按钮（各外观统一布局）
  ///
  /// 壁纸模式（if (wallpaperMode) 内）：从卡片共享展开到登录页，展开期间隐藏源卡。
  ///
  /// 其它外观（其后的代码）：
  /// 结构与列表页 CardTransitionSource 同款（真机验证过的模式）：
  /// 卡片壳（CapsuleGlowCard）保持可见，只隐藏/恢复**卡内内容**；
  /// _addAccountKey 压在内容盒上（不含壳的 margin）——捕获矩形与源内容
  /// 像素级对齐。若 key 包在含 margin 的卡片外层，矩形会比可视卡片
  /// 左偏 16/上偏 6/宽 32，源内容整体错位、收回时与真卡瞬间同屏重叠
  /// （曾出现的「文案图标重复错位」根因）。
  Widget addAccount(BuildContext context, int index) {
    // 壁纸模式：从卡片共享展开到登录页（ContainerTransformRoute，见 _openAddAccountPage），
    // 展开期间隐藏源卡。毛玻璃壳按壁纸版原样手搭（没有 GlassCard 的顶部高光），
    // _addAccountKey 压在不含 margin 的内容盒上，捕获矩形才和源内容像素级对齐。
    if (wallpaperMode) {
      final accentColor = ref.watch(themeProvider).primaryColor;
      return Opacity(
        opacity: _addAccountOpening ? 0 : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openAddAccountPage(index, accentColor),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: KeyedSubtree(
              key: _addAccountKey,
              child: ref.watch(cardGlassEnabledProvider)
                  ? PrismLiquidCardShell(
                      radius: 18,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: _buildAddAccountContent(accentColor),
                      ),
                    )
                  : OptimizedFrostedGlass(
                      sigma: 0,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        decoration: ShapeDecoration(
                          color: Colors.transparent,
                          shape: appCornerBorder(
                            radius: 18,
                            side: BorderSide(color: CyberColors.cardStroke),
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          child: _buildAddAccountContent(accentColor),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    // 提示色统一走 primaryColor（赛博模式下返回 cyan），参与主题切换颜色过渡
    final accentColor = ref.watch(themeProvider).primaryColor;
    // 统一卡片共享展开组件（与五列表页同款，margin 在组件外层防矩形陷阱）：
    // 点击 → 内容隐藏 → 容器从卡片矩形展开登录页（以目标空槽位身份登录），
    // 返回收回无缝还原。AccountIndexScope 让登录链路写入空槽位。
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: CardTransitionSource(
        child: CapsuleGlowCard.continuous(
          isPinned: false,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: _buildAddAccountContent(accentColor),
          ),
        ),
        sourceBuilder: (ctx) => _buildAddAccountContent(accentColor),
        pageBuilder: (context) => AccountIndexScope(
          index: index,
          child: LoginPage(fromAddNewAccount: true, targetAccountIndex: index),
        ),
      ),
    );
  }

  /// 添加账号内容（统一布局：圆形图标 + 文本）
  Widget _buildAddAccountContent(Color accentColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(CupertinoIcons.add, color: accentColor),
          ),
          const SizedBox(width: 15),
          Text("添加账号", style: TextStyle(color: accentColor, fontSize: 15)),
        ],
      ),
    );
  }
}

/// 共享容器转场下的错峰入场：透明度 + 轻微上移。
/// 反向播放时区间自动倒放，元素先退场，容器再收回卡片。
class _AccountPageStagger extends StatelessWidget {
  const _AccountPageStagger({
    required this.animation,
    required this.start,
    required this.end,
    required this.offsetY,
    required this.child,
  });

  final Animation<double> animation;
  final double start;
  final double end;
  final double offsetY;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final double progress = Interval(
          start,
          end,
          curve: Curves.easeOutCubic,
        ).transform(animation.value);
        return Opacity(
          opacity: progress.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - progress)),
            child: child,
          ),
        );
      },
    );
  }
}
