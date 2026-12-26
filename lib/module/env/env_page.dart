import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:qinglong_app/base/base_state_widget.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/glass_segmented_tab.dart';
import 'package:qinglong_app/base/ui/add_select_all_button.dart';
import 'package:qinglong_app/base/ui/animated_edit_mode_overlay.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slide_action.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/elastic_reorder_list.dart';
import 'package:qinglong_app/base/ui/search_cell.dart';
import 'package:qinglong_app/base/ui/card_transition_source.dart';
import 'package:qinglong_app/module/env/env_detail_page.dart';
import 'package:qinglong_app/base/ui/slidable_close_notifier.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/base/ui/sort_nav_button.dart';
import 'package:qinglong_app/base/ui/sort_triangle.dart';
import 'package:qinglong_app/base/ui/spring_depth_page_track.dart';
import 'package:qinglong_app/module/env/add_env_page.dart';
import 'package:qinglong_app/module/env/env_bean.dart';
import 'package:qinglong_app/module/env/env_viewmodel.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/utils.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';

import '../../base/ui/enable_widget.dart';

class EnvPage extends ConsumerStatefulWidget {
  const EnvPage({super.key});

  @override
  EnvPageState createState() => EnvPageState();
}

class EnvPageState extends ConsumerState<EnvPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  // PageView 底部 tab 场景保活：切走不销毁，保留滚动位置与页内状态
  @override
  bool get wantKeepAlive => true;

  String currentState = EnvViewModel.allStr;
  TextEditingController searchText = TextEditingController();
  Timer? _searchDebounce;
  TabController? _tabController;
  final ScrollController _scrollController = ScrollController();

  bool editMode = false;
  Set<String> checkedIds = <String>{};
  bool buttonshow = false;
  GlobalKey<RefreshIndicatorState> refreshKey = GlobalKey();

  /// 顶部导航栏排序三态（对齐网页版）：默认=按创建时间、顺排/逆排
  /// 名称与更新时间两个入口互斥，激活一个另一个回到默认
  SortState _nameSort = SortState.none;
  SortState _timeSort = SortState.none;

  void _onNameSort() {
    setState(() {
      _nameSort = switch (_nameSort) {
        SortState.none => SortState.asc,
        SortState.asc => SortState.desc,
        SortState.desc => SortState.none,
      };
      if (_nameSort != SortState.none) _timeSort = SortState.none;
    });
  }

  void _onTimeSort() {
    setState(() {
      // 时间排序首击=逆排（最新优先），对齐网页版更新时间列默认降序
      _timeSort = switch (_timeSort) {
        SortState.none => SortState.desc,
        SortState.desc => SortState.asc,
        SortState.asc => SortState.none,
      };
      if (_timeSort != SortState.none) _nameSort = SortState.none;
    });
  }

  Future<void> scrollToTop() async {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    );
  }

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

  List<EnvBean> getListByType(int index) {
    var model = ref.read(
      SingleAccountPageState.ofEnvProvider(context)(getProviderName(context))
          .notifier,
    );
    if (index == 0) {
      return model.list;
    } else if (index == 1) {
      return model.enabledList;
    } else if (index == 2) {
      return model.disabledList;
    }
    return model.list;
  }

  @override
  void initState() {
    _tabController = TabController(length: 3, vsync: this);
    _tabController!.addListener(_onInnerTabChanged);
    _tabTravel.value = _tabController!.index.toDouble();

    super.initState();
    searchText.addListener(() {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        setState(() {});
      });
    });
    SlidableCloseNotifier.listenable.addListener(_onSlidableClose);
  }

  int _lastInnerTabIndex = 0;

  /// 顶部分段滑块的连续位置（滑块弹簧是唯一物理源，页面景深轨道跟随）
  final ValueNotifier<double> _tabTravel = ValueNotifier<double>(0);

  void _onInnerTabChanged() {
    // 轨道切换需要立即拿到新目标页（景深豁免/层级/TickerMode），index 一变就 setState；
    // Slidable 关闭走 SlidableCloseNotifier 信号（原 TabBarView 动画中断问题已不存在，
    // 不再用 _slidableResetKey 重建子树的方式，页面滚动位置得以保留）
    if (_tabController!.index != _lastInnerTabIndex) {
      _lastInnerTabIndex = _tabController!.index;
      SlidableCloseNotifier.notify();
      setState(() {});
    }
  }

  void _onSlidableClose() {
    // 关闭滑动后只刷新列表状态，不再通过 key 重建子树
    // （来自壁纸版的修复，两个包都要有：换 key 会让整棵列表子树重建、丢失滚动位置）
    setState(() {});
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController?.removeListener(_onInnerTabChanged);
    SlidableCloseNotifier.listenable.removeListener(_onSlidableClose);
    _editModeOverlay?.dispose();
    searchText.dispose();
    _scrollController.dispose();
    _tabTravel.dispose();
    _tabController?.dispose();
    super.dispose();
  }

  double searchCellHeight = 48;

  SliverAppBar _buildAppBar(WidgetRef ref, EnvViewModel model) {
    return SliverAppBar(
      // 与任务页等顶部 tab 页面一致：搜索框随列表滚动，tab 保持 pinned
      pinned: false,
      floating: false,
      elevation: 0,
      // 不画 AppBar 背景层：搜索胶囊直接悬浮在页面背景上
      forceMaterialTransparency: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      snap: false,
      primary: false,
      toolbarHeight: searchCellHeight,
      flexibleSpace: searchCell(context, ref, model),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // keepAlive 保活（AutomaticKeepAliveClientMixin）
    final _ = ref.watch(themeProvider);
    final bool isCyber = ref.read(themeProvider).usesCyberPalette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: QlAppBar(
          title: (editMode && checkedIds.isNotEmpty)
              ? "当前选中 ${checkedIds.length} 个变量"
              : "环境变量",
          canClick2Vip: !editMode,
          // leadingWidth 容纳 编辑(左16) + 间距17 + 名称按钮，名称右移后内容变宽故加宽防溢出
          leadingWidth: 141,
          backWidget: Builder(
            builder: (context) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoButton(
                    color: Colors.transparent,
                    // 左缘对齐卡片宽度（AppleColors.spaceMd=16）
                    padding: const EdgeInsets.only(left: 16),
                    onPressed: () {
                      checkedIds.clear();
                      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                        if (editMode) {
                          showOverlay(context);
                        } else {
                          removeOverlay();
                        }
                      });
                      editMode = !editMode;
                      // searchText.text = "";
                      setState(() {});
                    },
                    child: Center(
                      child: Text(
                        editMode == true ? "完成" : "编辑",
                        style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context).appBarTheme.iconTheme?.color,
                        ),
                      ),
                    ),
                  ),
                  // 编辑 与 名称 间距 31：360逻辑宽实测 名称→标题 16.3 / 标题→排序 16.5（diff=0.2）
                  // 配合 QlAppBar titleSpacing=4 后标题"环境变量"完整显示（trunc=N，标题居中）
                  const SizedBox(width: 31),
                  // 编辑态名称按钮淡出（占位保留，标题不跳动）
                  AnimatedOpacity(
                    opacity: editMode ? 0 : 1,
                    duration: const Duration(milliseconds: 260),
                    child: IgnorePointer(
                      ignoring: editMode,
                      child: SortNavButton(
                        label: "名称",
                        state: _nameSort,
                        activeColor: sortActiveColor(context),
                        inactiveColor: sortInactiveColor(
                          ref.read(themeProvider).themeMode,
                        ),
                        onTap: _onNameSort,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          actions: [
            // actions 首间距 4：仅控制标题↔排序最小空隙（titleSpacing=4 兜底），对对称性无影响
            const SizedBox(width: 4),
            // 编辑态排序按钮淡出（占位保留，避免标题/加号跳动）
            AnimatedOpacity(
              opacity: editMode ? 0 : 1,
              duration: const Duration(milliseconds: 260),
              child: IgnorePointer(
                ignoring: editMode,
                child: SortNavButton(
                  label: "排序",
                  state: _timeSort,
                  activeColor: sortActiveColor(context),
                  inactiveColor: sortInactiveColor(
                    ref.read(themeProvider).themeMode,
                  ),
                  onTap: _onTimeSort,
                ),
              ),
            ),
            // 排序 ↔ 加号间距 10：与左侧"编辑→名称=31"配对（差 21≈20.8），实测两侧缝隙 16.3/16.5
            const SizedBox(width: 10),
            AddSelectAllNavButton(
              editMode: editMode,
              allChecked:
                  checkedIds.length ==
                  getListByType(_tabController?.index ?? 0)
                      .where((value) => value.matchSearch(searchText.text))
                      .length,
              color:
                  Theme.of(context).appBarTheme.iconTheme?.color ??
                  Colors.black,
              onPressed: () {
                if (editMode) {
                  if (checkedIds.length ==
                      getListByType(_tabController?.index ?? 0)
                          .where((value) => value.matchSearch(searchText.text))
                          .length) {
                    //全不选

                    checkedIds.clear();
                    setState(() {});
                  } else {
                    //全选
                    checkedIds.clear();
                    checkedIds.addAll(
                      getListByType(_tabController?.index ?? 0)
                          .where((value) => value.matchSearch(searchText.text))
                          .map((e) => e.sId ?? "")
                          .toList(),
                    );
                    setState(() {});
                  }
                  return;
                }
                Navigator.of(context)
                    .push(
                      appPageRoute(builder: (context) => const AddEnvPage()),
                    )
                    .then((value) {
                      if (!context.mounted) return;
                      ref
                          .read(
                            SingleAccountPageState.ofEnvProvider(context)(
                              getProviderName(context),
                            ).notifier,
                          )
                          .loadData(context, false);
                    });
              },
            ),
          ],
        ),
        body: BaseStateWidget<EnvViewModel>(
          builder: (ref, model, child) {
            final Widget content = NestedScrollView(
              controller: _scrollController,
              headerSliverBuilder:
                  (BuildContext context, bool innerBoxIsScrolled) {
                    return [
                      _buildAppBar(ref, model),
                      SliverOverlapAbsorber(
                        handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                          context,
                        ),
                        sliver: SliverPersistentHeader(
                          pinned: true,
                          floating: false,
                          delegate: GlassSegmentedTabDelegate(
                            tabs: [
                              EnvViewModel.allStr,
                              EnvViewModel.enabledStr,
                              EnvViewModel.disabledStr,
                            ],
                            tabController: _tabController!,
                            editMode: editMode,
                            travelListenable: _tabTravel,
                          ),
                        ),
                      ),
                    ];
                  },
              body: RefreshIndicator(
                key: refreshKey,
                edgeOffset: 15,
                notificationPredicate: (_) {
                  return true;
                },
                color: Theme.of(context).primaryColor,
                onRefresh: () async {
                  return model.loadData(context, false);
                },
                child: SlidableAutoCloseBehavior(
                  // 弹簧景深轨道（B 方案）：页面跟随顶部滑块弹簧；
                  // Slidable 关闭走 SlidableCloseNotifier，不再用 key 重建子树
                  child: SpringDepthPageTrack(
                    position: _tabTravel,
                    current: _tabController!.index,
                    children: [
                      EnvRecordListView(
                        list: model.list,
                        searchText: searchText.text,
                        editMode: editMode,
                        checked: checkedIds,
                        changed: (id) {
                          if (checkedIds.contains(id)) {
                            checkedIds.remove(id);
                          } else {
                            checkedIds.add(id);
                          }
                          setState(() {});
                        },
                        nameSort: _nameSort,
                        timeSort: _timeSort,
                        // 排序激活时禁用长按拖拽，避免与显示顺序冲突
                        draggable:
                            _nameSort == SortState.none &&
                            _timeSort == SortState.none,
                      ),
                      EnvListView(
                        list: model.enabledList,
                        searchText: searchText.text,
                        editMode: editMode,
                        checked: checkedIds,
                        changed: (id) {
                          if (checkedIds.contains(id)) {
                            checkedIds.remove(id);
                          } else {
                            checkedIds.add(id);
                          }
                          setState(() {});
                        },
                        nameSort: _nameSort,
                        timeSort: _timeSort,
                      ),
                      EnvListView(
                        list: model.disabledList,
                        searchText: searchText.text,
                        editMode: editMode,
                        checked: checkedIds,
                        changed: (id) {
                          if (checkedIds.contains(id)) {
                            checkedIds.remove(id);
                          } else {
                            checkedIds.add(id);
                          }
                          setState(() {});
                        },
                        nameSort: _nameSort,
                        timeSort: _timeSort,
                      ),
                    ],
                  ),
                ),
              ),
            );
            // 两种外观下保持同一棵树（背景层随外观增减），不写
            // `isCyber ? CyberBackground(child: content) : content`：那样每切换一次外观
            // NestedScrollView 就重建一次，全局键保活的列表会拿着已销毁的旧滚动控制器
            return CyberBackground(isCyber: isCyber, child: content);
          },
          model: SingleAccountPageState.ofEnvProvider(context)(
            getProviderName(context),
          ),
          onReady: (viewModel) {
            viewModel.loadData(context);
          },
        ),
      ),
    );
  }

  Widget searchCell(BuildContext context, WidgetRef ref, EnvViewModel model) {
    // 壁纸包：壁纸版写法（Container 自带高度，只留顶部留白）
    if (wallpaperMode) {
      return Container(
        color: Colors.transparent,
        // 只保留顶部留白；底部不设留白，避免与顶部 tab 顶部 padding 拼成宽缝（对齐主题版间距优化）
        padding: const EdgeInsets.only(left: 15, right: 15, top: 10, bottom: 0),
        height: searchCellHeight.toDouble(),
        child: SearchCell(controller: searchText),
      );
    }
    // 主题包：用 SizedBox 强制锁高，与 task_page 一致：搜索框完整 44 高、底部无缝贴合 tab
    return SizedBox(
      height: searchCellHeight.toDouble(),
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.only(left: 15, right: 15, top: 10, bottom: 0),
        child: SearchCell(controller: searchText),
      ),
    );
  }

  AnimatedEditModeOverlay? _editModeOverlay;

  void showOverlay(BuildContext context) {
    // 已存在则继续进场（打断退场），否则创建新 overlay
    if (_editModeOverlay != null) {
      _editModeOverlay!.show();
      return;
    }
    _editModeOverlay = AnimatedEditModeOverlay(
      context: context,
      backgroundColorBuilder: (ref) =>
          ref
              .read(themeProvider)
              .currentTheme
              .bottomNavigationBarTheme
              .backgroundColor
              ?.withValues(alpha: 1) ??
          Theme.of(context).bottomNavigationBarTheme.backgroundColor ??
          Colors.black,
      builder: (BuildContext context) {
        return SizedBox(
          height: kBottomNavigationBarHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              EditModeButton(
                "启用",
                icon: Icons.check_circle_outline_sharp,
                color: CyberColors.neonGreen,
                onTap: () {
                  _executeCode(context, "启用");
                },
              ),
              EditModeButton(
                "禁用",
                icon: Icons.dnd_forwardslash,
                color: CyberColors.cyan,
                onTap: () {
                  _executeCode(context, "禁用");
                },
              ),
              EditModeButton(
                "删除",
                icon: CupertinoIcons.delete,
                color: CyberColors.neonRed,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _executeCode(context, "删除");
                },
              ),
            ],
          ),
        );
      },
    );
    _editModeOverlay!.show();
  }

  void _executeCode(BuildContext context, String s) {
    if (checkedIds.isEmpty) {
      "至少选择1个变量".toast();
      return;
    }

    showConfirmDialog(
      context,
      title: "确认$s",
      content: "确认$s吗",
      danger: s == "删除",
    ).then((confirmed) {
      if (confirmed != true) return;
      editMode = false;
      removeOverlay();
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        if (s == "启用") {
          enableEnv();
        } else if (s == "禁用") {
          disableEnv();
        } else if (s == "删除") {
          deleteEnvs();
        }
      });
      if (mounted) {
        setState(() {});
      }
    });
  }

  void enableEnv() {
    ref
        .read(
          SingleAccountPageState.ofEnvProvider(context)(
            getProviderName(context),
          ).notifier,
        )
        .enableEnv(context, checkedIds.toList(), 1);
  }

  void disableEnv() {
    ref
        .read(
          SingleAccountPageState.ofEnvProvider(context)(
            getProviderName(context),
          ).notifier,
        )
        .enableEnv(context, checkedIds.toList(), 0);
  }

  void deleteEnvs() {
    ref
        .read(
          SingleAccountPageState.ofEnvProvider(context)(
            getProviderName(context),
          ).notifier,
        )
        .delEnvs(context, checkedIds.toList());
  }

  void removeOverlay() {
    _editModeOverlay?.hide();
  }
}

