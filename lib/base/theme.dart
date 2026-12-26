import 'dart:io';
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/utils/codeeditor_theme.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

var themeProvider = ChangeNotifierProvider((ref) => ThemeViewModel());

/// 全局字体粗细运行时状态（400/500/600/700，四档）
/// 持久化（spTextFontWeight）由 main.dart 统一读写，本 provider 仅承载运行时状态，
/// 业务页面 watch 它即可让主文字字重跟随全局调节。
final StateProvider<int> textWeightProvider = StateProvider<int>((ref) {
  return SpUtil.getInt(spTextFontWeight, defValue: 400);
});

/// 主题扩散动画进行中标记
///
/// 扩散遮罩自身完成视觉过渡，期间主框架 AnimatedTheme 需立即应用新主题
/// （duration = 0），避免再做 600ms 颜色插值造成双重过渡。
final StateProvider<bool> themeRevealActiveProvider = StateProvider<bool>(
  (ref) => false,
);

Color whiteColor = const Color(0xfff1f1f1);

int modeLight = 0;
int modeWhite = 1;
int modeDark = 2;
int modeCyber = 3;

// 主色 - 青色 (#00cccc) - Apple UI Design SKILL 配色
Color _primaryColor = const Color(0xFF00CCCC);

/// 非赛博（主题版）主字体默认色
const Color kThemePrimaryTextDefault = Color(0xFF1F1F1F);
/// 非赛博（主题版）次字体默认色
const Color kThemeSecondaryTextDefault = Color(0xFFA2A2A2);
/// 赛博主字体默认色
const Color kCyberPrimaryTextDefault = Color(0xFFF0F0F0);
/// 赛博次字体默认色
const Color kCyberSecondaryTextDefault = Color(0xFF8D8D8D);

/// 赛博外观的自定义主字色存储键（ADR-0007）
const String _cyberPrimaryTextKey = spCyberPrimaryTextColor;

/// 赛博外观的自定义次字色存储键（ADR-0007）
const String _cyberSecondaryTextKey = spCyberSecondaryTextColor;

/// 壁纸模式的自定义主字体颜色（ADR-0007：沿用壁纸版自己的键），未设置（-1）时回退到 [fallback]
Color _wallpaperPrimaryOf(Color fallback) =>
    _customOf(spPrimaryTextColor, fallback);

/// 壁纸模式的自定义次字体颜色（ADR-0007），未设置（-1）时回退到 [fallback]
Color _wallpaperSecondaryOf(Color fallback) =>
    _customOf(spSecondaryTextColor, fallback);

Color _customOf(String key, Color fallback) {
  final custom = SpUtil.getInt(key, defValue: -1);
  return custom >= 0 ? Color(custom) : fallback;
}

/// 自定义主字体颜色（赛博模式），未设置（-1）时回退到默认值
Color _customCyberPrimaryOf(Color fallback) {
  final custom = SpUtil.getInt(_cyberPrimaryTextKey, defValue: -1);
  return custom >= 0 ? Color(custom) : fallback;
}

/// 自定义次字体颜色（赛博模式），未设置（-1）时回退到默认值
Color _customCyberSecondaryOf(Color fallback) {
  final custom = SpUtil.getInt(_cyberSecondaryTextKey, defValue: -1);
  return custom >= 0 ? Color(custom) : fallback;
}

/// 自定义主字体颜色（非赛博/主题版），未设置（-1）时回退到默认值
Color _customThemePrimaryOf(Color fallback) {
  final custom = SpUtil.getInt(spThemePrimaryTextColor, defValue: -1);
  return custom >= 0 ? Color(custom) : fallback;
}

/// 自定义次字体颜色（非赛博/主题版），未设置（-1）时回退到默认值
Color _customThemeSecondaryOf(Color fallback) {
  final custom = SpUtil.getInt(spThemeSecondaryTextColor, defValue: -1);
  return custom >= 0 ? Color(custom) : fallback;
}

/// 系统栏（状态栏 + 导航栏）样式：底色一律透明（配合 edgeToEdge），图标明暗按外观取——
/// 深色底的外观（赛博、旧深色、壁纸模式）用浅色图标，浅色、白色外观用深色图标。
SystemUiOverlayStyle systemUiOverlayStyleFor(int mode) {
  final bool lightIcons =
      mode == modeDark || mode == modeCyber || mode == modeWallpaper;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: lightIcons ? Brightness.light : Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: lightIcons
        ? Brightness.light
        : Brightness.dark,
  );
}

/// 启动瞬间（主题层还没建好）用的外观值：跟随系统时按系统明暗，否则读存储里的外观值。
/// 只用来先设一次系统栏图标明暗、同步全局外观镜像，主题层建好后以 ThemeViewModel 为准。
/// 调用方要先执行 `migrateAppearanceOnLaunch()`（appearance.dart）。
int initialThemeMode() {
  if (SpUtil.getBool(spThemeFollowSystem, defValue: false)) {
    return ThemeViewModel.systemThemeModeOf();
  }
  return SpUtil.getInt(spThemeStyle, defValue: modeCyber);
}

