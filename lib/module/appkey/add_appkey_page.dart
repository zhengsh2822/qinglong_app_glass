import 'package:material_ui/material_ui.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/utils/extension.dart';

import '../../base/commit_button.dart';
import '../../base/ql_app_bar.dart';
import '../../base/single_account_page.dart';
import '../../base/ui/keyboard_inset.dart';
import '../../base/ui/scope_picker.dart';
import '../subscribe/add_subscribe_page.dart';

import 'package:qinglong_app/base/ui/app_card.dart';
import 'package:qinglong_app/base/ui/app_text_field.dart';

/// 表单左右留白（页面私有令牌，ADR-0009）：壁纸模式 16（壁纸版写法），其它外观 15（主题版写法）
final AppToken<double> _formHPadding = AppToken(
  light: (c) => 15,
  white: (c) => 15,
  cyber: (c) => 15,
  wallpaper: (c) => 16,
);

class AddAppKeyPage extends ConsumerStatefulWidget {
  final Map<String, dynamic> bean;

  const AddAppKeyPage({super.key, required this.bean});

  @override
  ConsumerState<AddAppKeyPage> createState() => _AddAppKeyPageState();
}

class _AddAppKeyPageState extends ConsumerState<AddAppKeyPage> {
  final TextEditingController _nameController = TextEditingController();

  /// 已选 scope key 集合（与共享 ScopePicker 直接双向同步）。
  late Set<String> _selectedScopes;

  @override
  void initState() {
    super.initState();
    if (widget.bean.isEmpty) {
      _selectedScopes = <String>{'crons'};
    } else {
      _nameController.text = widget.bean["name"] ?? "";
      final dynamic raw = widget.bean["scopes"];
      _selectedScopes = <String>{
        if (raw is List)
          for (final e in raw)
            if (e.toString().isNotEmpty) e.toString(),
      };
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final double formHPadding = theme.themeColor.resolve(_formHPadding);

    // 页面内容四种外观共用。壁纸模式在 body 里垫 GlassPageBackground（壁纸版写法），其它外观不垫（主题版写法）
    final Widget content = SingleChildScrollView(
      primary: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            // 左右留白按外观取页面私有令牌 _formHPadding（壁纸模式 16，其它外观 15）
            padding: EdgeInsets.symmetric(horizontal: formHPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 15),
                const TitleWidget("名称", required: true),
                const SizedBox(height: 10),
                // 壁纸模式：GlassTextField（内置可复制菜单）；其它外观：主题版的裸 TextField
                AppTextField(
                  controller: _nameController,
                  hintText: "请输入名称",
                  maxLines: 3,
                  minLines: 1,
                  textAlignVertical: TextAlignVertical.center,
                ),
              ],
            ),
          ),
          Padding(
            // 左右留白按外观取页面私有令牌 _formHPadding（壁纸模式 16，其它外观 15）
            padding: EdgeInsets.symmetric(horizontal: formHPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 15),
                const TitleWidget("权限", required: true),
                const SizedBox(height: 10),
                // 与 AI 设置「应用授权」共用同一个 ScopePicker，布局与行为完全一致
                ScopePicker(
                  selected: _selectedScopes,
                  onChanged: (Set<String> next) =>
                      setState(() => _selectedScopes = Set<String>.from(next)),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: QlAppBar(
        canBack: true,
        actions: [
          CommitButton(
            onTap: () {
              commit();
            },
          ),
        ],
        title: (widget.bean.containsKey("_id") || widget.bean.containsKey("id"))
            ? "编辑应用"
            : "新增应用",
      ),
      // 与主题版一致：无卡片平铺，字段宽度 = 屏宽-32（左右留白16），
      // 与内容/标签数量无关，天然固定宽度（杜绝自适应宽窄不一）
      body: KeyboardAvoidingView(child: AppPageBackground(child: content)),
    );
  }

  void commit() async {
    if (_nameController.text.isEmpty) {
      "请输入名称".toast();
      return;
    }
    // system 为面板内置应用专用名称（服务端 2.25 禁止创建/编辑为 system）
    if (_nameController.text.trim() == 'system') {
      "应用名称不能为 system".toast();
      return;
    }

    final List<String> scopes = <String>[
      for (final s in _selectedScopes)
        if (s != 'apps') s,
    ];
    if (scopes.isEmpty) {
      "请选择权限".toast();
      return;
    }

    EasyLoading.show(status: "提交中");

    HttpResponse<NullResponse> response;

    Map<String, dynamic> data = {
      "name": _nameController.getTextOrDefault(),
      "scopes": scopes,
    };
    if (widget.bean.containsKey("_id") || widget.bean.containsKey("id")) {
      if (widget.bean.containsKey("_id")) {
        data["_id"] = widget.bean["_id"];
      } else {
        data["id"] = widget.bean["id"];
      }

      response = await SingleAccountPageState.ofApi(context).updateAppKey(data);
    } else {
      response = await SingleAccountPageState.ofApi(context).addAppKey(data);
    }
    EasyLoading.dismiss();
    if (!mounted) return;

    if (response.success) {
      final bool editing =
          widget.bean.containsKey("_id") || widget.bean.containsKey("id");
      if (editing) {
        // 编辑：留在本页；新增：返回列表
        "保存成功".toast();
      } else {
        Navigator.of(context).pop(true);
      }
    } else {
      response.message?.toast();
    }
  }
}
