import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:qinglong_app/base/base_state_widget.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/content_entrance.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/floating_search_bar_area.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/base/ui/tag_chip.dart';
import 'package:qinglong_app/module/appkey/appkey_detail_page.dart';
import 'package:qinglong_app/module/appkey/appkey_viewmodel.dart';
import 'package:qinglong_app/utils/utils.dart';

import 'add_appkey_page.dart';

class AppKeyPage extends ConsumerStatefulWidget {
  const AppKeyPage({super.key});

  @override
  ConsumerState<AppKeyPage> createState() => _AppKeyPageState();
}

class _AppKeyPageState extends ConsumerState<AppKeyPage> {
  TextEditingController searchText = TextEditingController();
  Timer? _searchDebounce;

  ScrollController controller = ScrollController();

  bool buttonshow = false;

  void scrollToTop() {
    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
    );
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(floatingButtonVisibility);
    searchText.addListener(() {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        setState(() {});
      });
    });
  }

  void floatingButtonVisibility() {
    double y = controller.offset;
    if (y > MediaQuery.of(context).size.height / 2) {
      if (buttonshow == true) return;
      setState(() {
        buttonshow = true;
      });
    } else {
      if (buttonshow == false) return;
      setState(() {
        buttonshow = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final _ = ref.watch(themeProvider);
    final double contentEntranceOffsetY = ref
        .watch(themeProvider)
        .themeColor
        .contentEntranceOffsetY();
    Widget scaffold = Scaffold(
      // 壁纸模式：透明，让全局壁纸透出；
      // 其它外观：赛博模式下透明让 CyberBackground 的渐变背景透出，苹果模式用主题默认背景
      backgroundColor: ref.watch(themeProvider).themeColor.scaffoldBg(),
      floatingActionButton: Visibility(
        visible: buttonshow,
        child: FloatingActionButton(
          mini: true,
          onPressed: () {
            scrollToTop();
          },
          elevation: 2,
          backgroundColor: Colors.white,
          child: const Icon(CupertinoIcons.up_arrow),
        ),
      ),
      appBar: QlAppBar(
        title: "应用管理",
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.of(context)
                  .push(
                    appPageRoute(
                      blurred: true,
                      builder: (context) => const AddAppKeyPage(bean: {}),
                    ),
                  )
                  .then((value) {
                    if (!context.mounted) return;
                    // 编辑页保存后可能留在本页，返回时未必带结果：无条件刷新列表
                    ref
                        .read(
                          SingleAccountPageState.ofAppKeyProvider(context)(
                            getProviderName(context),
                          ),
                        )
                        .loadData(context);
                  });
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 15),
              child: Center(child: Icon(CupertinoIcons.add, size: 24)),
            ),
          ),
        ],
      ),
      body: BaseStateWidget<AppKeyViewModel>(
        builder: (ref, model, child) {
          // LOADING → CONTENT 切换时内容柔和进场（首次挂载播放一次）。
          // 壁纸模式纯淡入：列表为毛玻璃卡片，整体位移会迫使 BackdropFilter 逐帧
          // 重采样模糊（进场掉帧），与订阅/依赖管理页同配方。
          // 其它外观保持主题版的淡入 + 轻微上移归位（offsetY 14）。
          // 位移按外观取令牌 contentEntranceOffsetY。
          return ContentEntrance(
            offsetY: contentEntranceOffsetY,
            child: body(model, getListByType(model), ref),
          );
        },
        model: SingleAccountPageState.ofAppKeyProvider(context)(
          getProviderName(context),
        ),
        lazyLoad: true,
        onReady: (viewModel) {
          viewModel.loadData(context);
        },
      ),
    );
    return AppPage(child: scaffold);
  }

  Widget body(
    AppKeyViewModel model,
    List<Map<String, dynamic>> list,
    WidgetRef ref,
  ) {
    // ⑨ 悬浮搜索框：搜索框固定悬浮顶部，列表从顶部铺满（顶部间距由列表 padding 提供）
    return FloatingSearchBarArea(
      controller: searchText,
      listView: RefreshIndicator(
        color: Theme.of(context).primaryColor,
        onRefresh: () async {
          return model.loadData(context, false);
        },
        child: IconTheme(
          data: const IconThemeData(size: 25),
          child: SlidableAutoCloseBehavior(
            child: ListView.separated(
              // 顶部间距 64 = 搜索框区域(10+44) + 间距10，放在列表内部（滚动时被内容填充）
              padding: const EdgeInsets.only(top: 64, bottom: 80),
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemBuilder: (context, index) {
                Map<String, dynamic> item = list[index];
                if (searchText.text.isEmpty ||
                    (item["name"]?.toLowerCase().contains(
                          searchText.text.toLowerCase(),
                        ) ??
                        false)) {
                  return AppKeyItemCell(item, ref);
                } else {
                  return const SizedBox.shrink();
                }
              },
              itemCount: list.length,
              separatorBuilder: (BuildContext context, int index) {
                Map<String, dynamic> item = list[index];
                if (searchText.text.isEmpty ||
                    (item["name"]?.toLowerCase().contains(
                          searchText.text.toLowerCase(),
                        ) ??
                        false)) {
                  // 卡片间距12px，不用分割线（与定时任务/环境变量一致）
                  return const SizedBox(height: 12);
                } else {
                  return const SizedBox.shrink();
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchText.dispose();
    controller.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> getListByType(AppKeyViewModel model) {
    return model.list;
  }
}

class AppKeyItemCell extends StatelessWidget {
  final Map<String, dynamic> bean;
  final WidgetRef ref;

  const AppKeyItemCell(this.bean, this.ref, {super.key});

  @override
  Widget build(BuildContext context) {
    // 青龙 2.25+：system 为面板内置应用，服务端禁止编辑与删除（403），隐藏入口
    final bool isSystemApp = bean["name"] == "system";
    final ThemeColors themeColor = ref.watch(themeProvider).themeColor;
    return SwipeGlassCard(
      slidableKey: ValueKey(getAppKeyId(bean)),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      radius: 18,
      // 非壁纸外观：主题版的边距 16；这页赛博下也是 Slidable 等分按钮（只是换成赛博色），
      // 按钮圆角 12、上下留白 6
      themeMargin: const EdgeInsets.symmetric(horizontal: AppleColors.spaceMd),
      themeStyle: ThemeSwipeStyle.divided,
      endExtentRatio: 0.55,
      normalButtonRadius: 12,
      normalButtonInnerGap: 6,
      // 左滑：编辑 / 重置 / 删除
      endActions: [
        if (!isSystemApp)
          SwipeActionSpec(
            label: '编辑',
            icon: CupertinoIcons.pencil_outline,
            color: themeColor.mutedAccent(),
            onTap: () {
              Navigator.of(context)
                  .push(
                    // 壁纸版写法：进入编辑页时加深底层模糊；主题版不加
                    appPageRoute(
                      blurred: wallpaperMode,
                      builder: (context) => AddAppKeyPage(bean: bean),
                    ),
                  )
                  .then((value) {
                    if (!context.mounted) return;
                    // 编辑页保存后可能留在本页，返回时未必带结果：无条件刷新列表
                    ref
                        .read(
                          SingleAccountPageState.ofAppKeyProvider(context)(
                            getProviderName(context),
                          ),
                        )
                        .loadData(context);
                  });
            },
          ),
        SwipeActionSpec(
          label: '重置',
          icon: CupertinoIcons.arrow_2_circlepath,
          color: AppColors.purple,
          onTap: () {
            WidgetsBinding.instance.endOfFrame.then((value) {
              if (!context.mounted) return;
              _reset(context);
            });
          },
        ),
        if (!isSystemApp)
          SwipeActionSpec(
            label: '删除',
            icon: CupertinoIcons.delete,
            color: themeColor.dangerBrightColor(),
            onTap: () {
              WidgetsBinding.instance.endOfFrame.then((value) {
                if (!context.mounted) return;
                _del(context, ref);
              });
            },
          ),
      ],
      child: _buildCardChild(context),
    );
  }

  /// 卡片主体（各外观共用）：透明 Material + InkWell
  Widget _buildCardChild(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppleColors.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppleColors.radiusCard),
        onTap: () {
          Navigator.of(context).push(
            appPageRoute(
              // 壁纸版写法：进入详情页时加深底层模糊
              blurred: true,
              builder: (context) => AppKeyDetailDetailPage(bean),
            ),
          );
        },
        child: _buildCardContent(context),
      ),
    );
  }

  /// 卡片内容：应用名 + scopes 标签（完整展示全部权限标签，Wrap 自动换行）
  Widget _buildCardContent(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: SizedBox(
        // 固定宽度：强制撑满卡片可用宽度，杜绝随标签数量自适应（对齐主题版）
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bean["name"] ?? "",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                overflow: TextOverflow.ellipsis,
                color: ref.watch(themeProvider).themeColor.titleColor(),
                fontSize: 16,
                // 跟随全局字重调节（spTextFontWeight），与主题版一致
                fontWeight: FontWeight(ref.watch(textWeightProvider)),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              runSpacing: 6,
              spacing: 6,
              children: AppKeyViewModel.getScopeNames(
                (bean["scopes"] as List<dynamic>?),
              ).map((e) => TagChip(label: e)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _del(BuildContext context1, WidgetRef ref) {
    showConfirmDialog(
      context1,
      title: "确认删除",
      content: "确认删除应用 ${bean["name"] ?? ""} 吗",
      danger: true,
    ).then((confirmed) {
      if (confirmed != true) return;
      if (!context1.mounted) return;
      ref
          .read(
            SingleAccountPageState.ofAppKeyProvider(context1)(
              getProviderName(context1),
            ),
          )
          .delAppKey(context1, getAppKeyId(bean));
    });
  }

  void _reset(BuildContext context) {
    showConfirmDialog(
      context,
      title: "确认重置应用 ${bean["name"]} 的Secret吗",
      content: "重置Secret会让当前应用所有token失效",
      danger: true,
    ).then((confirmed) {
      if (confirmed != true) return;
      if (!context.mounted) return;
      ref
          .read(
            SingleAccountPageState.ofAppKeyProvider(context)(
              getProviderName(context),
            ),
          )
          .resetAppKey(context, getAppKeyId(bean));
    });
  }
}

String getAppKeyId(Map<String, dynamic> bean) {
  if (bean.containsKey("_id")) {
    return bean["_id"] ?? "";
  }
  return bean["id"]?.toString() ?? "";
}