class ThemeViewModel extends ChangeNotifier {
  late ThemeData currentTheme;

  int _themeMode = modeLight;

  // ===== 主题切换颜色插值（平滑过渡，对齐 demos/theme_transition_demo）=====
  // 切换时 themeColor / primaryColor 从旧值 _from* 平滑过渡到新值 _to*
  // 用 SchedulerBinding.frame 自驱帧回调（无需 TickerProvider vsync）
  static const Duration _animDuration = Duration(milliseconds: 600);
  static const Curve _animCurve = Curves.easeInOutCubic;
  ThemeColors _fromColors = LightThemeColors();
  ThemeColors _toColors = LightThemeColors();
  Color _fromPrimary = _primaryColor;
  Color _toPrimary = _primaryColor;
  double _animValue = 1.0; // 0..1 动画进度；1 = 达到 _to*（静止态）
  bool _animating = false;
  DateTime? _animStart;

  /// 当前生效的 themeColor：动画期间返回 from→to 的插值色
  ThemeColors get themeColor {
    if (!_animating) return _toColors;
    final t = _animCurve.transform(_animValue);
    if (t >= 1.0) return _toColors;
    return _LerpThemeColors(_fromColors, _toColors, t);
  }

  /// 当前生效的主色：动画期间返回 from→to 的插值色
  Color get primaryColor =>
      !_animating
          ? _toPrimary
          : (Color.lerp(_fromPrimary, _toPrimary, _animCurve.transform(_animValue)))!;

  /// 每帧自驱动画（SchedulerBinding 帧回调，无需 vsync）
  void _scheduleFrame() {
    SchedulerBinding.instance.scheduleFrameCallback(_onFrame);
  }

  void _onFrame(Duration _) {
    if (!_animating || _animStart == null) return;
    final elapsed = DateTime.now().difference(_animStart!);
    final p = (elapsed.inMicroseconds / _animDuration.inMicroseconds).clamp(0.0, 1.0);
    if (p >= 1.0) {
      _animating = false;
      _animValue = 1.0;
    } else {
      _animValue = p;
    }
    if (_animating) _scheduleFrame();
    notifyListeners();
  }

  /// 触发一次 0→1 的主题过渡动画（from=当前目标色，to=新目标色）
  void _startTransition(ThemeColors newColors, Color newPrimary) {
    _fromColors = _toColors;
    _fromPrimary = _toPrimary;
    _toColors = newColors;
    _toPrimary = newPrimary;
    _animValue = 0;
    _animating = true;
    _animStart = DateTime.now();
    _scheduleFrame();
  }

  void _setFinal(ThemeColors newColors, Color newPrimary) {
    _toColors = newColors;
    _toPrimary = newPrimary;
    _fromColors = newColors;
    _fromPrimary = newPrimary;
    _animValue = 1.0;
    _animating = false;
  }

  // 兼容旧引用：主文字色 / 次要文字色
  // 支持用户自定义颜色（字体设置页面设置），未设置（-1）时用默认主题色
  // 赛博/非赛博独立存储，按当前主题返回对应的自定义颜色
  /// 当前是否壁纸模式（ADR-0002：壁纸背景 + 玻璃外壳 + 深色配色）
  bool get isWallpaper => _themeMode == modeWallpaper;

  /// 当前是否赛博配色（赛博或壁纸模式——壁纸模式恒为深色配色）。
  /// 过渡期给页面里原来的 `themeMode == modeCyber` 判断用；页面收敛完成后由统一入口和令牌取代。
  bool get usesCyberPalette =>
      _themeMode == modeCyber || _themeMode == modeWallpaper;

  /// 当前是否「深色那一侧」的外观（赛博 / 壁纸模式）：自定义字色读写这一侧的键
  bool get _isDarkSideNow => usesCyberPalette;

  /// 深色那一侧的自定义主字色键（ADR-0007）：壁纸模式沿用壁纸版的键，赛博用主题版的键
  String get _darkPrimaryTextKey =>
      _themeMode == modeWallpaper ? spPrimaryTextColor : _cyberPrimaryTextKey;

  /// 深色那一侧的自定义次字色键（ADR-0007）：同上
  String get _darkSecondaryTextKey =>
      _themeMode == modeWallpaper
          ? spSecondaryTextColor
          : _cyberSecondaryTextKey;

  Color get customPrimaryTextColor {
    final custom = SpUtil.getInt(
          _isDarkSideNow ? _darkPrimaryTextKey : spThemePrimaryTextColor,
          defValue: -1,
        );
    return custom >= 0 ? Color(custom) : themeColor.titleColor();
  }
  Color get customSecondaryTextColor {
    final custom = SpUtil.getInt(
          _isDarkSideNow ? _darkSecondaryTextKey : spThemeSecondaryTextColor,
          defValue: -1,
        );
    return custom >= 0 ? Color(custom) : themeColor.descColor();
  }

