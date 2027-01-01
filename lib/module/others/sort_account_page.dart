import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/elastic_reorder_list.dart';
import 'package:qinglong_app/base/ui/spring_scroll_view.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';

import '../../base/commit_button.dart';
import '../../main.dart';

import 'package:qinglong_app/base/ui/app_card.dart';

class SortAccountPage extends ConsumerStatefulWidget {
  const SortAccountPage({super.key});

  @override
  ConsumerState<SortAccountPage> createState() => _ChangeAccountPageState();
}

class _ChangeAccountPageState extends ConsumerState<SortAccountPage> {
  List<TokenBean> list = [];

  @override
  void initState() {
    try {
      String json = jsonEncode(
        getIt<MultiAccountUserInfoViewModel>().tokenBeans,
      );
      list.addAll(
        (jsonDecode(json) as List).map((e) => TokenBean.fromJson(e)).toList(),
      );
    } catch (e) {
      /* ignore: failure is non-critical */
    }

    super.initState();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      // 壁纸模式页面底色恒透明；主题版：赛博透明 / 其它外观用主题默认底色
      backgroundColor: ref.watch(themeProvider).themeColor.scaffoldBg(),
      resizeToAvoidBottomInset: false,
      appBar: QlAppBar(
        title: "账号排序",
        actions: [
          CommitButton(
            title: "保存",
            onTap: () {
              final multi = getIt<MultiAccountUserInfoViewModel>();
              final navState =
                  context.findAncestorStateOfType<MultiAccountPageState>() ??
                  MultiAccountPageState.activeInstance;
              // 记住保存前正在看的账号（token+host），重排后跟随它到新槽位号，避免用户正在看的账号莫名跳走
              String? curToken;
              String? curHost;
              if (navState != null) {
                final int curIdx = navState.index as int;
                if (curIdx >= 0 && curIdx < multi.tokenBeans.length) {
                  curToken = multi.tokenBeans[curIdx].token;
                  curHost = multi.tokenBeans[curIdx].host;
                }
              }
              multi.resetTokenBeans(list);
              // 免重启立即生效：同步刷新各槽位会话与已挂载首页（未挂载槽位仍保持惰性）
              navState?.reloadSlotsAfterReorder(
                currentToken: curToken,
                currentHost: curHost,
              );
              showConfirmDialog(
                context,
                title: '保存成功',
                content: '账号顺序已立即生效，无需重启 App。',
                cancelLabel: null,
                confirmLabel: '知道了',
              );
            },
          ),
        ],
      ),
      // 弹性重排列表：长按 320ms 抓取（抓取放大 + 邻卡弹性让位 + 落位回弹）
      body: SpringScrollView(
        padding: const EdgeInsets.only(top: 10),
        child: ElasticReorderList<TokenBean>(
          items: list,
          // key 唯一性：多个账号登录同一 host 或存在未登录账号时 host 可能
          // 重复，ValueKey(e.host) 会撞 key → 用 ObjectKey(e)（对象引用唯一，
          // 重排时引用不变，key 稳定）
          itemKey: (TokenBean e) => ObjectKey(e),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          autoScroll: false,
          itemBuilder: (context, e, index) {
            // 列表卡：壁纸模式毛玻璃，其它外观胶囊卡片；外面一层透明 Material 给 ListTile 用
            return AppCard.listItem(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              sigma: 10,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: buildCell(e),
              ),
            );
          },
          onReorder: (int oldIndex, int newIndex) {
            setState(() {
              //交换数据
              if (newIndex > oldIndex) {
                newIndex -= 1;
              }
              final TokenBean item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
            });
          },
        ),
      ),
    );
    return AppPage(child: scaffold);
  }

  Widget buildCell(TokenBean model) {
    Widget child = ListTile(
      title: Text(
        model.host ?? "",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: ref.watch(themeProvider).themeColor.titleColor(),
        ),
      ),
      subtitle: Text(
        model.alias ?? "",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: ref.watch(themeProvider).themeColor.descColor(),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15),
      minVerticalPadding: 10,
      trailing: (model.token != null && model.token!.isNotEmpty)
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: ref.watch(themeProvider).primaryColor,
                  width: 1,
                ),
              ),
              child: Text(
                "已登录",
                style: TextStyle(
                  color: ref.watch(themeProvider).primaryColor,
                  fontSize: 12,
                ),
              ),
            )
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.danger, width: 1),
              ),
              child: const Text(
                "未登录",
                style: TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
    );
    if (model.host == null || model.host!.isEmpty) {
      return child;
    }

    return child;
  }
}
