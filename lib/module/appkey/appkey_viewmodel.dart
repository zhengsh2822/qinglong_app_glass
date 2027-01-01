import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:qinglong_app/base/base_viewmodel.dart';
import 'package:qinglong_app/base/http/http.dart';
import 'package:qinglong_app/base/ui/scope_picker.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/utils/extension.dart';

class AppKeyViewModel extends BaseViewModel {
  List<Map<String, dynamic>> list = [];

  @override
  void retry(BuildContext context, {bool showLoading = true}) {
    loadData(context, showLoading);
  }

  Future<void> loadData(BuildContext context, [isLoading = true]) async {
    if (isLoading && list.isEmpty) {
      loading(notify: true);
    }

    HttpResponse<String> result =
        await SingleAccountPageState.ofApi(context).appKeys();

    if (result.success && result.bean != null) {
      list.clear();

      List<dynamic> tempList = jsonDecode(result.bean ?? "[]");

      if (tempList.isNotEmpty) {
        for (int i = 0; i < tempList.length; i++) {
          list.add(tempList[i] as Map<String, dynamic>);
        }
        success();
      } else {
        empty(notify: true);
      }
    } else {
      list.clear();
      if (result.code == 404) {
        failed(result.message, notify: true);
      } else {
        failed(result.message, notify: true);
      }
    }
  }

  Future<void> delAppKey(BuildContext context, dynamic id) async {
    HttpResponse<NullResponse> result = await SingleAccountPageState.ofApi(
      context,
    ).deleteAppKey([id]);
    if (!context.mounted) return;
    if (result.success) {
      "删除成功".toast();
      loadData(context, false);
    } else {
      failToast(result.message, notify: true);
    }
  }

  Future<void> resetAppKey(BuildContext context, dynamic id) async {
    HttpResponse<NullResponse> result = await SingleAccountPageState.ofApi(
      context,
    ).resetAppKey(id);
    if (!context.mounted) return;
    if (result.success) {
      "重置成功".toast();
      loadData(context, false);
    } else {
      failToast(result.message, notify: true);
    }
  }

  /// key/label 映射唯一来源为 base/ui/scope_picker.dart 的 [kScopeOptions]，
  /// 与 AI 设置「应用授权」共用同一映射，避免两份表逐渐漂移。
  static final Map<String, String> _keyToLabel = <String, String>{
    for (final ScopeOption o in kScopeOptions) o.key: o.label,
  };

  static final Map<String, String> _labelToKey = <String, String>{
    for (final ScopeOption o in kScopeOptions) o.label: o.key,
  };

  static List<String> getScopeNames(List<dynamic>? scopeKeys) {
    if (scopeKeys == null) return [];
    // 未识别的自定义 scope key 原样返回（保持原行为）
    return <String>[
      for (final e in scopeKeys) _keyToLabel[e.toString()] ?? e.toString(),
    ];
  }

  static List<String> getScopeKeys(List<String> scopeNames) {
    // 未识别的中文名沿用原返回值 ''（调用方兼容）
    return <String>[for (final e in scopeNames) _labelToKey[e] ?? ''];
  }
}