  /// 当前自定义主字体色（未设置为 null）
  Color? get primaryTextColor =>
      _readCustom(_isDarkSideNow ? _darkPrimaryTextKey : spThemePrimaryTextColor);
  /// 当前自定义次字体色（未设置为 null）
  Color? get secondaryTextColor =>
      _readCustom(_isDarkSideNow ? _darkSecondaryTextKey : spThemeSecondaryTextColor);

  // —— 赛博模式颜色（供字体设置页独立读写）——
  Color? get cyberPrimaryTextColor =>
      _readCustom(_darkPrimaryTextKey);
  Color? get cyberSecondaryTextColor =>
      _readCustom(_darkSecondaryTextKey);
  void setCyberPrimaryTextColor(Color? color) {
    SpUtil.putInt(_darkPrimaryTextKey, color?.toARGB32() ?? -1);
    notifyListeners();
  }
  void setCyberSecondaryTextColor(Color? color) {
    SpUtil.putInt(_darkSecondaryTextKey, color?.toARGB32() ?? -1);
    notifyListeners();
  }

  // —— 非赛博（主题版）颜色（供字体设置页独立读写）——
  Color? get themePrimaryTextColor =>
      _readCustom(spThemePrimaryTextColor);
  Color? get themeSecondaryTextColor =>
      _readCustom(spThemeSecondaryTextColor);
  void setThemePrimaryTextColor(Color? color) {
    SpUtil.putInt(spThemePrimaryTextColor, color?.toARGB32() ?? -1);
    notifyListeners();
  }
  void setThemeSecondaryTextColor(Color? color) {
    SpUtil.putInt(spThemeSecondaryTextColor, color?.toARGB32() ?? -1);
    notifyListeners();
  }

  Color? _readCustom(String key) {
    final custom = SpUtil.getInt(key, defValue: -1);
    return custom >= 0 ? Color(custom) : null;
  }

  /// 设置当前主题对应的主字体颜色（null 表示恢复默认），notifyListeners 让全局 rebuild
  void setCustomPrimaryTextColor(Color? color) {
    if (_isDarkSideNow) {
      setCyberPrimaryTextColor(color);
    } else {
      setThemePrimaryTextColor(color);
    }
  }

  /// 设置当前主题对应的次字体颜色（null 表示恢复默认），notifyListeners 让全局 rebuild
  void setCustomSecondaryTextColor(Color? color) {
    if (_isDarkSideNow) {
      setCyberSecondaryTextColor(color);
    } else {
      setThemeSecondaryTextColor(color);
    }
  }

  /// 外部改了 SP 之后让全局主题重建（壁纸包的模糊调节页在改完模糊值后调用）。
  /// notifyListeners 是 protected，只能在类内调用。
  void refresh() {
    notifyListeners();
  }

  ThemeViewModel() {
    if (SpUtil.getBool(spThemeFollowSystem, defValue: false)) {
      changeThemeWithSystemStatus();
    } else {
      _themeMode = SpUtil.getInt(spThemeStyle, defValue: modeCyber);
    }

    changeThemeReal(_themeMode, false);
  }

  /// 跟随系统时应使用的主题：暗色 → 赛博；亮色 → VIP 白色 / 普通浅色
  int get systemThemeMode => systemThemeModeOf();

  /// 同 [systemThemeMode]，不依赖实例：启动瞬间（主题层还没建好）设系统栏图标明暗时用
  static int systemThemeModeOf() {
    if (PlatformDispatcher.instance.platformBrightness == Brightness.dark) {
      return modeCyber;
    }
    return SpUtil.getInt(spVIP, defValue: typeNormal) != typeNormal
        ? modeWhite
        : modeLight;
  }

  void changeThemeWithSystemStatus([bool must = true]) {
    // 壁纸模式恒为深色，不跟随系统明暗变化（ADR-0002）；开启「跟随系统」时会先离开壁纸模式
    if (_themeMode == modeWallpaper) {
      return;
    }
    if (SpUtil.getBool(spThemeFollowSystem, defValue: false) == false) return;
    final int theme = systemThemeMode;
    if (!must && _themeMode == theme) return;
    changeThemeReal(theme);
  }

  void changeTheme(int themeMode) {
    if (_themeMode == themeMode) return;
    changeThemeReal(themeMode);
  }