/// 名称字母序比较（大小写不敏感，先按小写再按原串，保证稳定）
int _compareEnvName(EnvBean a, EnvBean b) {
  final an = (a.name ?? '').toLowerCase();
  final bn = (b.name ?? '').toLowerCase();
  final c = an.compareTo(bn);
  return c != 0 ? c : (a.name ?? '').compareTo(b.name ?? '');
}

/// 更新时间毫秒：updatedAt（ISO）优先，timestamp 兜底；不可解析记 0
int _envTimeMs(EnvBean e) {
  final u = e.updatedAt;
  if (u != null && u.isNotEmpty) {
    final t = DateTime.tryParse(u);
    if (t != null) return t.millisecondsSinceEpoch;
  }
  return DateTime.tryParse(e.timestamp ?? '')?.millisecondsSinceEpoch ?? 0;
}

/// 更新时间比较（早→晚）
int _compareEnvTime(EnvBean a, EnvBean b) =>
    _envTimeMs(a).compareTo(_envTimeMs(b));

/// 对已过滤列表应用导航栏排序（默认=保持服务端创建时间顺序，不重排）
void _applyEnvSort(List<EnvBean> list, SortState nameSort, SortState timeSort) {
  if (nameSort == SortState.asc) {
    list.sort(_compareEnvName);
  } else if (nameSort == SortState.desc) {
    list.sort((a, b) => _compareEnvName(b, a));
  } else if (timeSort == SortState.desc) {
    // 最新优先
    list.sort((a, b) => _compareEnvTime(b, a));
  } else if (timeSort == SortState.asc) {
    list.sort(_compareEnvTime);
  }
}

