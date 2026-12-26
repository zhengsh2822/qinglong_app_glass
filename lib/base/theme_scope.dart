import 'package:flutter/widgets.dart';
import 'package:qinglong_app/base/theme.dart';

/// 当前外观配色的作用域（挂在应用根部，见 main.dart 的 QlApp）。
///
/// 有 `ref` 的地方照常 `ref.watch(themeProvider).themeColor.xxx()`；没有 `ref` 的地方
/// （StatelessWidget、静态弹层函数）用 `context.themeColors.xxx()`。主题过渡动画期间
/// 作用域逐帧更新，依赖它的组件和用 ref 的组件看到的是同一份插值色。
class ThemeColorsScope extends InheritedWidget {
  const ThemeColorsScope({
    super.key,
    required this.colors,
    required super.child,
  });

  final ThemeColors colors;

  static ThemeColors of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ThemeColorsScope>();
    // 没挂作用域（单独 pump 组件的测试）时按浅色处理
    return scope?.colors ?? LightThemeColors();
  }

  @override
  bool updateShouldNotify(ThemeColorsScope oldWidget) =>
      oldWidget.colors != colors;
}

extension ThemeColorsContextX on BuildContext {
  /// 当前外观配色；令牌一律从这里取（`context.themeColors.titleText()`）
  ThemeColors get themeColors => ThemeColorsScope.of(this);
}