  void changeThemeReal(int themeMode, [bool notify = true]) {
    _themeMode = themeMode;
    SpUtil.putInt(spThemeStyle, _themeMode);
    // 同步全局外观镜像：拿不到 ref 的代码（路由工厂、令牌 getter）读它
    appearanceMode.value = _themeMode;
    ThemeData newTheme;
    ThemeColors newColors;
    Color newPrimary;
    if (_themeMode == modeLight) {
      newTheme = getLightTheme();
      newColors = LightThemeColors();
      newPrimary = _primaryColor;
    } else if (_themeMode == modeDark) {
      // 黑色主题模式已合并为赛博模式，老用户存储的 modeDark 值也走赛博主题
      newTheme = getCyberTheme();
      newColors = CyberThemeColors();
      newPrimary = CyberColors.cyan;
    } else if (_themeMode == modeCyber) {
      newTheme = getCyberTheme();
      newColors = CyberThemeColors();
      newPrimary = CyberColors.cyan;
    } else if (_themeMode == modeWallpaper) {
      // 壁纸模式：赛博配色 + 透明底色，让根部壁纸层透出来（ADR-0002）
      newTheme = getWallpaperTheme();
      newColors = WallpaperThemeColors();
      newPrimary = CyberColors.cyan;
    } else {
      newTheme = getWhiteTheme();
      newColors = WhiteThemeColors();
      newPrimary = _primaryColor;
    }
    currentTheme = newTheme;
    if (Platform.isAndroid) {
      // 两个包统一：状态栏和导航栏都透明（edgeToEdge），图标明暗按当前外观取
      SystemChrome.setSystemUIOverlayStyle(systemUiOverlayStyleFor(_themeMode));
    }
    if (notify) {
      _startTransition(newColors, newPrimary);
      notifyListeners();
    } else {
      _setFinal(newColors, newPrimary);
    }
  }

  get themeMode => _themeMode;

  /// 立即切换主题（无 600ms 颜色插值），供圆形扩散动画使用
  ///
  /// 与 [changeTheme] 的区别：直接落最终色并通知，视觉过渡交由扩散遮罩完成。
  void changeThemeInstant(int themeMode) {
    if (_themeMode == themeMode) return;
    changeThemeReal(themeMode, false);
    notifyListeners();
  }

