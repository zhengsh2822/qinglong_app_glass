import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/commit_button.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/ui/glass_text_field.dart';
import 'package:qinglong_app/base/ui/keyboard_inset.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/ui/selector_sheet.dart';
import 'package:qinglong_app/module/others/dependencies/dependency_viewmodel.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/base/ui/copyable_selectable_text.dart';
import 'package:qinglong_app/base/ui/app_card.dart';

class AddDependencyPage extends ConsumerStatefulWidget {
  const AddDependencyPage({super.key});

  @override
  ConsumerState<AddDependencyPage> createState() => _AddDependencyPageState();
}

class _AddDependencyPageState extends ConsumerState<AddDependencyPage> {
  final TextEditingController _nameController = TextEditingController();

  DepedencyEnum depedencyType = DepedencyEnum.nodeJs;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 页面内容两包共用。壁纸包在 body 里垫 GlassPageBackground（壁纸版写法），主题包不垫（主题版写法）
    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              const Text("依赖类型", style: TextStyle(fontSize: 16)),
              const SizedBox(height: 10),
              // 依赖类型选择：改用弹窗选择器（与 push_setting_page 风格一致）
              SelectorFieldCard(
                hintText: "请选择依赖类型",
                currentValue: depedencyType.label,
                emptyHint: "请选择",
                onTap: () async {
                  final options = DepedencyEnum.values
                      .map(
                        (e) => SelectorOption<DepedencyEnum>(
                          value: e,
                          label: e.label,
                        ),
                      )
                      .toList();
                  await showSelectorSheet<DepedencyEnum>(
                    context: context,
                    title: "选择依赖类型",
                    options: options,
                    selectedValue: depedencyType,
                    onSelected: (value) {
                      if (mounted) {
                        setState(() {
                          depedencyType = value;
                        });
                      }
                    },
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              const Text("名称", style: TextStyle(fontSize: 16)),
              const SizedBox(height: 10),
              wallpaperMode
                  ? GlassTextField(
                      controller: _nameController,
                      maxLines: 10,
                      minLines: 1,
                      hintText: "请输入名称多个依赖换行添加",
                      autofocus: false,
                    )
                  : TextField(
                      contextMenuBuilder: copyableEditableTextMenu,
                      controller: _nameController,
                      maxLines: 10,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: "请输入名称多个依赖换行添加",
                      ),
                      autofocus: false,
                    ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: QlAppBar(
        canBack: true,
        title: "新增依赖",
        actions: [
          CommitButton(
            onTap: () {
              submit();
            },
          ),
        ],
      ),
      body: KeyboardAvoidingView(child: AppPageBackground(child: content)),
    );
  }

  void submit() async {
    try {
      if (_nameController.text.isEmpty) {
        "依赖名称不能为空".toast();
        return;
      }

      List<Map<String, dynamic>> list = [];

      List<String> names = _nameController.text.split("\n");
      list.addAll(
        names.map((e) => {"name": e, "type": depedencyType.index}).toList(),
      );
      await EasyLoading.show(status: " 提交中");
      if (!mounted) return;
      HttpResponse<String> response = await SingleAccountPageState.ofApi(
        context,
      ).addDependency(list);

      await EasyLoading.dismiss();
      if (!mounted) return;
      if (response.success) {
        Map<String, dynamic> data = {};

        if (response.bean != null) {
          var list = jsonDecode(response.bean!) as List<dynamic>;
          if (list.isNotEmpty && list.length == 1) {
            data = (list[0] as Map<String, dynamic>);
          } else {
            "新增成功".toast();
          }
        }
        Navigator.of(context).pop(data);
      } else {
        response.message?.toast();
      }
    } catch (e) {
      EasyLoading.dismiss();
    }
  }
}
