import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/http/entries_loader.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/ui/selector_card.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slidable.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_slide_action.dart';
import 'package:qinglong_app/base/ui/floating_search_bar_area.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/lazy_load_state.dart';
import 'package:qinglong_app/base/ui/loading_widget.dart';
import 'package:qinglong_app/base/ui/swipe_glass_card.dart';
import 'package:qinglong_app/module/others/task_log/task_log_bean.dart';
import 'package:qinglong_app/module/task/intime_log/intime_history_log_page.dart';
import 'package:qinglong_app/utils/extension.dart';

import '../../../main.dart';
import '../../home/system_bean.dart';
import 'package:qinglong_app/base/ui/capsule_glow_card.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';

class TaskLogPage extends ConsumerStatefulWidget {
  final String? searchText;

  const TaskLogPage({super.key, this.searchText});

  @override
  ConsumerState<TaskLogPage> createState() => _TaskLogPageState();
}

class _TaskLogPageState extends ConsumerState<TaskLogPage>
    with LazyLoadState<TaskLogPage> {
  List<TaskLogBean> list = [];

  bool get _is25 => SingleAccountPageState.isPanel25(context);

  /// 青龙 2.25+：日志目录分页（/logs/entries），文件夹展开时才加载其下文件
  final Map<String, List<Children>> _folderChildren = {};
  final Set<String> _loadingFolders = {};

  // 初始筛选文本在 initState 写入构造参数，保证首帧渲染即是筛选后的列表，
  // 避免「先展示全部日志、预填搜索词后再筛掉」的闪变（同步自壁纸版）
  late final TextEditingController searchText;

  /// 搜索输入防抖（300ms，取自壁纸版，两个包都有）
  Timer? _searchDebounce;

  /// loadData 防重入标记（取自壁纸版，两个包都有）
  bool _loading = false;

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
    searchText = TextEditingController(text: widget.searchText);
    controller.addListener(floatingButtonVisibility);
    searchText.addListener(() {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        setState(() {});
      });
    });
    // 提前发起网络请求，与路由 push 动画并行，不等动画完成。
    // LazyLoadState.onLazyLoad 仍作为兜底（若请求未完成则无副作用）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (list.isEmpty) {
        loadData();
      }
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
    final bool isCyber = ref.read(themeProvider).themeMode == modeCyber;
    final Widget body =
        list.isEmpty
            ? const Center(child: LoadingWidget())
            : FloatingSearchBarArea(
              controller: searchText,
              listView: SlidableAutoCloseBehavior(
                child: ListView.builder(
                  // 顶部间距 64 = 搜索框区域(10+44) + 间距10，放在列表内部（滚动时被内容填充，无背景色块）
                  padding: EdgeInsets.only(
                    top: 64,
                    bottom: MediaQuery.of(context).viewPadding.bottom + 50,
                  ),
                  controller: controller,
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemBuilder: (context, index) {
                    TaskLogBean item = list[index];

                    if (searchText.text.isNotEmpty &&
                        !(item.name?.toLowerCase().contains(
                              searchText.text.toLowerCase(),
                            ) ??
                            false)) {
                      return const SizedBox.shrink();
                    }

                    if (kWallpaperEdition) {
                      if ((item.isDir ?? false)) {
                        return SwipeGlassCard(
                          slidableKey: ValueKey(item.name ?? ""),
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          radius: 18,
                          endActions: [
                            SwipeActionSpec(
                              label: '删除',
                              icon: CupertinoIcons.delete,
                              color: const Color(0xffEA4D3E),
                              onTap: () {
                                showConfirmDialog(
                                  context,
                                  title: "确认删除",
                                  content: "确定删除这个文件夹吗",
                                  danger: true,
                                ).then((confirmed) {
                                  if (confirmed != true) return;
                                  deleteFold(item);
                                });
                              },
                            ),
                          ],
                          child: SelectorCard(
                            title: item.name ?? "",
                            collapseOnSelect: false,
                            items: _logFolderItems(item),
                            // 2.25+：展开时懒加载该文件夹下的日志文件
                            onExpandedChanged: (expanded) {
                              if (expanded) {
                                _loadLogFolder(item.name ?? "");
                              }
                            },
                          ),
                        );
                      } else {
                        return SwipeGlassCard(
                          slidableKey: ValueKey(item.name ?? ""),
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          radius: 18,
                          endActions: [
                            SwipeActionSpec(
                              label: '删除',
                              icon: CupertinoIcons.delete,
                              color: const Color(0xffEA4D3E),
                              onTap: () {
                                showConfirmDialog(
                                  context,
                                  title: "确认删除",
                                  content: "确定删除这个文件吗",
                                  danger: true,
                                ).then((confirmed) {
                                  if (confirmed != true) return;
                                  deleteFold(item);
                                });
                              },
                            ),
                          ],
                          child: ListTile(
                            onTap: () {
                              if (item.isDir ?? false) {
                                "该文件夹为空".toast();
                                return;
                              }

                              Navigator.of(context).push(
                                appPageRoute(
                                  blurred: true,
                                  builder:
                                      (context) => InTimeHistoryLogPage(
                                        path: "",
                                        title: item.name ?? "",
                                      ),
                                ),
                              );
                            },
                            title: Text(
                              item.name ?? "",
                              style: TextStyle(
                                color:
                                    ref
                                        .watch(themeProvider)
                                        .themeColor
                                        .titleColor(),
                                fontSize: 16,
                              ),
                            ),
                          ),
                        );
                      }
                    }

                    if ((item.isDir ?? false)) {
                      if (isCyber) {
                        return CapsuleGlowCard.continuous(
                          isCyber: true,
                          isPinned: false,
                          // 卡片化：与壁纸版一致的逐项卡片（主题版卡片语言）
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: CyberSlidable(
                            slidableKey: ValueKey(item.name ?? ""),
                            endActions: [
                              CyberSlideAction(
                                label: '删除',
                                icon: CupertinoIcons.delete,
                                color: const Color(0xffEA4D3E),
                                onTap: () {
                                  showConfirmDialog(
                                    context,
                                    title: '确认删除',
                                    content: '确定删除这个文件夹吗',
                                    danger: true,
                                  ).then((confirmed) {
                                    if (confirmed != true) return;
                                    deleteFold(item);
                                  });
                                },
                              ),
                            ],
                            child: SelectorCard(
                              title: item.name ?? "",
                              collapseOnSelect: false,
                              items: _logFolderItems(item),
                              // 2.25+：展开时懒加载该文件夹下的日志文件
                              onExpandedChanged: (expanded) {
                                if (expanded) {
                                  _loadLogFolder(item.name ?? "");
                                }
                              },
                            ),
                          ),
                        );
                      }
                      return CapsuleGlowCard.continuous(
                        isCyber: false,
                        isPinned: false,
                        // 卡片化：与壁纸版一致的逐项卡片（主题版卡片语言）
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: ClipPath(
                          clipper: ShapeBorderClipper(
                            shape: appCornerBorder(radius: 18),
                          ),
                          child: Slidable(
                            key: ValueKey(item.name ?? ""),
                            endActionPane: ActionPane(
                              motion: const ScrollMotion(),
                              extentRatio: 0.22,
                              children: [
                                AppSlideButton(
                                  context: context,
                                  color: const Color(0xffEA4D3E),
                                  icon: CupertinoIcons.delete,
                                  onTap: () {
                                    showConfirmDialog(
                                      context,
                                      title: '确认删除',
                                      content: '确定删除这个文件夹吗',
                                      danger: true,
                                    ).then((confirmed) {
                                      if (confirmed != true) return;
                                      deleteFold(item);
                                    });
                                  },
                                  cyberMode: false,
                                  width: double.infinity,
                                  cornerRadius: 12,
                                  iconSize: 22,
                                  outerGap: 5,
                                  innerGap: 6,
                                ),
                              ],
                            ),
                            child: SelectorCard(
                              title: item.name ?? "",
                              collapseOnSelect: false,
                              items: _logFolderItems(item),
                              // 2.25+：展开时懒加载该文件夹下的日志文件
                              onExpandedChanged: (expanded) {
                                if (expanded) {
                                  _loadLogFolder(item.name ?? "");
                                }
                              },
                            ),
                          ),
                        ),
                      );
                    } else {
                      if (isCyber) {
                        return CapsuleGlowCard.continuous(
                          isCyber: true,
                          isPinned: false,
                          // 卡片化：与壁纸版一致的逐项卡片（主题版卡片语言）
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: CyberSlidable(
                            slidableKey: ValueKey(item.name ?? ""),
                            endActions: [
                              CyberSlideAction(
                                label: '删除',
                                icon: CupertinoIcons.delete,
                                color: const Color(0xffEA4D3E),
                                onTap: () {
                                  showConfirmDialog(
                                    context,
                                    title: '确认删除',
                                    content: '确定删除这个文件吗',
                                    danger: true,
                                  ).then((confirmed) {
                                    if (confirmed != true) return;
                                    deleteFold(item);
                                  });
                                },
                              ),
                            ],
                            child: ListTile(
                              onTap: () {
                                if (item.isDir ?? false) {
                                  "该文件夹为空".toast();
                                  return;
                                }

                                Navigator.of(context).push(
                                  appPageRoute(
                                    blurred: true,
                                    builder:
                                        (context) => InTimeHistoryLogPage(
                                          path: "",
                                          title: item.name ?? "",
                                        ),
                                  ),
                                );
                              },
                              title: Text(
                                item.name ?? "",
                                style: TextStyle(
                                  color:
                                      ref
                                          .watch(themeProvider)
                                          .themeColor
                                          .titleColor(),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      return CapsuleGlowCard.continuous(
                        isCyber: false,
                        isPinned: false,
                        // 卡片化：与壁纸版一致的逐项卡片（主题版卡片语言）
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: ClipPath(
                          clipper: ShapeBorderClipper(
                            shape: appCornerBorder(radius: 18),
                          ),
                          child: Slidable(
                            key: ValueKey(item.name ?? ""),
                            endActionPane: ActionPane(
                              motion: const ScrollMotion(),
                              extentRatio: 0.22,
                              children: [
                                AppSlideButton(
                                  context: context,
                                  color: const Color(0xffEA4D3E),
                                  icon: CupertinoIcons.delete,
                                  onTap: () {
                                    showConfirmDialog(
                                      context,
                                      title: '确认删除',
                                      content: '确定删除这个文件吗',
                                      danger: true,
                                    ).then((confirmed) {
                                      if (confirmed != true) return;
                                      deleteFold(item);
                                    });
                                  },
                                  cyberMode: false,
                                  width: double.infinity,
                                  cornerRadius: 12,
                                  iconSize: 22,
                                  outerGap: 5,
                                  innerGap: 6,
                                ),
                              ],
                            ),
                            child: ListTile(
                              onTap: () {
                                if (item.isDir ?? false) {
                                  "该文件夹为空".toast();
                                  return;
                                }

                                Navigator.of(context).push(
                                  appPageRoute(
                                    blurred: true,
                                    builder:
                                        (context) => InTimeHistoryLogPage(
                                          path: "",
                                          title: item.name ?? "",
                                        ),
                                  ),
                                );
                              },
                              title: Text(
                                item.name ?? "",
                                style: TextStyle(
                                  color:
                                      ref
                                          .watch(themeProvider)
                                          .themeColor
                                          .titleColor(),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                  },
                  itemCount: list.length,
                ),
              ),
            );
    final scaffold = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        // 赛博模式下设为透明，让 CyberBackground 的渐变背景透出；苹果模式用主题默认背景；
        // 壁纸包恒透明（背景由路由级 WallpaperBackground 提供）
        backgroundColor:
            kWallpaperEdition
                ? Colors.transparent
                : isCyber
                ? Colors.transparent
                : null,
        floatingActionButton: Visibility(
          visible: buttonshow,
          child: FloatingActionButton(
            mini: true,
            onPressed: () {
              scrollToTop();
            },
            elevation: 2,
            child: const Icon(CupertinoIcons.up_arrow),
          ),
        ),
        appBar: QlAppBar(
          canBack: true,
          backCall: () {
            Navigator.of(context).pop();
          },
          title: "任务日志",
        ),
        body: kWallpaperEdition
            ? GlassPageBackground(child: body)
            : body,
      ),
    );
    return isCyber ? CyberBackground(child: scaffold) : scaffold;
  }

  Future<void> loadData() async {
    if (_loading) return;
    _loading = true;
    // 青龙 2.25+：日志目录改走 /logs/entries 分页接口；首屏只拉根目录，
    // 每个文件夹在展开时才按需加载其下文件（_loadLogFolder）
    if (_is25) {
      final result = await fetchAllDirectoryEntries(
        SingleAccountPageState.ofApi(context).logsEntries,
      );
      _loading = false;
      if (!mounted) return;
      if (result.error != null && result.rows.isEmpty) {
        result.error!.toast();
        return;
      }
      _folderChildren.clear();
      _loadingFolders.clear();
      list.clear();
      if (result.rows.isEmpty) {
        "暂无数据".toast();
      }
      for (final row in result.rows) {
        list.add(
          TaskLogBean.fromJson({
            'name': row['title']?.toString() ?? '',
            'isDir': row['type'] == 'directory',
          }),
        );
      }
      setState(() {});
      return;
    }
    HttpResponse<List<TaskLogBean>> response =
        await SingleAccountPageState.ofApi(context).taskLog();

    if (response.success) {
      if (response.bean == null || response.bean!.isEmpty) {
        "暂无数据".toast();
      }
      list.clear();
      list.addAll(response.bean ?? []);
      setState(() {});
    } else {
      response.message?.toast();
    }
    _loading = false;
  }

  /// 展开日志文件夹时加载其下全部文件（含子目录内文件，递归拉取）
  /// 仅 2.25+：老面板展开时数据已在 item.files/children 中，不请求 entries
  Future<void> _loadLogFolder(String folder) async {
    if (!_is25) return;
    if (folder.isEmpty ||
        _folderChildren.containsKey(folder) ||
        _loadingFolders.contains(folder)) {
      return;
    }
    _loadingFolders.add(folder);
    final List<Children> children = [];
    await _collectLogFiles(folder, children, 0);
    _loadingFolders.remove(folder);
    if (!mounted) return;
    setState(() {
      _folderChildren[folder] = children;
    });
  }

  Future<void> _collectLogFiles(
    String path,
    List<Children> out,
    int depth,
  ) async {
    if (depth > 6) return;
    final result = await fetchAllDirectoryEntries(
      SingleAccountPageState.ofApi(context).logsEntries,
      path: path,
    );
    for (final row in result.rows) {
      final String key = row['key']?.toString() ?? '';
      if (row['type'] == 'directory') {
        await _collectLogFiles(key, out, depth + 1);
      } else {
        out.add(
          Children(
            title: row['title']?.toString() ?? '',
            key: key,
            parent: row['parent']?.toString() ?? '',
            type: 'file',
          ),
        );
      }
    }
  }

  /// 文件夹卡片项：2.25+ 懒加载数据优先，否则沿用老接口的全量树数据
  List<SelectorCardItem> _logFolderItems(TaskLogBean item) {
    final String folder = item.name ?? "";
    final List<Children>? lazy = _folderChildren[folder];
    if (lazy != null) {
      return lazy
          .map(
            (e) => SelectorCardItem(
              title: e.title ?? "",
              onTap: () => _openHistoryLog(
                (e.parent != null && e.parent!.isNotEmpty)
                    ? e.parent!
                    : folder,
                e.title ?? "",
                reloadOnReturn: true,
              ),
            ),
          )
          .toList();
    }
    if (item.files?.isNotEmpty ?? false) {
      return item.files!
          .map(
            (e) => SelectorCardItem(
              title: e,
              onTap: () => _openHistoryLog(folder, e),
            ),
          )
          .toList();
    }
    if (item.children?.isNotEmpty ?? false) {
      return item.children!
          .map(
            (e) => SelectorCardItem(
              title: e.title ?? "",
              onTap: () => _openHistoryLog(
                (e.parent != null && e.parent!.isNotEmpty)
                    ? e.parent!
                    : folder,
                e.title ?? "",
                reloadOnReturn: true,
              ),
            ),
          )
          .toList();
    }
    return [];
  }

  void _openHistoryLog(
    String path,
    String title, {
    bool reloadOnReturn = false,
  }) {
    final future = Navigator.of(context).push(
      appPageRoute(
        blurred: true,
        builder: (context) => InTimeHistoryLogPage(path: path, title: title),
      ),
    );
    if (reloadOnReturn) {
      future.then((value) {
        if (value != null && value == true) {
          loadData();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchText.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  void onLazyLoad() {
    loadData();
  }

  void deleteFold(TaskLogBean item) async {
    SystemBean? systemBean;

    try {
      systemBean = getIt<SystemBean>(
        instanceName:
            (SingleAccountPageState.of(context)?.index ?? 0).toString(),
      );
    } catch (e) {
      systemBean = SystemBean(version: "2.10.13", fromAutoGet: false);
    }
    if (!systemBean.isUpperVersion2_14_5()) {
      "该功能仅支持v2.14.5及以上版本".toast();
      return;
    }

    EasyLoading.show(status: "删除中...");
    var temp =
        item.isDir == true
            ? await SingleAccountPageState.ofApi(
              context,
            ).deleteLogFold(item.name ?? "", "")
            : await SingleAccountPageState.ofApi(
              context,
            ).deleteLog(item.name ?? "", "");
    EasyLoading.dismiss();
    if (temp.success) {
      "已删除".toast();
      await loadData();
    } else {
      temp.message?.toast();
    }
  }
}