  ThemeData getWhiteTheme() {
    return ThemeData.light().copyWith(
      textTheme: ThemeData.light().textTheme.apply(fontFamily: 'MiSans'),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      brightness: Brightness.light,
      primaryColor: _primaryColor,
      splashColor: Colors.transparent,
      colorScheme: ColorScheme.light(
        secondary: _primaryColor,
        primary: _primaryColor,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppleColors.radiusSmall),
        ),
      ),
      scaffoldBackgroundColor: AppleColors.bgPrimary,
      dividerColor: const Color(0xFFE5E5EA),
      dividerTheme: const DividerThemeData(color: Color(0xFFE5E5EA)),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: const TextStyle(
          fontSize: 17,
          color: AppleColors.textTertiary,
        ),
        labelStyle: TextStyle(color: _primaryColor, fontSize: 15),
        isDense: true,
        // Apple 胶囊形输入框：圆角24，水平16/垂直12
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppleColors.spaceMd,
          vertical: 12,
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _primaryColor, width: 2),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: AppleColors.bgPrimary,
        titleTextStyle: const TextStyle(
          color: AppleColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        toolbarTextStyle: TextStyle(color: _primaryColor),
        iconTheme: IconThemeData(color: _primaryColor),
        actionsIconTheme: IconThemeData(color: _primaryColor),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: _primaryColor,
        unselectedItemColor: AppleColors.textSecondary,
        backgroundColor: AppleColors.bgPrimary,
        elevation: 0,
      ),
      buttonTheme: ButtonThemeData(
        buttonColor: _primaryColor,
        textTheme: ButtonTextTheme.primary,
        shape: appCornerBorder(radius: AppleColors.radiusButton),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
          side: BorderSide(color: _primaryColor, width: 1),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: _primaryColor),
      tabBarTheme: TabBarThemeData(
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        unselectedLabelStyle: const TextStyle(fontSize: 15),
        labelColor: _primaryColor,
        unselectedLabelColor: AppleColors.textSecondary,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: _primaryColor, width: 2),
        ),
      ),
      hintColor: AppleColors.textTertiary,
      checkboxTheme: CheckboxThemeData(
        checkColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.black;
        }),
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return _primaryColor;
          }
          return Colors.transparent;
        }),
      ),
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: _primaryColor,
        scaffoldBackgroundColor: AppleColors.bgSecondary,
        // 全局修复：CupertinoButton 内部默认使用 CupertinoSystemText 且 inherit:false，
        // 会覆盖子文本的 fontFamily，导致文字回退到系统字体（非 MiSans），字重映射异常（w500/w600 都渲染成 Bold）
        // 这里显式改为 MiSans，让所有 CupertinoButton 内文字跟随全局字体与字重设置
        textTheme: const CupertinoTextThemeData(
          actionTextStyle: TextStyle(fontFamily: 'MiSans'),
          actionSmallTextStyle: TextStyle(fontFamily: 'MiSans'),
        ),
      ),
    );
  }

  ThemeData getLightTheme() {
    return ThemeData.light().copyWith(
      textTheme: ThemeData.light().textTheme.apply(fontFamily: 'MiSans'),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      brightness: Brightness.light,
      primaryColor: _primaryColor,
      splashColor: Colors.transparent,
      colorScheme: ColorScheme.light(
        secondary: _primaryColor,
        primary: _primaryColor,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: Colors.white,
        foregroundColor: _primaryColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppleColors.radiusSmall),
        ),
      ),
      scaffoldBackgroundColor: AppleColors.bgPage,
      dividerColor: const Color(0xFFE5E5EA),
      dividerTheme: const DividerThemeData(color: Color(0xFFE5E5EA)),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: const TextStyle(
          fontSize: 17,
          color: AppleColors.textTertiary,
        ),
        labelStyle: TextStyle(color: _primaryColor, fontSize: 15),
        isDense: true,
        // Apple 胶囊形输入框：圆角24，水平16/垂直12
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppleColors.spaceMd,
          vertical: 12,
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: _primaryColor, width: 2),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          borderRadius: BorderRadius.circular(AppleColors.radiusInput),
        ),
      ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        backgroundColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        toolbarTextStyle: TextStyle(color: Colors.white),
        iconTheme: IconThemeData(color: Colors.white),
        actionsIconTheme: IconThemeData(color: Colors.white),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: _primaryColor,
        unselectedItemColor: AppleColors.textSecondary,
        backgroundColor: AppleColors.bgPrimary,
        elevation: 0,
      ),
      buttonTheme: ButtonThemeData(
        buttonColor: _primaryColor,
        textTheme: ButtonTextTheme.primary,
        shape: appCornerBorder(radius: AppleColors.radiusButton),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
          side: BorderSide(color: _primaryColor, width: 1),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: AppleColors.spaceLg,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppleColors.radiusButton),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: _primaryColor),
      tabBarTheme: TabBarThemeData(
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        unselectedLabelStyle: const TextStyle(fontSize: 15),
        labelColor: _primaryColor,
        unselectedLabelColor: AppleColors.textSecondary,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: _primaryColor, width: 2),
        ),
      ),
      hintColor: AppleColors.textTertiary,
      checkboxTheme: CheckboxThemeData(
        checkColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.black;
        }),
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return _primaryColor;
          }
          return Colors.transparent;
        }),
      ),
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: _primaryColor,
        scaffoldBackgroundColor: AppleColors.bgSecondary,
        textTheme: const CupertinoTextThemeData(
          actionTextStyle: TextStyle(fontFamily: 'MiSans'),
          actionSmallTextStyle: TextStyle(fontFamily: 'MiSans'),
        ),
      ),
    );
  }

  ThemeData getDartTheme() {
    return ThemeData.dark().copyWith(
      textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'MiSans'),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashColor: Colors.transparent,
      dividerColor: const Color(0xff444444),
      canvasColor: const Color(0xff1a1a1a),
      dividerTheme: const DividerThemeData(color: Color(0xff444444)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData().copyWith(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      brightness: Brightness.dark,
      primaryColor: const Color(0xffffffff),
      scaffoldBackgroundColor: const Color(0xff111111),
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: const Color(0xff111111),
        titleTextStyle: const TextStyle(
          color: Color(0xffffffff),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        toolbarTextStyle: TextStyle(color: _primaryColor),
        iconTheme: IconThemeData(color: _primaryColor),
        actionsIconTheme: IconThemeData(color: _primaryColor),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: _primaryColor,
        backgroundColor: const Color(0x991B1B1B),
        elevation: 0,
      ),
      hintColor: const Color(0xffBBBBBB),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: const TextStyle(fontSize: 14, color: Color(0xffBBBBBB)),
        labelStyle: TextStyle(color: _primaryColor, fontSize: 14),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: primaryColor, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xff999999), width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xff999999), width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xff999999), width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelStyle: TextStyle(fontSize: 14),
        unselectedLabelStyle: TextStyle(fontSize: 14),
        labelColor: Color(0xffffffff),
        unselectedLabelColor: Color(0xff999999),
      ),
      colorScheme: ColorScheme.dark(
        secondary: _primaryColor,
        primary: _primaryColor,
      ),
      checkboxTheme: CheckboxThemeData(
        checkColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return Colors.white;
        }),
      ),
      cupertinoOverrideTheme: const NoDefaultCupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: Color(0xffffffff),
        scaffoldBackgroundColor: Colors.black,
        textTheme: CupertinoTextThemeData(
          actionTextStyle: TextStyle(fontFamily: 'MiSans'),
          actionSmallTextStyle: TextStyle(fontFamily: 'MiSans'),
        ),
      ),
    );
  }

  /// 赛博终端主题（赛博外观的取值）
  ThemeData getCyberTheme() => _buildCyberTheme(wallpaper: false);

  /// 壁纸模式的主题：赛博配色，但各处底色透明，让根部壁纸层透出来（壁纸版写法）
  ThemeData getWallpaperTheme() => _buildCyberTheme(wallpaper: true);

  ThemeData _buildCyberTheme({required bool wallpaper}) {
    // 壁纸模式：文字跟随壁纸版的自定义字色键；赛博：正文 #F0F0F0、标题固定纯白
    final Color bodyText =
        wallpaper ? _wallpaperPrimaryOf(const Color(0xFFFFFFFF)) : kCyberPrimaryTextDefault;
    final Color hintText =
        wallpaper
            ? _wallpaperSecondaryOf(const Color(0xFF9A9A9A))
            : CyberColors.hintGray;
    return ThemeData.dark().copyWith(
      // 没单独指定颜色的文字（输入框文字、系统组件内文字等）走这套：Material
      // 默认深色文字是 #E6E0E9，带淡紫，这里改成中性白
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: 'MiSans',
        bodyColor: bodyText,
        displayColor: bodyText,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashColor: Colors.transparent,
      dividerColor: CyberColors.borderGlow,
      canvasColor: wallpaper ? Colors.transparent : CyberColors.bg,
      dividerTheme: const DividerThemeData(color: CyberColors.borderGlow),
      floatingActionButtonTheme: const FloatingActionButtonThemeData().copyWith(
        backgroundColor: CyberColors.cyan,
        foregroundColor: CyberColors.bg,
      ),
      brightness: Brightness.dark,
      primaryColor: CyberColors.cyan,
      scaffoldBackgroundColor: wallpaper ? Colors.transparent : CyberColors.bg,
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: Colors.transparent,
        // 赛博模式顶部大标题：固定纯白（不跟随用户自定义字体色）
        // 三个模式（赛博/浅色/深色）的 title 颜色各自独立，
        // 赛博是深色底，标题必须保持高对比度白色，避免跟随字体色变浅
        // 壁纸模式：标题跟随壁纸版的自定义主字色
        titleTextStyle: TextStyle(
          color: wallpaper ? bodyText : Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
        toolbarTextStyle: TextStyle(color: CyberColors.cyan),
        iconTheme: IconThemeData(color: CyberColors.cyan),
        actionsIconTheme: IconThemeData(color: CyberColors.cyan),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: CyberColors.cyan,
        unselectedItemColor: wallpaper ? CyberColors.idleGray : CyberColors.hintGray,
        backgroundColor: wallpaper
            ? Colors.transparent
            : CyberColors.bg.withValues(alpha: 0.7),
        elevation: 0,
      ),
      hintColor: hintText,
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(fontSize: 14, color: hintText),
        labelStyle: const TextStyle(color: CyberColors.cyan, fontSize: 14),
        isDense: true,
        // 圆角矩形输入框：圆角 14（与卡片内嵌输入框统一，非胶囊）
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: CyberColors.cyan, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: CyberColors.idleGray, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: CyberColors.idleGray, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: CyberColors.idleGray, width: 1),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: TextStyle(fontSize: 14),
        unselectedLabelStyle: TextStyle(fontSize: 14),
        labelColor: CyberColors.cyan,
        unselectedLabelColor: wallpaper ? CyberColors.idleGray : CyberColors.hintGray,
      ),
      // 只传 primary/secondary 时其余面色会被推导成默认值（error 是偏粉的
      // #CF6679），所以把会用到的几项明确成中性色 + 赛博青
      colorScheme: ColorScheme.dark(
        primary: CyberColors.cyan,
        onPrimary: Colors.black,
        secondary: CyberColors.cyan,
        onSecondary: Colors.black,
        error: CyberColors.neonRed,
        onError: Colors.black,
        surface: CyberColors.cardBg,
        onSurface: bodyText,
      ),
      checkboxTheme: CheckboxThemeData(
        checkColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.selected)) {
            return CyberColors.bg;
          }
          return CyberColors.cyan;
        }),
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return CyberColors.cyan;
          }
          return Colors.transparent;
        }),
      ),
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: CyberColors.cyan,
        scaffoldBackgroundColor: wallpaper ? Colors.transparent : CyberColors.bg,
        textTheme: CupertinoTextThemeData(
          actionTextStyle: TextStyle(fontFamily: 'MiSans'),
          actionSmallTextStyle: TextStyle(fontFamily: 'MiSans'),
        ),
      ),
    );
  }
}

