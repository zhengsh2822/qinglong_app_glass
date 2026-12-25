import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/language_utils.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';

import '../../code_editor/editor.dart';

class ScriptAddPage extends ConsumerStatefulWidget {
  final String title;
  final String path;

  const ScriptAddPage(this.title, this.path, {super.key});

  @override
  ConsumerState createState() => _ScriptAddPageState();
}

class _ScriptAddPageState extends ConsumerState<ScriptAddPage> {
  late String result;
  FocusNode focusNode = FocusNode();
  late String preResult;

  late CodeMirrorOptions options;
  EditorController? controller;

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    options = CodeMirrorOptions().copyWith(
      readOnly: false,
      mode: LanguageUtils.fromFileName(widget.title),
    );
    result = "## created by 青龙客户端${DateTime.now().toString()}\n\n";
    preResult = result;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: QlAppBar(
        canBack: true,
        backCall: () {
          FocusManager.instance.primaryFocus?.unfocus();

          if (preResult == result) {
            Navigator.of(context).pop();
          } else {
            showConfirmDialog(
              context,
              title: '温馨提示',
              // 文案：壁纸包多一个逗号（壁纸版原文）；主题包保持主题版原文
              content:
                  kWallpaperEdition
                      ? "你新增的内容还没用提交,确定退出吗?"
                      : '你新增的内容还没用提交确定退出吗?',
              danger: false,
            ).then((confirmed) {
              if (confirmed != true) return;
              if (!context.mounted) return;
              Navigator.of(context).pop();
            });
          }
        },
        title: '新增${widget.title}',
        actions: [
          CupertinoButton(
            color: Colors.transparent,
            padding: EdgeInsets.zero,
            onPressed: () async {
              try {
                await EasyLoading.show(status: " 提交中");
                if (!context.mounted) return;
                HttpResponse<NullResponse> response =
                    await SingleAccountPageState.ofApi(
                      context,
                    ).addScript(widget.title, widget.path, result);
                await EasyLoading.dismiss();
                if (!context.mounted) return;
                if (response.success) {
                  "提交成功".toast();
                  Navigator.of(context).pop(true);
                } else {
                  (response.message ?? "").toast();
                }
              } catch (e) {
                EasyLoading.dismiss();
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Center(
                child: Text(
                  "提交",
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).appBarTheme.iconTheme?.color,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Editor(
          options: options,
          onCreate: (val) {
            controller = val;
            controller?.setOptions(options);
            controller?.setValue(result);
          },
          onValue: (val) {
            result = val;
          },
        ),
      ),
    );
  }
}