class EnvItemCell extends StatelessWidget {
  final EnvBean bean;
  final int index;
  final WidgetRef ref;
  final bool editMode;
  final bool editMode2;
  final bool checked;
  final ValueChanged<String> checkedCallback;

  const EnvItemCell(
    this.bean,
    this.index,
    this.ref, {
    super.key,
    this.editMode = false,
    this.editMode2 = false,
    required this.checkedCallback,
    required this.checked,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCyber = ref.read(themeProvider).usesCyberPalette;
    final Widget cardContent = InkWell(
      // 非编辑模式由外层 CardTransitionSource 接管点击（内层 onTap
      // 为 null 不参与手势仲裁），编辑模式保留勾选行为
      onTap: editMode ? () => checkedCallback(bean.sId ?? "") : null,
      child: Row(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            child: SizedBox(
              width: editMode ? 40 : 0,
              height: 40,
              child: Visibility(
                visible: editMode,
                child: GestureDetector(
                  child: Icon(
                    checked
                        ? CupertinoIcons.checkmark_alt_circle
                        : CupertinoIcons.circle,
                    size: 25,
                    color: checked
                        ? ref.watch(themeProvider).primaryColor
                        : ref.watch(themeProvider).themeColor.descColor(),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: ref.watch(themeProvider).themeColor.listGap(),
                vertical: 8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              decoration: BoxDecoration(
                                // 排序号圆角适度放大（原 3 近似直角）；不做成胶囊/圆形
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descColor(),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                "${getIndexByIndex(context, index)}",
                                style: TextStyle(
                                  fontFamily: 'MiSans',
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descText(),
                                  fontSize: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .fontSizeBody(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: RichText(
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textScaler: MediaQuery.textScalerOf(context),
                                text: TextSpan(
                                  text: bean.name ?? "",
                                  style: TextStyle(
                                    fontFamily: 'MiSans',
                                    overflow: TextOverflow.ellipsis,
                                    color: wallpaperMode
                                        ? CyberColors.titleWhite
                                        : ref
                                              .watch(themeProvider)
                                              .themeColor
                                              .titleColor(),
                                    fontSize: ref
                                        .watch(themeProvider)
                                        .themeColor
                                        .fontSizeName(),
                                    // 三个模式统一跟随全局字重（四档 400/500/600/700）
                                    fontWeight: FontWeight(
                                      ref.watch(textWeightProvider),
                                    ),
                                  ),
                                  children: <TextSpan>[
                                    TextSpan(
                                      text:
                                          (bean.remarks == null ||
                                              bean.remarks!.isEmpty)
                                          ? ""
                                          : "(${bean.remarks})",
                                      style: TextStyle(
                                        fontFamily: 'MiSans',
                                        overflow: TextOverflow.ellipsis,
                                        color: ref
                                            .watch(themeProvider)
                                            .themeColor
                                            .descColor(),
                                        fontSize: ref
                                            .watch(themeProvider)
                                            .themeColor
                                            .fontSizeMeta(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            // 青龙 2.25+：名称命中任务运行控制保留名，不会注入任务
                            if (bean.securityBlocked == true) ...[
                              const StatusWidget(
                                title: "名称受保护",
                                color: Color(0xffFB5858),
                              ),
                              const SizedBox(width: 5),
                            ],
                            bean.status == 1
                                ? const StatusWidget(
                                    title: "已禁用",
                                    color: Color(0xffFB5858),
                                  )
                                : StatusWidget(
                                    title: "已启用",
                                    color: ref
                                        .watch(themeProvider)
                                        .primaryColor,
                                  ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: ref.watch(themeProvider).themeColor.listGap(),
                      ),
                      // 编辑态卡片时间淡出（占位保留，状态徽标不跳动）
                      AnimatedOpacity(
                        opacity: editMode2 ? 0 : 1,
                        duration: const Duration(milliseconds: 260),
                        child: Material(
                          color: Colors.transparent,
                          child: Text(
                            bean.updatedAt == null
                                ? Utils.formatGMTTime(bean.timestamp ?? "")
                                : Utils.formatTime2(bean.updatedAt),
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'MiSans',
                              overflow: TextOverflow.ellipsis,
                              color: ref
                                  .watch(themeProvider)
                                  .themeColor
                                  .descColor(),
                              fontSize: ref
                                  .watch(themeProvider)
                                  .themeColor
                                  .fontSizeBody(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: ref.watch(themeProvider).themeColor.listGap(),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: Text(
                      bean.value ?? "",
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'MiSans',
                        overflow: TextOverflow.ellipsis,
                        color: wallpaperMode
                            ? CyberColors.descColor
                            : ref.watch(themeProvider).themeColor.descColor(),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 编辑态拖拽三条杠：淡入 + 横向展开（AnimatedSize 零宽时不占布局空间，
          // ClipRect 裁剪避免展开过程溢出绘制）
          AnimatedOpacity(
            opacity: editMode2 ? 1 : 0,
            duration: const Duration(milliseconds: 260),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerLeft,
              child: ClipRect(
                child: SizedBox(
                  width: editMode2 ? 50 : 0,
                  height: 20,
                  child: const IgnorePointer(
                    ignoring: true,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 15),
                      child: Icon(
                        CupertinoIcons.line_horizontal_3,
                        color: Color(0xff999999),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (wallpaperMode) {
      // 壁纸包：滑动卡（卡片容器 + 滑出操作做成一个组件），壁纸版写法
      return SwipeGlassCard(
        slidableKey: ValueKey(bean.sId),
        enabled: !editMode,
        margin: EdgeInsets.symmetric(
          horizontal: ref.watch(themeProvider).themeColor.cardMargin(),
        ),
        startActions: [
          SwipeActionSpec(
            label: '复制',
            icon: CupertinoIcons.doc_on_doc,
            color: const Color(0xFF00C8FF),
            normalColor: const Color(0xff2F9BD8),
            onTap: () => _copyEnv(bean, context),
          ),
        ],
        endActions: [
          SwipeActionSpec(
            label: '编辑',
            icon: CupertinoIcons.pencil_outline,
            color: const Color(0xFF00F0FF),
            normalColor: const Color(0xff5D5E70),
            onTap: () {
              Navigator.of(context)
                  .push(
                    appPageRoute(
                      builder: (context) => AddEnvPage(envBean: bean),
                    ),
                  )
                  .then((value) {
                    if (!context.mounted) return;
                    ref
                        .read(
                          SingleAccountPageState.ofEnvProvider(context)(
                            getProviderName(context),
                          ).notifier,
                        )
                        .loadData(context, false);
                  });
            },
          ),
          SwipeActionSpec(
            label: bean.status == 0 ? '禁用' : '启用',
            icon: bean.status == 0
                ? Icons.dnd_forwardslash
                : Icons.check_circle_outline_sharp,
            color: const Color(0xFF333333),
            normalColor: const Color(0xffA356D6),
            onTap: () => enableEnv(context),
          ),
          SwipeActionSpec(
            label: '删除',
            icon: CupertinoIcons.delete,
            color: const Color(0xFFFF3D00),
            normalColor: const Color(0xffEA4D3E),
            onTap: () {
              HapticFeedback.mediumImpact();
              delEnv(context, ref);
            },
          ),
        ],
        child: CardTransitionSource(
          sourceBuilder: (ctx) => cardContent,
          pageBuilder: (context) => EnvDetailPage(bean),
          // 壁纸版写法：展开详情页时加深底层模糊
          blurSigma: 6,
          blurTintColor: CyberColors.bg.withValues(alpha: 0.50),
          child: _buildCardChild(context, isCyber, cardContent),
        ),
      );
    }

    if (isCyber) {
      // 赛博模式：用 CyberSlidable（Material elevation 光晕）
      return CapsuleGlowCard.continuous(
        isCyber: true,
        isPinned: false,
        margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
        child: CyberSlidable(
          slidableKey: ValueKey(bean.sId),
          enabled: !editMode,
          borderRadius: AppleColors.radiusCard,
          startActions: [
            CyberSlideAction(
              label: '复制',
              icon: CupertinoIcons.doc_on_doc,
              color: const Color(0xFF00C8FF),
              onTap: () {
                _copyEnv(bean, context);
              },
            ),
          ],
          endActions: [
            CyberSlideAction(
              label: '编辑',
              icon: CupertinoIcons.pencil_outline,
              color: const Color(0xFF00F0FF),
              onTap: () {
                Navigator.of(context)
                    .push(
                      appPageRoute(
                        builder: (context) => AddEnvPage(envBean: bean),
                      ),
                    )
                    .then((value) {
                      if (!context.mounted) return;
                      ref
                          .read(
                            SingleAccountPageState.ofEnvProvider(context)(
                              getProviderName(context),
                            ).notifier,
                          )
                          .loadData(context, false);
                    });
              },
            ),
            CyberSlideAction(
              label: bean.status == 0 ? '禁用' : '启用',
              icon: bean.status == 0
                  ? Icons.dnd_forwardslash
                  : Icons.check_circle_outline_sharp,
              color: const Color(0xFF333333),
              onTap: () => enableEnv(context),
            ),
            CyberSlideAction(
              label: '删除',
              icon: CupertinoIcons.delete,
              color: const Color(0xFFFF3D00),
              onTap: () {
                HapticFeedback.mediumImpact();
                delEnv(context, ref);
              },
            ),
          ],
          child: _buildCardChild(context, isCyber, cardContent),
        ),
      );
    }

    return CapsuleGlowCard.continuous(
      isCyber: false,
      isPinned: false,
      margin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: appCornerBorder(radius: AppleColors.radiusCard),
        ),
        child: Slidable(
          enabled: !editMode,
          key: ValueKey(bean.sId),
          // 右滑：startActionPane（卡片左侧复制按钮）
          startActionPane: ActionPane(
            motion: const ScrollMotion(),
            extentRatio: 0.28,
            children: [
              AppSlideButton(
                context: context,
                color: const Color(0xff2F9BD8),
                icon: CupertinoIcons.doc_on_doc,
                label: '复制',
                cyberMode: isCyber,
                width: double.infinity,
                onTap: () => _copyEnv(bean, context),
              ),
            ],
          ),
          endActionPane: ActionPane(
            motion: const ScrollMotion(),
            // 3 按钮：等分 Pane 宽度（screen × 0.55 ≈ 198px ≈ 3×60+18）
            extentRatio: 0.55,
            children: [
              AppSlideButton(
                context: context,
                color: const Color(0xff5D5E70),
                icon: CupertinoIcons.pencil_outline,
                label: '编辑',
                cyberMode: isCyber,
                width: double.infinity,
                onTap: () {
                  Navigator.of(context)
                      .push(
                        appPageRoute(
                          builder: (context) => AddEnvPage(envBean: bean),
                        ),
                      )
                      .then((value) {
                        if (!context.mounted) return;
                        ref
                            .read(
                              SingleAccountPageState.ofEnvProvider(context)(
                                getProviderName(context),
                              ).notifier,
                            )
                            .loadData(context, false);
                      });
                },
              ),
              AppSlideButton(
                context: context,
                color: const Color(0xffA356D6),
                icon: bean.status == 0
                    ? Icons.dnd_forwardslash
                    : Icons.check_circle_outline_sharp,
                label: bean.status == 0 ? '禁用' : '启用',
                cyberMode: isCyber,
                width: double.infinity,
                onTap: () => enableEnv(context),
              ),
              AppSlideButton(
                context: context,
                color: const Color(0xffEA4D3E),
                icon: CupertinoIcons.delete,
                label: '删除',
                cyberMode: isCyber,
                width: double.infinity,
                onTap: () => delEnv(context, ref),
              ),
            ],
          ),
          child: _buildCardChild(context, isCyber, cardContent),
        ),
      ),
    );
  }

  Widget _buildCardChild(
    BuildContext context,
    bool isCyber,
    Widget cardContent,
  ) {
    if (wallpaperMode) {
      // 壁纸包：纯内容——毛玻璃/描边已上移到静态外壳层（SwipeGlassCard），Slidable 只滑内容，
      // ActionPane 按钮落在卡片底板之上（与定时任务/应用管理统一）
      return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppleColors.radiusCard),
        child: cardContent,
      );
    }
    // 主题包：卡片共享展开：点击 → 内容隐藏 → 容器从卡片矩形展开变量详情页；
    // 卡片外壳（CapsuleGlowCard）保持可见，收回时无缝衔接。
    // cardContent 为无状态配置（无 GlobalKey），child 与 source 复用同一实例安全
    return CardTransitionSource(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppleColors.radiusCard),
        child: Material(color: Colors.transparent, child: cardContent),
      ),
      sourceBuilder: (ctx) => cardContent,
      pageBuilder: (context) => EnvDetailPage(bean),
    );
  }

  /// 复制环境变量：跳转新增页面并预填原变量全部字段（isCopy 走新增而非编辑）
  void _copyEnv(EnvBean bean, BuildContext context) {
    HapticFeedback.mediumImpact();
    Navigator.of(context)
        .push(
          appPageRoute(
            builder: (context) => AddEnvPage(envBean: bean, isCopy: true),
          ),
        )
        .then((value) {
          if (!context.mounted) return;
          // 与编辑按钮一致：返回后无条件刷新列表，覆盖新增/取消两种情况
          ref
              .read(
                SingleAccountPageState.ofEnvProvider(context)(
                  getProviderName(context),
                ).notifier,
              )
              .loadData(context, false);
        });
  }

  void enableEnv(BuildContext context) {
    ref
        .read(
          SingleAccountPageState.ofEnvProvider(context)(
            getProviderName(context),
          ),
        )
        .enableEnv(context, [bean.sId!], bean.status!);
  }

  void delEnv(BuildContext context1, WidgetRef ref) {
    showConfirmDialog(
      context1,
      title: "确认删除",
      content: "确认删除环境变量 ${bean.name ?? ""} 吗",
      danger: true,
    ).then((confirmed) {
      if (confirmed != true) return;
      if (!context1.mounted) return;
      ref
          .read(
            SingleAccountPageState.ofEnvProvider(context1)(
              getProviderName(context1),
            ),
          )
          .delEnv(context1, bean.sId!);
    });
  }

  int getIndexByIndex(BuildContext context, int index) {
    return index + 1;
  }
}

class EnvListView extends ConsumerStatefulWidget {
  final List<EnvBean> list;
  final String searchText;
  final bool editMode;
  final Set<String> checked;
  final ValueChanged<String> changed;
  final SortState nameSort;
  final SortState timeSort;

  const EnvListView({
    super.key,
    required this.list,
    required this.searchText,
    required this.editMode,
    required this.checked,
    required this.changed,
    this.nameSort = SortState.none,
    this.timeSort = SortState.none,
  });

  @override
  ConsumerState<EnvListView> createState() => _EnvListViewState();
}

class _EnvListViewState extends ConsumerState<EnvListView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // 先过滤出匹配项，确保搜索后序号从 1 开始连续递增
    List<EnvBean> filtered = [];
    for (int i = 0; i < widget.list.length; i++) {
      EnvBean value = widget.list[i];
      if (value.matchSearch(widget.searchText)) {
        filtered.add(value);
      }
    }
    // 导航栏排序（默认=保持创建时间顺序）
    _applyEnvSort(filtered, widget.nameSort, widget.timeSort);

    return ListView.separated(
      padding: const EdgeInsets.only(
        bottom: kBottomNavigationBarHeight + 50,
        top: kToolbarHeight,
      ),
      separatorBuilder: (BuildContext context, int i) {
        return const SizedBox(height: 12);
      },
      itemCount: filtered.length,
      itemBuilder: (BuildContext context, int i) {
        EnvBean value = filtered[i];
        return EnvItemCell(
          value,
          i,
          ref,
          key: ValueKey(value.sId),
          editMode: widget.editMode,
          editMode2: false,
          checkedCallback: (id) {
            widget.changed(id);
          },
          checked: widget.checked.contains(value.sId),
        );
      },
    );
  }
}

class EnvRecordListView extends ConsumerStatefulWidget {
  final List<EnvBean> list;
  final String searchText;
  final bool editMode;
  final Set<String> checked;
  final ValueChanged<String> changed;
  final SortState nameSort;
  final SortState timeSort;

  /// 是否可长按拖拽排序（导航栏排序激活时为 false，避免与显示顺序冲突）
  final bool draggable;

  const EnvRecordListView({
    super.key,
    required this.list,
    required this.searchText,
    required this.editMode,
    required this.checked,
    required this.changed,
    this.nameSort = SortState.none,
    this.timeSort = SortState.none,
    this.draggable = true,
  });

  @override
  ConsumerState<EnvRecordListView> createState() => _EnvRecordListViewState();
}

class _EnvRecordListViewState extends ConsumerState<EnvRecordListView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 先过滤 + 导航栏排序，再构建卡片（默认=保持创建时间顺序）
    final List<EnvBean> filtered = [];
    for (int i = 0; i < widget.list.length; i++) {
      if (widget.list[i].matchSearch(widget.searchText)) {
        filtered.add(widget.list[i]);
      }
    }
    _applyEnvSort(filtered, widget.nameSort, widget.timeSort);
    // 拖拽列表接入 NestedScrollView 的 PrimaryScrollController：
    // 内层滚动即可驱动外层 header（搜索框随列表滚出），同时保持懒加载。
    return ElasticReorderList<EnvBean>(
      items: filtered,
      itemKey: (EnvBean value) => ValueKey(value.sId),
      enabled: widget.draggable,
      controller: PrimaryScrollController.maybeOf(context),
      autoScroll: false,
      padding: const EdgeInsets.only(
        bottom: kBottomNavigationBarHeight + 50,
        top: kToolbarHeight,
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      // 长按 320ms 抓取（抓取放大 1.03 + 邻卡弹性让位 + 落位回弹，见共享拖拽组件）
      itemBuilder: (BuildContext context, EnvBean value, int displayIndex) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: EnvItemCell(
            value,
            displayIndex,
            ref,
            editMode: widget.editMode,
            editMode2: widget.editMode,
            checkedCallback: (id) {
              widget.changed(id);
            },
            checked: widget.checked.contains(value.sId),
          ),
        );
      },
      onReorder: widget.draggable
          ? (int oldIndex, int newIndex) {
              if (widget.searchText.isNotEmpty) {
                "请先清空搜索关键词".toast();
                return;
              }

              setState(() {
                //交换数据
                if (newIndex > oldIndex) {
                  newIndex -= 1;
                }
                final EnvBean item = widget.list.removeAt(oldIndex);
                widget.list.insert(newIndex, item);

                ref
                    .read(
                      SingleAccountPageState.ofEnvProvider(context)(
                        getProviderName(context),
                      ).notifier,
                    )
                    .update(context, item.sId ?? "", newIndex, oldIndex);
              });
            }
          : (_, __) {},
    );
  }
}