abstract class ThemeColors {
  Color settingBgColor();

  Color bg2Color();

  Color blackAndWhite();

  Color codeBgColor();

  Color pinedAndWhite();

  Color settingBordorColor();

  Color titleColor();

  Color title2Color();

  Color hintColor();

  Color descColor();

  Color filterColor();

  Color tabBarColor();

  Color pinColor();

  Color searchBgColor();

  Color buttonBgColor();

  Color segmentedUnCheckBg();

  Color otherFuncBg();

  Map<String, TextStyle> codeEditorTheme();

  List<Color> appBarBg();
}

class LightThemeColors extends ThemeColors {
  @override
  Color titleColor() => _customThemePrimaryOf(kThemePrimaryTextDefault);

  @override
  Color pinColor() => AppleColors.bgPrimary;

  @override
  Map<String, TextStyle> codeEditorTheme() => qinglongLightTheme;

  @override
  Color descColor() => _customThemeSecondaryOf(kThemeSecondaryTextDefault);

  @override
  Color settingBgColor() => AppleColors.bgPrimary;

  @override
  Color buttonBgColor() => _primaryColor;

  @override
  Color settingBordorColor() => AppleColors.bgPrimary;

  @override
  Color tabBarColor() => AppleColors.bgSecondary;

  @override
  List<Color> appBarBg() => [_primaryColor, _primaryColor];

