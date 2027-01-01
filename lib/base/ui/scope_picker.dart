import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_text_field.dart';
import 'package:qinglong_app/base/ui/section_note.dart';
import 'package:qinglong_app/base/ui/selectable_chip.dart';
import 'package:qinglong_app/utils/extension.dart';

/// 一个预设权限项：[key] 为青龙 scope 值，[label] 为展示中文名。
class ScopeOption {
  final String key;
  final String label;

  const ScopeOption({required this.key, required this.label});

  bool get isReadOnly => key.endsWith(':read');
}

/// 预设权限唯一数据源（顺序即应用设置编辑页截图顺序）：
/// - 前 9 项完整权限平铺（自适应 3 列）；
/// - 后 8 项只读权限平铺（自适应 2 列，青龙面板无 system:read，故不含「系统信息（只读）」）。
/// `AppKeyViewModel.getScopeNames/getScopeKeys` 与 `ScopePicker` 都从这里取映射，禁止各写一份。
const List<ScopeOption> kScopeOptions = <ScopeOption>[
  ScopeOption(key: 'crons', label: '定时任务'),
  ScopeOption(key: 'envs', label: '环境变量'),
  ScopeOption(key: 'configs', label: '配置文件'),
  ScopeOption(key: 'scripts', label: '脚本管理'),
  ScopeOption(key: 'logs', label: '任务日志'),
  ScopeOption(key: 'dependencies', label: '依赖管理'),
  ScopeOption(key: 'subscriptions', label: '订阅管理'),
  ScopeOption(key: 'system', label: '系统信息'),
  ScopeOption(key: 'dashboard', label: '仪表盘'),
  ScopeOption(key: 'crons:read', label: '定时任务（只读）'),
  ScopeOption(key: 'envs:read', label: '环境变量（只读）'),
  ScopeOption(key: 'configs:read', label: '配置文件（只读）'),
  ScopeOption(key: 'scripts:read', label: '脚本管理（只读）'),
  ScopeOption(key: 'logs:read', label: '任务日志（只读）'),
  ScopeOption(key: 'dependencies:read', label: '依赖管理（只读）'),
  ScopeOption(key: 'subscriptions:read', label: '订阅管理（只读）'),
  ScopeOption(key: 'dashboard:read', label: '仪表盘（只读）'),
];

/// 共享的应用授权 scope 选择器（AI 设置「应用授权」与「应用设置编辑」两页共用）。
///
/// 布局与「应用设置编辑」权限区一致：完整权限 Wrap + 只读权限 Wrap + 自定义权限输入/添加行 + 自定义标签。
/// - 只传 [selected]/[onChanged] 即为纯选择器（与截图一致，无多余说明）；
/// - 传 [description] 时只在顶部显示一句简洁功能说明，不展示逐项说明或原始 key 汇总长串。
class ScopePicker extends ConsumerStatefulWidget {
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// 可选的一句话功能说明；null 或空串不显示。
  final String? description;

  const ScopePicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.description,
  });

  @override
  ConsumerState<ScopePicker> createState() => _ScopePickerState();
}

class _ScopePickerState extends ConsumerState<ScopePicker> {
  final TextEditingController _custom = TextEditingController();

  /// AI 内置默认 scopes 中历史存在 `system:read`（工具 `server_status` 所需 key）。
  /// 面板预设项只有 `system`，这里把它归入「系统信息」展示并在取消时一并清理，
  /// 避免老配置多出一条裸 `system:read` 自定义标签。
  Set<String> get _knownKeys => <String>{
    for (final ScopeOption o in kScopeOptions) o.key,
    'system:read',
  };

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _emit(Set<String> next) => widget.onChanged(next);

  bool _isSelected(String key) {
    if (key == 'system') {
      return widget.selected.contains('system') ||
          widget.selected.contains('system:read');
    }
    return widget.selected.contains(key);
  }

  void _toggle(ScopeOption option, bool value) {
    final Set<String> next = Set<String>.from(widget.selected);
    final String key = option.key;
    if (value) {
      // 读写与只读互斥：选中完整权限移除对应 :read，选中只读移除完整权限
      if (option.isReadOnly) {
        next.remove(key.substring(0, key.length - ':read'.length));
      } else {
        next.remove('$key:read');
      }
      next.add(key);
    } else {
      next.remove(key);
      if (key == 'system') {
        next.remove('system:read');
      }
    }
    _emit(next);
  }

  void _addCustom() {
    final String key = _custom.text.trim();
    if (key.isEmpty) return;
    if (!RegExp(r'^[a-zA-Z0-9_:-]+$').hasMatch(key)) {
      'scope key 只能包含字母、数字、下划线、冒号或连字符'.toast();
      return;
    }
    if (key == 'apps') {
      '青龙 2.25 起不再支持 apps 权限'.toast();
      return;
    }
    final Set<String> next = Set<String>.from(widget.selected)..add(key);
    _custom.clear();
    _emit(next);
  }

  void _removeCustom(String key) {
    final Set<String> next = Set<String>.from(widget.selected)..remove(key);
    _emit(next);
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(themeProvider);
    final Color accentColor = model.primaryColor;
    final Color titleColor = model.themeColor.titleColor();
    final FontWeight fw = FontWeight(ref.watch(textWeightProvider));

    final Set<String> known = _knownKeys;
    final List<String> customKeys =
        widget.selected.where((e) => !known.contains(e)).toList()..sort();
    final List<ScopeOption> fullOptions = kScopeOptions
        .where((ScopeOption o) => !o.isReadOnly)
        .toList();
    final List<ScopeOption> readOnlyOptions = kScopeOptions
        .where((ScopeOption o) => o.isReadOnly)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.description != null && widget.description!.isNotEmpty)
          SectionNote(text: widget.description!, bottomGap: 10),
        // 完整权限平铺（与 add_appkey_page 原 Wrap 参数一致）
        Wrap(
          runSpacing: 8,
          spacing: 8,
          children: [
            for (final ScopeOption o in fullOptions)
              SelectableChip(
                label: o.label,
                selected: _isSelected(o.key),
                onToggle: (bool value) => _toggle(o, value),
              ),
          ],
        ),
        const SizedBox(height: 10),
        // 只读权限平铺（文字更长自然形成截图中的两列布局）
        Wrap(
          runSpacing: 8,
          spacing: 8,
          children: [
            for (final ScopeOption o in readOnlyOptions)
              SelectableChip(
                label: o.label,
                selected: _isSelected(o.key),
                onToggle: (bool value) => _toggle(o, value),
              ),
          ],
        ),
        const SizedBox(height: 15),
        // 与 TitleWidget("自定义权限", required: false) 同字号/字重/颜色
        Text(
          '自定义权限',
          style: TextStyle(fontSize: 14, fontWeight: fw, color: titleColor),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                key: const ValueKey<String>('scope-picker-custom-input'),
                controller: _custom,
                hintText: '青龙新增的 scope key，如 subscriptions',
                maxLines: 1,
                minLines: 1,
                onSubmitted: (_) => _addCustom(),
                textInputAction: TextInputAction.done,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const ValueKey<String>('scope-picker-add-button'),
              onTap: _addCustom,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '添加',
                  style: TextStyle(fontSize: 13, color: accentColor),
                ),
              ),
            ),
          ],
        ),
        if (customKeys.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: customKeys.map((String s) {
              return GestureDetector(
                onTap: () => _removeCustom(s),
                child: Container(
                  padding: const EdgeInsets.only(
                    left: 10,
                    right: 6,
                    top: 4,
                    bottom: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s,
                        style: TextStyle(fontSize: 12, color: titleColor),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 14,
                        color: accentColor,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
