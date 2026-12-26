import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/commit_button.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/glass_text_field.dart';
import 'package:qinglong_app/base/ui/keyboard_inset.dart';
import 'package:qinglong_app/module/subscribe/add_subscribe_page.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';

class UpdateMaxAccountPage extends ConsumerStatefulWidget {
  const UpdateMaxAccountPage({super.key});

  @override
  ConsumerState<UpdateMaxAccountPage> createState() =>
      _UpdateMaxAccountPageState();
}

class _UpdateMaxAccountPageState extends ConsumerState<UpdateMaxAccountPage> {
  int count = MultiAccountUserInfoViewModel.maxAccount;

  late TextEditingController controller;

  @override
  void initState() {
    controller = TextEditingController(text: count.toString());
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isCyber = ref.read(themeProvider).usesCyberPalette;
    final Widget page = GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        // 壁纸包页面底色恒透明；主题版：赛博透明 / 其它外观用主题默认底色
        backgroundColor: wallpaperMode
            ? Colors.transparent
            : (ref.watch(themeProvider).themeColor.scaffoldBg()),
        resizeToAvoidBottomInset: false,
        appBar: QlAppBar(
          canBack: true,
          actions: [
            CommitButton(
              onTap: () {
                commit(context);
              },
            ),
          ],
          title: "修改多账号登录最大个数",
        ),
        body: KeyboardAvoidingView(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TitleWidget("设置最大个数:当前($count个)"),
                const SizedBox(height: 15),
                // 输入框：壁纸包 GlassTextField；主题版 TextField（带可复制菜单）
                if (wallpaperMode)
                  GlassTextField(
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp("[0-9]")),
                    ],
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    hintText: "请输入你想要的个数",
                  )
                else
                  TextField(
                    contextMenuBuilder: copyableEditableTextMenu,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp("[0-9]")),
                    ],
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    decoration: const InputDecoration(hintText: "请输入你想要的个数"),
                    autofocus: false,
                  ),
                const SizedBox(height: 10),
                const Text(
                  "温馨提示:按需设置，如果你的手机性能有限，建议在系统设置中开启单实例模式",
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return isCyber ? CyberBackground(child: page) : page;
  }

  void commit(BuildContext context) {
    if (controller.text.isEmpty) {
      "请输入数字".toast();
      return;
    }
    int? result = int.tryParse(controller.text.toString());

    if (result == null) {
      "请输入数字".toast();
      return;
    }

    if (result < 5) {
      "请输入5以上的数字".toast();
      return;
    }

    showConfirmDialog(
      context,
      title: "温馨提示",
      content: "你设置了${controller.text}个最大登录数,确定吗?",
    ).then((confirmed) async {
      if (confirmed != true || !context.mounted) return;
      MultiAccountUserInfoViewModel.updateMaxAccount(
        int.tryParse(controller.text.toString()) ?? count,
      );
      _restartApp(context);
    });
  }

  void _restartApp(BuildContext context) {
    showConfirmDialog(
      context,
      title: '提示',
      content: '重启APP后，相关功能将会启用',
      cancelLabel: null,
      confirmLabel: '知道了',
    ).then((_) {
      if (mounted) setState(() {});
    });
  }
}