  @override
  Color blackAndWhite() => Colors.white;

  @override
  Color filterColor() => AppleColors.textSecondary;

  @override
  Color title2Color() => AppleColors.textPrimary;

  @override
  Color hintColor() => _customThemeSecondaryOf(AppleColors.textTertiary);

  @override
  Color bg2Color() => AppleColors.bgPage;

  @override
  Color segmentedUnCheckBg() => AppleColors.bgTertiary;

  @override
  Color pinedAndWhite() => Colors.white;

  @override
  Color searchBgColor() => AppleColors.bgSecondary;

  @override
  Color otherFuncBg() => AppleColors.bgPrimary;

  @override
  Color codeBgColor() => AppleColors.bgPrimary;
}

class WhiteThemeColors extends ThemeColors {
  @override
  Color titleColor() => _customThemePrimaryOf(kThemePrimaryTextDefault);

  @override
  Color codeBgColor() => AppleColors.bgPrimary;

  @override
  Color pinColor() => AppleColors.bgPrimary;

  @override
  Color searchBgColor() => AppleColors.bgSecondary;

  @override
  Color otherFuncBg() => AppleColors.bgPrimary;

  @override
  Map<String, TextStyle> codeEditorTheme() => qinglongLightTheme;

  @override
  Color descColor() => _customThemeSecondaryOf(kThemeSecondaryTextDefault);

  @override
  Color pinedAndWhite() => Colors.white;

  @override
  Color settingBgColor() => AppleColors.bgPrimary;

  @override
  Color buttonBgColor() => _primaryColor;

  @override
  Color settingBordorColor() => AppleColors.bgPrimary;

  @override
  Color tabBarColor() => AppleColors.bgSecondary;

  @override
  List<Color> appBarBg() => [_primaryColor, _primaryColor];

  @override
  Color blackAndWhite() => Colors.white;

  @override
  Color filterColor() => AppleColors.textSecondary;

  @override
  Color title2Color() => AppleColors.textPrimary;

  @override
  Color hintColor() => _customThemeSecondaryOf(AppleColors.textTertiary);

  @override
  Color bg2Color() => AppleColors.bgSecondary;

  @override
  Color segmentedUnCheckBg() => AppleColors.bgTertiary;
}

class DartThemeColors extends ThemeColors {
  @override
  Color hintColor() {
    return _customThemeSecondaryOf(const Color(0xffBBBBBB));
  }

  @override
  Color title2Color() {
    return const Color(0xffffffff);
  }

  @override
  Color filterColor() {
    return const Color(0xffffffff);
  }

  @override
  Color pinedAndWhite() {
    return pinColor();
  }

  @override
  Color blackAndWhite() {
    return const Color(0xff111111);
  }

  @override
  Color titleColor() {
    return _customThemePrimaryOf(Colors.white);
  }

  @override
  Color pinColor() {
    return const Color(0xff202020);
  }

  @override
  Map<String, TextStyle> codeEditorTheme() {
    return qinglongDarkTheme;
  }

  @override
  Color descColor() {
    return _customThemeSecondaryOf(const Color(0xFF666666));
  }

  @override
  Color settingBgColor() {
    return const Color(0xff111111);
  }

  @override
  Color buttonBgColor() {
    return const Color(0xff333333);
  }

  @override
  Color settingBordorColor() {
    return const Color(0xff333333);
  }

  @override
  Color tabBarColor() {
    return const Color(0xff111111);
  }

  @override
  List<Color> appBarBg() {
    return [const Color(0xff111111), const Color(0xff111111)];
  }

  @override
  Color searchBgColor() {
    return const Color(0xff111111);
  }

  @override
  Color bg2Color() {
    return const Color(0xff111111);
  }

  @override
  Color otherFuncBg() {
    return Colors.transparent;
  }

  @override
  Color segmentedUnCheckBg() {
    return const Color(0xff333333);
  }

  @override
  Color codeBgColor() {
    return Color(0xff000000);
  }
}

/// 赛博终端配色
class CyberThemeColors extends ThemeColors {
  @override
  Color titleColor() => _customCyberPrimaryOf(kCyberPrimaryTextDefault);

  @override
  Color title2Color() => CyberColors.titleWhite;

  @override
  Color descColor() => _customCyberSecondaryOf(kCyberSecondaryTextDefault);

  @override
  Color hintColor() => _customCyberSecondaryOf(kCyberSecondaryTextDefault);

  @override
  Color settingBgColor() => CyberColors.bg;

  @override
  Color bg2Color() => CyberColors.cardBg;

  @override
  Color blackAndWhite() => CyberColors.bg;

  @override
  Color codeBgColor() => const Color(0xFF000000);

  @override
  Color pinedAndWhite() => CyberColors.surfaceRaised;

  @override
  Color settingBordorColor() => CyberColors.borderGlow;

  @override
  Color filterColor() => CyberColors.cyan;

  @override
  Color tabBarColor() => CyberColors.bg;

  @override
  Color pinColor() => CyberColors.surfaceRaised;

  @override
  Color searchBgColor() => CyberColors.cardBg;

  @override
  Color buttonBgColor() => CyberColors.cyan;

  @override
  Color segmentedUnCheckBg() => CyberColors.surfaceRaised;

  @override
  Color otherFuncBg() => Colors.transparent;

  @override
  Map<String, TextStyle> codeEditorTheme() => qinglongDarkTheme;

  @override
  List<Color> appBarBg() => [CyberColors.bg, CyberColors.bg];
}

/// 壁纸模式的配色（ADR-0002 / 0007）：赛博的深色配色，但底色类一律透明，让根部壁纸层透出来；
/// 字色沿用壁纸版自己的两把键（未设置时用壁纸版的默认值）。
class WallpaperThemeColors extends CyberThemeColors {
  @override
  Color titleColor() => _wallpaperPrimaryOf(const Color(0xFFFFFFFF));

  @override
  Color title2Color() => _wallpaperSecondaryOf(const Color(0xFF9A9A9A));

  @override
  Color descColor() => _wallpaperSecondaryOf(const Color(0xFF9A9A9A));

  @override
  Color hintColor() => _wallpaperSecondaryOf(const Color(0xFF9A9A9A));

  @override
  Color settingBgColor() => Colors.transparent;

  @override
  Color bg2Color() => Colors.transparent;

  @override
  Color tabBarColor() => Colors.transparent;

  @override
  Color searchBgColor() => Colors.transparent;

  @override
  List<Color> appBarBg() => [Colors.transparent, Colors.transparent];
}

/// 主题切换过渡用的插值颜色包装器
///
/// 对齐 demos/theme_transition_demo 的全局颜色过渡机制：
/// 持有 from / to 两个 ThemeColors，动画期间按 t(0..1) 对每个颜色做 Color.lerp。
/// primaryColor、appBarBg 归为一组，文字/背景等归类为 ThemeColors 各方法。
class _LerpThemeColors implements ThemeColors {
  final ThemeColors from;
  final ThemeColors to;
  final double t;

  const _LerpThemeColors(this.from, this.to, this.t);

  Color _c(Color a, Color b) => Color.lerp(a, b, t)!;

  @override
  Color settingBgColor() => _c(from.settingBgColor(), to.settingBgColor());

  @override
  Color bg2Color() => _c(from.bg2Color(), to.bg2Color());

  @override
  Color blackAndWhite() => _c(from.blackAndWhite(), to.blackAndWhite());

  @override
  Color codeBgColor() => _c(from.codeBgColor(), to.codeBgColor());

  @override
  Color pinedAndWhite() => _c(from.pinedAndWhite(), to.pinedAndWhite());

  @override
  Color settingBordorColor() =>
      _c(from.settingBordorColor(), to.settingBordorColor());

  @override
  Color titleColor() => _c(from.titleColor(), to.titleColor());

  @override
  Color title2Color() => _c(from.title2Color(), to.title2Color());

  @override
  Color hintColor() => _c(from.hintColor(), to.hintColor());

  @override
  Color descColor() => _c(from.descColor(), to.descColor());

  @override
  Color filterColor() => _c(from.filterColor(), to.filterColor());

  @override
  Color tabBarColor() => _c(from.tabBarColor(), to.tabBarColor());

  @override
  Color pinColor() => _c(from.pinColor(), to.pinColor());

  @override
  Color searchBgColor() => _c(from.searchBgColor(), to.searchBgColor());

  @override
  Color buttonBgColor() => _c(from.buttonBgColor(), to.buttonBgColor());

  @override
  Color segmentedUnCheckBg() =>
      _c(from.segmentedUnCheckBg(), to.segmentedUnCheckBg());

  @override
  Color otherFuncBg() => Color.lerp(from.otherFuncBg(), to.otherFuncBg(), t)!;

  @override
  Map<String, TextStyle> codeEditorTheme() => to.codeEditorTheme();

  @override
  List<Color> appBarBg() {
    final a = from.appBarBg();
    final b = to.appBarBg();
    return [
      for (var i = 0; i < a.length && i < b.length; i++) Color.lerp(a[i], b[i], t)!,
    ];
  }
}
