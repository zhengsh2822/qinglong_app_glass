part of 'theme.dart';

/// 外观令牌（ADR-0009）：同一个角色在四种外观下的取值写在一处，页面只调用 `themeColor.xxx()`，
/// 不在页面里判断外观。取值原则是「外观不变」：赛博 / 壁纸模式沿用原来 `isCyber ?` 的赛博分支，
/// 浅色 / 白色沿用另一分支；壁纸模式和赛博不同的地方单独写 wallpaper，相同时用 [AppToken.sameWallpaper]。
///
/// 改令牌：只改这一处。加令牌：先在 tools/merge/token_table.py 登记（等价性测试由它生成）。
class AppToken<T> {
  const AppToken({
    required this.light,
    required this.white,
    required this.cyber,
    required this.wallpaper,
  });

  /// 壁纸模式和赛博取值相同时用这个
  const AppToken.sameWallpaper({
    required this.light,
    required this.white,
    required this.cyber,
  }) : wallpaper = cyber;

  final T Function(ThemeColors c) light;
  final T Function(ThemeColors c) white;
  final T Function(ThemeColors c) cyber;
  final T Function(ThemeColors c) wallpaper;
}

/// 全部外观令牌（按角色分组；带参数的见 [ThemeTokenX]）
abstract final class AppTokens {
  // ---------- 文字 ----------
  /// 固定标题字色：浅色 / 白色纯黑；赛博跟赛博自定义主字色；壁纸模式跟壁纸版主字色（没设就是白）
  static final AppToken<Color> titleText = AppToken(
    light: (c) => AppleColors.textPrimary,
    white: (c) => AppleColors.textPrimary,
    cyber: (c) => CyberColors.titleWhite,
    wallpaper: (c) => _wallpaperPrimaryOf(const Color(0xFFFFFFFF)),
  );

  /// 固定说明字色：浅色 / 白色 textSecondary；赛博 / 壁纸模式跟各自的自定义次字色
  static final AppToken<Color> descText = AppToken(
    light: (c) => AppleColors.textSecondary,
    white: (c) => AppleColors.textSecondary,
    cyber: (c) => CyberColors.descColor,
    wallpaper: (c) => _wallpaperSecondaryOf(const Color(0xFF9A9A9A)),
  );

  /// 搜索框占位字色
  static final AppToken<Color> hintText = AppToken.sameWallpaper(
    light: (c) => AppleColors.textHint,
    white: (c) => AppleColors.textHint,
    cyber: (c) => CyberColors.hintGray,
  );

  /// 搜索框说明字色
  static final AppToken<Color> searchDescText = AppToken(
    light: (c) => AppleColors.textHint,
    white: (c) => AppleColors.textHint,
    cyber: (c) => CyberColors.descColor,
    wallpaper: (c) => _wallpaperSecondaryOf(const Color(0xFF9A9A9A)),
  );

  /// 分段标签未选中字色
  static final AppToken<Color> faintLabelText = AppToken.sameWallpaper(
    light: (c) => const Color(0xB33C3C43),
    white: (c) => const Color(0xB33C3C43),
    cyber: (c) => CyberColors.hintGray,
  );

  /// 底部弹层标题字色
  static final AppToken<Color> sheetTitleText = AppToken(
    light: (c) => const Color(0xFF1A1A1A),
    white: (c) => const Color(0xFF1A1A1A),
    cyber: (c) => CyberColors.titleWhite,
    wallpaper: (c) => _wallpaperPrimaryOf(const Color(0xFFFFFFFF)),
  );

  /// 登录页说明字色
  static final AppToken<Color> loginDescText = AppToken(
    light: (c) => const Color(0xff555555),
    white: (c) => const Color(0xff555555),
    cyber: (c) => CyberColors.descColor,
    wallpaper: (c) => _wallpaperSecondaryOf(const Color(0xFF9A9A9A)),
  );

  /// 不跟自定义字色的正文色：深色配色白，浅色配色黑（确认弹窗标题、底部导航未选中图标）
  static final AppToken<Color> plainText = AppToken.sameWallpaper(
    light: (c) => Colors.black,
    white: (c) => Colors.black,
    cyber: (c) => Colors.white,
  );

  /// 悬浮按钮 / 小按钮底色：深色配色青色，浅色配色白
  static final AppToken<Color> fabColor = AppToken.sameWallpaper(
    light: (c) => Colors.white,
    white: (c) => Colors.white,
    cyber: (c) => CyberColors.cyan,
  );

  /// 弹层里次要图标的颜色
  static final AppToken<Color> dimIcon = AppToken(
    light: (c) => Colors.black.withValues(alpha: 0.3),
    white: (c) => Colors.black.withValues(alpha: 0.3),
    cyber: (c) => CyberColors.titleWhite.withValues(alpha: 0.5),
    wallpaper: (c) =>
        _wallpaperPrimaryOf(const Color(0xFFFFFFFF)).withValues(alpha: 0.5),
  );

  /// 切换账号页说明字色
  static final AppToken<Color> mutedDescText = AppToken.sameWallpaper(
    light: (c) => c.descColor(),
    white: (c) => c.descColor(),
    cyber: (c) => Colors.blueGrey,
  );

  /// 登录页链接字色
  static final AppToken<Color> loginLinkText = AppToken.sameWallpaper(
    light: (c) => c.titleColor(),
    white: (c) => c.titleColor(),
    cyber: (c) => CyberColors.cyan,
  );

  /// 搜索框图标色
  static final AppToken<Color> searchIcon = AppToken.sameWallpaper(
    light: (c) => AppleColors.textHint,
    white: (c) => AppleColors.textHint,
    cyber: (c) => CyberColors.cyan,
  );

  /// 选择器选中项字色
  static final AppToken<Color> selectedText = AppToken.sameWallpaper(
    light: (c) => AppleColors.textPrimary,
    white: (c) => AppleColors.textPrimary,
    cyber: (c) => CyberColors.cyan,
  );

  /// 弱化强调色：深色配色青色，浅色配色灰蓝（脚本编辑页工具图标、「成功」标签）
  static final AppToken<Color> mutedAccent = AppToken.sameWallpaper(
    light: (c) => AppColors.success,
    white: (c) => AppColors.success,
    cyber: (c) => CyberColors.cyan,
  );

  /// 图标色：深色配色青色，浅色配色用组件默认（null）
  static final AppToken<Color?> accentOrNull = AppToken.sameWallpaper(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => CyberColors.cyan,
  );

  /// 图标色：深色配色标题白，浅色配色用组件默认（null）
  static final AppToken<Color?> titleOrNull = AppToken(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => CyberColors.titleWhite,
    wallpaper: (c) => _wallpaperPrimaryOf(const Color(0xFFFFFFFF)),
  );

  /// 登录页复选框对勾颜色
  static final AppToken<Color> loginCheckColor = AppToken.sameWallpaper(
    light: (c) => Colors.white,
    white: (c) => Colors.white,
    cyber: (c) => CyberColors.bg,
  );

  // ---------- 底色 ----------
  /// 页面底色：浅色 bg2Color；赛博纯黑；壁纸模式透明透出壁纸
  static final AppToken<Color> pageBg = AppToken(
    light: (c) => c.bg2Color(),
    white: (c) => c.bg2Color(),
    cyber: (c) => CyberColors.bg,
    wallpaper: (c) => Colors.transparent,
  );

  /// 自带背景层的页面底色：浅色 bg2Color；深色配色透明
  static final AppToken<Color> pageBgClear = AppToken.sameWallpaper(
    light: (c) => c.bg2Color(),
    white: (c) => c.bg2Color(),
    cyber: (c) => Colors.transparent,
  );

  /// 页面底色（浅色用主题默认）
  static final AppToken<Color?> pageBgOrNull = AppToken(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => CyberColors.bg,
    wallpaper: (c) => Colors.transparent,
  );

  /// Scaffold 底色：深色配色透明透出 CyberBackground；浅色用主题默认（null）
  static final AppToken<Color?> scaffoldBg = AppToken.sameWallpaper(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => Colors.transparent,
  );

  /// 脚本相关页底色：浅色 codeBgColor；深色配色透明
  static final AppToken<Color> codePageBg = AppToken.sameWallpaper(
    light: (c) => c.codeBgColor(),
    white: (c) => c.codeBgColor(),
    cyber: (c) => Colors.transparent,
  );

  /// 不透明卡片底色
  static final AppToken<Color> cardBg = AppToken.sameWallpaper(
    light: (c) => Colors.white,
    white: (c) => Colors.white,
    cyber: (c) => CyberColors.cardBg,
  );

  /// 脚本历史卡片底色
  static final AppToken<Color> historyCardBg = AppToken.sameWallpaper(
    light: (c) => AppleColors.bgPrimary,
    white: (c) => AppleColors.bgPrimary,
    cyber: (c) => CyberColors.cardBg,
  );

  /// 搜索框底色
  static final AppToken<Color> searchCellBg = AppToken.sameWallpaper(
    light: (c) => AppleColors.bgTertiary,
    white: (c) => AppleColors.bgTertiary,
    cyber: (c) => CyberColors.cardBg,
  );

  /// 首页功能图标角标底色
  static final AppToken<Color> badgeBg = AppToken.sameWallpaper(
    light: (c) => const Color(0xFFF3F3F6),
    white: (c) => const Color(0xFFF3F3F6),
    cyber: (c) => CyberColors.cardBg,
  );

  /// 浮起表面底色
  static final AppToken<Color> raisedSurfaceBg = AppToken.sameWallpaper(
    light: (c) => Colors.white,
    white: (c) => Colors.white,
    cyber: (c) => CyberColors.surfaceRaised,
  );

  /// 可选中胶囊未选中底色
  static final AppToken<Color> chipUnselectedBg = AppToken.sameWallpaper(
    light: (c) => AppleColors.bgSecondary,
    white: (c) => AppleColors.bgSecondary,
    cyber: (c) => Colors.white.withValues(alpha: 0.05),
  );

  /// 登录输入框填充色
  static final AppToken<Color> loginFieldFill = AppToken.sameWallpaper(
    light: (c) => Colors.white.withValues(alpha: 0.05),
    white: (c) => Colors.black.withValues(alpha: 0.03),
    cyber: (c) => Colors.white.withValues(alpha: 0.05),
  );

  /// 底部导航液态玻璃底色
  static final AppToken<Color> navGlassColor = AppToken.sameWallpaper(
    light: (c) => const Color(0x99FFFFFF),
    white: (c) => const Color(0x99FFFFFF),
    cyber: (c) => const Color(0x99121212),
  );

  // ---------- 线条 / 投影 ----------
  /// 分隔线
  static final AppToken<Color> dividerColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xFFE5E5EA),
    white: (c) => const Color(0xFFE5E5EA),
    cyber: (c) => const Color(0x22FFFFFF),
  );

  /// 搜索框边框
  static final AppToken<Color> glowBorder = AppToken.sameWallpaper(
    light: (c) => AppleColors.glassBorder,
    white: (c) => AppleColors.glassBorder,
    cyber: (c) => CyberColors.borderGlow,
  );

  /// 分段标签容器边框
  static final AppToken<Color> glowBorderOrNone = AppToken.sameWallpaper(
    light: (c) => Colors.transparent,
    white: (c) => Colors.transparent,
    cyber: (c) => CyberColors.borderGlow,
  );

  /// 分段标签滑块底色
  static final AppToken<Color> segmentThumbColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xFFE5E5E5),
    white: (c) => const Color(0xFFE5E5E5),
    cyber: (c) => Colors.transparent,
  );

  /// 分段标签滑块顶部高光
  static final AppToken<Color?> segmentThumbTopGlow = AppToken.sameWallpaper(
    light: (c) => Colors.white.withValues(alpha: 0.9),
    white: (c) => Colors.white.withValues(alpha: 0.9),
    cyber: (c) => null,
  );

  /// 分段标签滑块底部辉光
  static final AppToken<Color?> segmentThumbBottomGlow = AppToken.sameWallpaper(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => const Color(0x22CCCCCC),
  );

  /// 分段标签滑块投影
  static final AppToken<List<BoxShadow>?> segmentThumbShadow =
      AppToken.sameWallpaper(
        light: (c) => const [
          BoxShadow(
            color: AppleColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
        white: (c) => const [
          BoxShadow(
            color: AppleColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
        cyber: (c) => null,
      );

  /// 分段标签容器边框（带宽度）
  static final AppToken<Border> segmentBgBorder = AppToken.sameWallpaper(
    light: (c) => Border.all(color: Colors.white, width: 1),
    white: (c) => Border.all(color: Colors.white, width: 1),
    cyber: (c) =>
        Border.all(color: CyberColors.cyan.withValues(alpha: 0.2), width: 1),
  );

  /// 登录输入框边框
  static final AppToken<Color> loginFieldBorder = AppToken.sameWallpaper(
    light: (c) => c.title2Color().withValues(alpha: 0.2),
    white: (c) => c.title2Color().withValues(alpha: 0.2),
    cyber: (c) => Colors.transparent,
  );

  /// 脚本历史卡片投影色
  static final AppToken<Color> historyCardShadow = AppToken.sameWallpaper(
    light: (c) => Colors.black.withValues(alpha: 0.06),
    white: (c) => Colors.black.withValues(alpha: 0.06),
    cyber: (c) => CyberColors.cyan.withValues(alpha: 0.18),
  );

  /// 搜索框（主题版胶囊）边框
  static final AppToken<Color> searchCellBorder = AppToken.sameWallpaper(
    light: (c) => const Color(0xFFF2F2F4),
    white: (c) => const Color(0xFFF2F2F4),
    cyber: (c) => CyberColors.cyan.withValues(alpha: 0.28),
  );

  /// 发光弹层高光色
  static final AppToken<Color> sheetGlow = AppToken.sameWallpaper(
    light: (c) => Colors.black.withValues(alpha: 0.15),
    white: (c) => Colors.black.withValues(alpha: 0.15),
    cyber: (c) => CyberColors.cyan.withValues(alpha: 0.4),
  );

  /// 确认弹窗边框
  static final AppToken<Color> confirmBorder = AppToken.sameWallpaper(
    light: (c) => AppleColors.textPrimary.withValues(alpha: 0.3),
    white: (c) => AppleColors.textPrimary.withValues(alpha: 0.3),
    cyber: (c) => Colors.white.withValues(alpha: 0.3),
  );

  /// 弹层拖动条颜色
  static final AppToken<Color> dragHandleColor = AppToken.sameWallpaper(
    light: (c) => Colors.black.withValues(alpha: 0.25),
    white: (c) => Colors.black.withValues(alpha: 0.25),
    cyber: (c) => Colors.white.withValues(alpha: 0.25),
  );

  /// 搜索框（主题版胶囊）内外投影
  static final AppToken<List<BoxShadow>> searchCellShadows =
      AppToken.sameWallpaper(
        light: (c) => [
          BoxShadow(
            color: const Color(0xFFFAFAFA).withValues(alpha: 0.6),
            blurRadius: 2,
            spreadRadius: 0.1,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.5),
            blurRadius: 3,
            spreadRadius: 0.2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: const Color(0x05000000),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
        white: (c) => [
          BoxShadow(
            color: const Color(0xFFFAFAFA).withValues(alpha: 0.6),
            blurRadius: 2,
            spreadRadius: 0.1,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.5),
            blurRadius: 3,
            spreadRadius: 0.2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: const Color(0x0A000000),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: const Color(0x05000000),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
        cyber: (c) => [
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.18),
            blurRadius: 2,
            spreadRadius: 0.1,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.06),
            blurRadius: 4,
            spreadRadius: 0.2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.04),
            blurRadius: 7,
            spreadRadius: 0.2,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.015),
            blurRadius: 11,
            spreadRadius: 0.3,
            offset: const Offset(0, 5),
          ),
        ],
      );

  /// 京豆签到卡片内外投影
  static final AppToken<List<BoxShadow>> jdckCardShadows =
      AppToken.sameWallpaper(
        light: (c) => [
          BoxShadow(
            color: const Color(0xFFF2F2F4).withValues(alpha: 0.6),
            blurRadius: 2.5,
            spreadRadius: 0.2,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.16),
            blurRadius: 8,
            spreadRadius: 0.4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: const Color(0x1F000000),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        white: (c) => [
          BoxShadow(
            color: const Color(0xFFF2F2F4).withValues(alpha: 0.6),
            blurRadius: 2.5,
            spreadRadius: 0.2,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.16),
            blurRadius: 8,
            spreadRadius: 0.4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: const Color(0x1F000000),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        cyber: (c) => [
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.28),
            blurRadius: 2.5,
            spreadRadius: 0.2,
            offset: const Offset(0, -1),
          ),
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.12),
            blurRadius: 8,
            spreadRadius: 0.4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: CyberColors.cyan.withValues(alpha: 0.08),
            blurRadius: 14,
            spreadRadius: 0.5,
          ),
        ],
      );

  // ---------- 登录页整组样式 ----------
  /// 登录页字段标题文字样式
  static final AppToken<TextStyle> loginLabelStyle = AppToken.sameWallpaper(
    light: (c) => TextStyle(fontSize: 14, color: c.descColor()),
    white: (c) => TextStyle(fontSize: 14, color: c.descColor()),
    cyber: (c) => const TextStyle(
      fontSize: 14,
      color: CyberColors.cyan,
      fontFamily: 'MiSans',
    ),
  );

  /// 登录页输入文字样式
  static final AppToken<TextStyle> loginInputStyle = AppToken(
    light: (c) => TextStyle(fontSize: 16, color: c.title2Color()),
    white: (c) => TextStyle(fontSize: 16, color: c.title2Color()),
    cyber: (c) => TextStyle(
      fontSize: 14,
      color: CyberColors.titleWhite,
      fontFamily: 'MiSans',
    ),
    wallpaper: (c) => TextStyle(
      fontSize: 14,
      color: _wallpaperPrimaryOf(const Color(0xFFFFFFFF)),
      fontFamily: 'MiSans',
    ),
  );

  /// 登录页输入框占位文字样式
  static final AppToken<TextStyle> loginHintStyle = AppToken.sameWallpaper(
    light: (c) => TextStyle(fontSize: 15, color: c.hintColor()),
    white: (c) => TextStyle(fontSize: 15, color: c.hintColor()),
    cyber: (c) => TextStyle(
      fontSize: 14,
      color: Colors.white.withValues(alpha: 0.3),
      fontFamily: 'MiSans',
    ),
  );

  /// 登录按钮渐变色
  static final AppToken<List<Color>> loginButtonColors = AppToken.sameWallpaper(
    light: (c) => [
      AppleColors.accent,
      AppleColors.accent.withValues(alpha: 0.85),
    ],
    white: (c) => [
      AppleColors.accent,
      AppleColors.accent.withValues(alpha: 0.85),
    ],
    cyber: (c) => [CyberColors.cyan, CyberColors.cyan.withValues(alpha: 0.85)],
  );

  /// 登录按钮渐变色（弱化态）
  static final AppToken<List<Color>> loginButtonColorsSoft =
      AppToken.sameWallpaper(
        light: (c) => [
          AppleColors.accent.withValues(alpha: 0.6),
          AppleColors.accent.withValues(alpha: 0.6),
        ],
        white: (c) => [
          AppleColors.accent.withValues(alpha: 0.6),
          AppleColors.accent.withValues(alpha: 0.6),
        ],
        cyber: (c) => [
          CyberColors.cyan.withValues(alpha: 0.3),
          CyberColors.cyan.withValues(alpha: 0.2),
        ],
      );

  /// 登录页标题字重
  static final AppToken<FontWeight> loginTitleWeight = AppToken.sameWallpaper(
    light: (c) => FontWeight.normal,
    white: (c) => FontWeight.normal,
    cyber: (c) => FontWeight.bold,
  );

  /// 配置页分组标题字重
  static final AppToken<FontWeight?> configTitleWeight = AppToken.sameWallpaper(
    light: (c) => FontWeight.w600,
    white: (c) => FontWeight.w600,
    cyber: (c) => null,
  );

  // ---------- 京豆签到页 ----------
  /// 京豆签到卡片遮罩色
  static final AppToken<Color> jdckShadow = AppToken.sameWallpaper(
    light: (c) => const Color(0x80FFFFFF),
    white: (c) => const Color(0x80FFFFFF),
    cyber: (c) => Colors.black.withValues(alpha: 0.5),
  );

  /// 京豆签到页输入区填充色
  static final AppToken<Color> jdckFill = AppToken.sameWallpaper(
    light: (c) => Colors.white.withValues(alpha: 0.55),
    white: (c) => Colors.white.withValues(alpha: 0.55),
    cyber: (c) => Colors.white.withValues(alpha: 0.08),
  );

  /// 京豆签到页弱化底色
  static final AppToken<Color> jdckMutedBg = AppToken.sameWallpaper(
    light: (c) => AppleColors.bgSecondary,
    white: (c) => AppleColors.bgSecondary,
    cyber: (c) => const Color(0x20FFFFFF),
  );

  /// 京豆签到页按钮底色
  static final AppToken<Color> jdckButtonBg = AppToken.sameWallpaper(
    light: (c) => _primaryColor,
    white: (c) => _primaryColor,
    cyber: (c) => const Color(0x20FFFFFF),
  );

  /// 京豆签到卡片描边色
  static final AppToken<Color> jdckBorder = AppToken.sameWallpaper(
    light: (c) => const Color(0x1A000000),
    white: (c) => const Color(0x1A000000),
    cyber: (c) => CyberColors.cyan.withValues(alpha: 0.5),
  );

  /// 京豆签到卡片圆角
  static final AppToken<double> jdckCardRadius = AppToken.sameWallpaper(
    light: (c) => AppleColors.radiusSmall,
    white: (c) => AppleColors.radiusSmall,
    cyber: (c) => 12,
  );

  // ---------- 状态色 ----------
  /// 成功状态色
  static final AppToken<Color> successColor = AppToken.sameWallpaper(
    light: (c) => AppColors.success,
    white: (c) => AppColors.success,
    cyber: (c) => CyberColors.neonGreen,
  );

  /// 危险状态色
  static final AppToken<Color> dangerColor = AppToken.sameWallpaper(
    light: (c) => AppColors.danger,
    white: (c) => AppColors.danger,
    cyber: (c) => CyberColors.neonRed,
  );

  /// 警告状态色
  static final AppToken<Color> warningColor = AppToken.sameWallpaper(
    light: (c) => AppColors.warning,
    white: (c) => AppColors.warning,
    cyber: (c) => CyberColors.neonYellow,
  );

  /// 删除 / 取消操作色
  static final AppToken<Color> destructiveColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xFFFF3B30),
    white: (c) => const Color(0xFFFF3B30),
    cyber: (c) => CyberColors.neonRed,
  );

  /// 仪表盘成功色（iOS 绿）
  static final AppToken<Color> successGreenColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xFF34C759),
    white: (c) => const Color(0xFF34C759),
    cyber: (c) => CyberColors.neonGreen,
  );

  /// 切换账号页成功色
  static final AppToken<Color> successAccentColor = AppToken.sameWallpaper(
    light: (c) => AppleColors.accent,
    white: (c) => AppleColors.accent,
    cyber: (c) => CyberColors.neonGreen,
  );

  /// 切换账号页失败色
  static final AppToken<Color> dangerSoftColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xffFB5858),
    white: (c) => const Color(0xffFB5858),
    cyber: (c) => CyberColors.neonRed,
  );

  /// 任务标签：危险（深橙红）
  static final AppToken<Color> dangerDeepColor = AppToken.sameWallpaper(
    light: (c) => AppColors.danger,
    white: (c) => AppColors.danger,
    cyber: (c) => const Color(0xFFFF3D00),
  );

  /// 应用设置标签：危险（亮红）
  static final AppToken<Color> dangerBrightColor = AppToken.sameWallpaper(
    light: (c) => const Color(0xffEA4D3E),
    white: (c) => const Color(0xffEA4D3E),
    cyber: (c) => const Color(0xFFFF3D5C),
  );

  /// 任务标签：警告（琥珀）
  static final AppToken<Color> warningAmberColor = AppToken.sameWallpaper(
    light: (c) => AppColors.warning,
    white: (c) => AppColors.warning,
    cyber: (c) => const Color(0xFFFFC107),
  );

  /// 任务标签：紫色的深色配色替代色
  static final AppToken<Color> purpleChipColor = AppToken.sameWallpaper(
    light: (c) => AppColors.purple,
    white: (c) => AppColors.purple,
    cyber: (c) => const Color(0xFF333333),
  );

  /// 首页功能图标描边色
  static final AppToken<Color> featureIconAccent = AppToken.sameWallpaper(
    light: (c) => const Color(0xFF009B9F),
    white: (c) => const Color(0xFF009B9F),
    cyber: (c) => const Color(0xFF7CF8FF),
  );

  /// 任务空闲状态色
  static final AppToken<Color> idleStateColor = AppToken(
    light: (c) => const Color(0xFFB0B0B8),
    white: (c) => const Color(0xFFB0B0B8),
    cyber: (c) => CyberColors.idleGray,
    // 壁纸模式用浅中性纯灰（驱动左侧状态竖条 + 待机胶囊文字/描边/底色）：
    // 在透亮壁纸上也能像深色模式一样看清浅灰文字与胶囊，不再暗灰融进壁纸。
    wallpaper: (c) => const Color(0xFFCCCCCC),
  );

  // ---------- 字号 ----------
  /// 正文小字
  static final AppToken<double> fontSizeBody = AppToken.sameWallpaper(
    light: (c) => 13,
    white: (c) => 13,
    cyber: (c) => 12,
  );

  /// 仪表盘卡片标题
  static final AppToken<double> fontSizeTitle = AppToken.sameWallpaper(
    light: (c) => 17,
    white: (c) => 17,
    cyber: (c) => 15,
  );

  /// 仪表盘表格文字
  static final AppToken<double> fontSizeCaption = AppToken.sameWallpaper(
    light: (c) => 12,
    white: (c) => 12,
    cyber: (c) => 11,
  );

  /// 仪表盘统计数值
  static final AppToken<double> fontSizeValue = AppToken.sameWallpaper(
    light: (c) => 17,
    white: (c) => 17,
    cyber: (c) => 18,
  );

  /// 仪表盘版本号
  static final AppToken<double> fontSizeHero = AppToken.sameWallpaper(
    light: (c) => 17,
    white: (c) => 17,
    cyber: (c) => 20,
  );

  /// 仪表盘图表刻度
  static final AppToken<double> fontSizeMicro = AppToken.sameWallpaper(
    light: (c) => 10,
    white: (c) => 10,
    cyber: (c) => 9,
  );

  /// 任务相关列表正文
  static final AppToken<double> fontSizeSm = AppToken.sameWallpaper(
    light: (c) => 15,
    white: (c) => 15,
    cyber: (c) => 14,
  );

  /// 任务结果页数量
  static final AppToken<double> fontSizeCount = AppToken.sameWallpaper(
    light: (c) => 18,
    white: (c) => 18,
    cyber: (c) => 20,
  );

  /// 环境变量名称
  static final AppToken<double> fontSizeName = AppToken.sameWallpaper(
    light: (c) => 17,
    white: (c) => 17,
    cyber: (c) => 16,
  );

  /// 环境变量备注
  static final AppToken<double> fontSizeMeta = AppToken.sameWallpaper(
    light: (c) => 13,
    white: (c) => 13,
    cyber: (c) => 14,
  );

  /// 次级页面标题
  static final AppToken<double> fontSizePageTitle = AppToken.sameWallpaper(
    light: (c) => 16,
    white: (c) => 16,
    cyber: (c) => 15,
  );

  // ---------- 间距 / 透明度 ----------
  /// 列表卡片左右边距
  static final AppToken<double> cardMargin = AppToken.sameWallpaper(
    light: (c) => AppleColors.spaceMd,
    white: (c) => AppleColors.spaceMd,
    cyber: (c) => 12,
  );

  /// 列表项内边距和间距
  static final AppToken<double> listGap = AppToken.sameWallpaper(
    light: (c) => AppleColors.spaceMd,
    white: (c) => AppleColors.spaceMd,
    cyber: (c) => 15,
  );

  /// 编辑模式遮罩投影透明度
  static final AppToken<double> editOverlayShadowAlpha = AppToken.sameWallpaper(
    light: (c) => 0.10,
    white: (c) => 0.10,
    cyber: (c) => 0.55,
  );

  /// 滑动操作按钮描边透明度
  static final AppToken<double> slideActionBorderAlpha = AppToken.sameWallpaper(
    light: (c) => 0.28,
    white: (c) => 0.28,
    cyber: (c) => 0.6,
  );

  /// 滑动操作按钮填充透明度
  static final AppToken<double> slideActionFillAlpha = AppToken.sameWallpaper(
    light: (c) => 0.10,
    white: (c) => 0.10,
    cyber: (c) => 0.15,
  );

  /// 首页功能图标强填充透明度
  static final AppToken<double> featureIconFillStrongAlpha =
      AppToken.sameWallpaper(
        light: (c) => 0.22,
        white: (c) => 0.22,
        cyber: (c) => 0.24,
      );

  /// 首页功能图标柔光透明度
  static final AppToken<double> featureIconSoftAlpha = AppToken.sameWallpaper(
    light: (c) => 0.24,
    white: (c) => 0.24,
    cyber: (c) => 0.28,
  );

  /// 日志行边框透明度
  static final AppToken<double> logBorderAlpha = AppToken.sameWallpaper(
    light: (c) => 0.35,
    white: (c) => 0.35,
    cyber: (c) => 0.55,
  );

  /// 搜索框底色透明度
  static final AppToken<double> searchCellBgAlpha = AppToken.sameWallpaper(
    light: (c) => 0.85,
    white: (c) => 0.85,
    cyber: (c) => 0.5,
  );

  /// 搜索框边框宽度
  static final AppToken<double> searchCellBorderWidth = AppToken.sameWallpaper(
    light: (c) => 1,
    white: (c) => 1,
    cyber: (c) => 0.5,
  );

  /// 仪表盘标签投影透明度
  static final AppToken<double> dashboardChipShadowAlpha =
      AppToken.sameWallpaper(
        light: (c) => 0.12,
        white: (c) => 0.12,
        cyber: (c) => 0.5,
      );

  /// 底部导航液态玻璃饱和度
  static final AppToken<double> navGlassSaturation = AppToken.sameWallpaper(
    light: (c) => 1.4,
    white: (c) => 1.4,
    cyber: (c) => 1.2,
  );

  /// 仪表盘标签裁剪
  static final AppToken<Clip> dashboardClip = AppToken.sameWallpaper(
    light: (c) => Clip.none,
    white: (c) => Clip.none,
    cyber: (c) => Clip.antiAlias,
  );

  // ---------- 壁纸模式分支收敛（wallpaperMode ? 甲 : 乙） ----------
  /// 标题字色：壁纸模式取赛博 / 壁纸版主字色，其它外观跟主题标题字色
  static final AppToken<Color> adaptiveTitle = AppToken(
    light: (c) => c.titleColor(),
    white: (c) => c.titleColor(),
    cyber: (c) => c.titleColor(),
    wallpaper: (c) => CyberColors.titleWhite,
  );

  /// 说明字色：壁纸模式取赛博 / 壁纸版次字色，其它外观跟主题说明字色
  static final AppToken<Color> adaptiveDesc = AppToken(
    light: (c) => c.descColor(),
    white: (c) => c.descColor(),
    cyber: (c) => c.descColor(),
    wallpaper: (c) => CyberColors.descColor,
  );

  /// 标题字色：壁纸模式用固定主字色，其它外观跟主题标题字色
  static final AppToken<Color> titleTextOrTheme = AppToken(
    light: (c) => c.titleColor(),
    white: (c) => c.titleColor(),
    cyber: (c) => c.titleColor(),
    wallpaper: (c) => c.titleText(),
  );

  /// 说明字色：壁纸模式用搜索框说明色，其它外观跟主题说明色
  static final AppToken<Color> searchDescOrTheme = AppToken(
    light: (c) => c.descColor(),
    white: (c) => c.descColor(),
    cyber: (c) => c.descColor(),
    wallpaper: (c) => c.searchDescText(),
  );

  /// 说明字色：壁纸模式用登录页说明色，其它外观跟主题说明色
  static final AppToken<Color> loginDescOrTheme = AppToken(
    light: (c) => c.descColor(),
    white: (c) => c.descColor(),
    cyber: (c) => c.descColor(),
    wallpaper: (c) => c.loginDescText(),
  );

  /// 搜索框次要文字 / 图标色：壁纸模式用说明色，其它外观用占位色
  static final AppToken<Color> searchDescOrHint = AppToken(
    light: (c) => c.hintText(),
    white: (c) => c.hintText(),
    cyber: (c) => c.hintText(),
    wallpaper: (c) => c.searchDescText(),
  );

  /// 脚本页底色：壁纸模式透明透出壁纸，其它外观用脚本页底色
  static final AppToken<Color> codeBgWallpaperClear = AppToken(
    light: (c) => c.codeBgColor(),
    white: (c) => c.codeBgColor(),
    cyber: (c) => c.codeBgColor(),
    wallpaper: (c) => Colors.transparent,
  );

  /// 强调色：壁纸模式青色，其它外观主题主色
  static final AppToken<Color> cyanOrPrimary = AppToken(
    light: (c) => _primaryColor,
    white: (c) => _primaryColor,
    cyber: (c) => _primaryColor,
    wallpaper: (c) => CyberColors.cyan,
  );

  /// 订阅页定时规则字色：壁纸模式淡青色，其它外观跟主题说明色
  static final AppToken<Color> cyanSoftOrDesc = AppToken(
    light: (c) => c.descColor(),
    white: (c) => c.descColor(),
    cyber: (c) => c.descColor(),
    wallpaper: (c) => CyberColors.cyan.withValues(alpha: 0.7),
  );

  /// 登录输入框文字样式
  static final AppToken<TextStyle> loginInputTextStyle = AppToken(
    light: (c) => TextStyle(fontSize: 16, color: c.titleColor()),
    white: (c) => TextStyle(fontSize: 16, color: c.titleColor()),
    cyber: (c) => TextStyle(fontSize: 16, color: c.titleColor()),
    wallpaper: (c) => c.loginInputStyle(),
  );

  /// 登录输入框占位文字样式
  static final AppToken<TextStyle> loginHintTextStyle = AppToken(
    light: (c) => TextStyle(fontSize: 15, color: c.hintColor()),
    white: (c) => TextStyle(fontSize: 15, color: c.hintColor()),
    cyber: (c) => TextStyle(fontSize: 15, color: c.hintColor()),
    wallpaper: (c) => c.loginHintStyle(),
  );

  /// 卡片描边：壁纸模式青色描边，其它外观不描（用组件默认）
  static final AppToken<Color?> cardStrokeOrNull = AppToken(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => null,
    wallpaper: (c) => CyberColors.cardStroke,
  );

  /// 等宽字体：壁纸模式不指定，其它外观用赛博等宽字体
  static final AppToken<String?> monoFontElseNone = AppToken(
    light: (c) => CyberColors.monoFont,
    white: (c) => CyberColors.monoFont,
    cyber: (c) => CyberColors.monoFont,
    wallpaper: (c) => null,
  );

  /// 间距：壁纸模式 16，其它外观 0
  static final AppToken<double> wallpaperOnlyGap = AppToken(
    light: (c) => 0,
    white: (c) => 0,
    cyber: (c) => 0,
    wallpaper: (c) => AppleColors.spaceMd,
  );

  /// 间距：壁纸模式 0，其它外观 16
  static final AppToken<double> themeOnlyGap = AppToken(
    light: (c) => AppleColors.spaceMd,
    white: (c) => AppleColors.spaceMd,
    cyber: (c) => AppleColors.spaceMd,
    wallpaper: (c) => 0,
  );

  /// 卡片展开转场里源卡片的模糊值：壁纸模式固定 4（不随已移除的模糊滑块），其它外观 0
  static final AppToken<double> sourceCardBlurSigma = AppToken(
    light: (c) => 0,
    white: (c) => 0,
    cyber: (c) => 0,
    wallpaper: (c) => 4.0,
  );

  /// 页面底色：壁纸模式透明透出壁纸，其它外观跟主题（浅色 / 白色用主题默认）
  static final AppToken<Color?> pageBgWallpaperClear = AppToken(
    light: (c) => c.pageBgOrNull(),
    white: (c) => c.pageBgOrNull(),
    cyber: (c) => c.pageBgOrNull(),
    wallpaper: (c) => Colors.transparent,
  );

  /// 推送设置页输入框文字样式：壁纸模式用 MiSans
  static final AppToken<TextStyle> pushFieldStyle = AppToken(
    light: (c) => TextStyle(fontSize: 14, color: c.titleOrNull()),
    white: (c) => TextStyle(fontSize: 14, color: c.titleOrNull()),
    cyber: (c) => TextStyle(fontSize: 14, color: c.titleOrNull()),
    wallpaper: (c) =>
        TextStyle(fontSize: 14, color: c.titleOrNull(), fontFamily: 'MiSans'),
  );

  /// 用户自定义主字色（没设回退主题标题字色）
  static final AppToken<Color> customTitle = AppToken(
    light: (c) => _customOf(spThemePrimaryTextColor, c.titleColor()),
    white: (c) => _customOf(spThemePrimaryTextColor, c.titleColor()),
    cyber: (c) => _customOf(_cyberPrimaryTextKey, c.titleColor()),
    wallpaper: (c) => _customOf(spPrimaryTextColor, c.titleColor()),
  );

  /// 用户自定义次字色（没设回退主题说明字色）
  static final AppToken<Color> customDesc = AppToken(
    light: (c) => _customOf(spThemeSecondaryTextColor, c.descColor()),
    white: (c) => _customOf(spThemeSecondaryTextColor, c.descColor()),
    cyber: (c) => _customOf(_cyberSecondaryTextKey, c.descColor()),
    wallpaper: (c) => _customOf(spSecondaryTextColor, c.descColor()),
  );

  /// 任务页主字色：壁纸模式跟主题标题字色（WallpaperThemeColors 自己读壁纸版的键），其它外观跟自定义主字色
  static final AppToken<Color> taskPrimaryText = AppToken(
    light: (c) => c.customTitle(),
    white: (c) => c.customTitle(),
    cyber: (c) => c.customTitle(),
    wallpaper: (c) => c.titleColor(),
  );

  /// 任务页次字色：壁纸模式跟主题说明字色，其它外观跟自定义次字色
  static final AppToken<Color> taskSecondaryText = AppToken(
    light: (c) => c.customDesc(),
    white: (c) => c.customDesc(),
    cyber: (c) => c.customDesc(),
    wallpaper: (c) => c.descColor(),
  );

  /// 关于页标题字色：壁纸模式跟自定义主字色，其它外观跟主题标题字色
  static final AppToken<Color> aboutTitleText = AppToken(
    light: (c) => c.titleColor(),
    white: (c) => c.titleColor(),
    cyber: (c) => c.titleColor(),
    wallpaper: (c) => c.customTitle(),
  );

  /// 任务页通知条外壳：壁纸模式连续曲率圆角、无阴影，其它外观圆角 + 投影浮层
  static final AppToken<Decoration> noticeBarDecoration = AppToken(
    light: (c) => BoxDecoration(
      color: c.blackAndWhite(),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          spreadRadius: 0,
          color: Color(0x4d000000),
          blurRadius: 15,
          offset: Offset(0, 2),
        ),
      ],
    ),
    white: (c) => BoxDecoration(
      color: c.blackAndWhite(),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          spreadRadius: 0,
          color: Color(0x4d000000),
          blurRadius: 15,
          offset: Offset(0, 2),
        ),
      ],
    ),
    cyber: (c) => BoxDecoration(
      color: c.blackAndWhite(),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          spreadRadius: 0,
          color: Color(0x4d000000),
          blurRadius: 15,
          offset: Offset(0, 2),
        ),
      ],
    ),
    wallpaper: (c) => ShapeDecoration(
      color: c.blackAndWhite(),
      shape: appCornerBorder(radius: 18),
    ),
  );

  /// 字体设置页底色：壁纸模式透明透出壁纸，其它外观 bg2Color（赛博下是深灰不是纯黑）
  static final AppToken<Color> pageBgWallpaperBg2 = AppToken(
    light: (c) => c.bg2Color(),
    white: (c) => c.bg2Color(),
    cyber: (c) => c.bg2Color(),
    wallpaper: (c) => Colors.transparent,
  );

  /// 字体设置页「字体颜色」分组里的分隔线和色块描边：壁纸模式淡白，其它外观跟主题分割线色
  static final AppToken<Color> settingDivider = AppToken(
    light: (c) => c.settingBordorColor(),
    white: (c) => c.settingBordorColor(),
    cyber: (c) => c.settingBordorColor(),
    wallpaper: (c) => const Color(0x33FFFFFF),
  );

  /// 京东账号页账号下拉列表卡的投影：壁纸模式不加（外层毛玻璃容器负责层次），其它外观用签到卡片投影
  static final AppToken<List<BoxShadow>?> jdckPhoneListShadows = AppToken(
    light: (c) => c.jdckCardShadows(),
    white: (c) => c.jdckCardShadows(),
    cyber: (c) => c.jdckCardShadows(),
    wallpaper: (c) => null,
  );

  /// 京东账号页账号选择框的轮廓：壁纸模式带细青描边，其它外观不描边
  static final AppToken<OutlinedBorder> jdckSelectorShape = AppToken(
    light: (c) => appCornerBorder(radius: AppleColors.radiusButton),
    white: (c) => appCornerBorder(radius: AppleColors.radiusButton),
    cyber: (c) => appCornerBorder(radius: AppleColors.radiusButton),
    wallpaper: (c) => appCornerBorder(
      radius: AppleColors.radiusButton,
      side: BorderSide(color: CyberColors.cardStroke, width: 0.5),
    ),
  );

  /// 京东账号页账号选择框底色：壁纸模式输入区填充色，其它外观弱化底色
  static final AppToken<Color> jdckSelectorBg = AppToken(
    light: (c) => c.jdckMutedBg(),
    white: (c) => c.jdckMutedBg(),
    cyber: (c) => c.jdckMutedBg(),
    wallpaper: (c) => c.jdckFill(),
  );

  /// 列表内容进场位移：壁纸模式纯淡入、位移 0（毛玻璃卡片整体位移会迫使 BackdropFilter 逐帧重采样模糊），其它外观淡入 + 轻微上移 14 归位
  static final AppToken<double> contentEntranceOffsetY = AppToken(
    light: (c) => 14,
    white: (c) => 14,
    cyber: (c) => 14,
    wallpaper: (c) => 0,
  );

  /// 字体：壁纸模式 MiSans，其它外观用主题默认字体
  static final AppToken<String?> wallpaperFontFamily = AppToken(
    light: (c) => null,
    white: (c) => null,
    cyber: (c) => null,
    wallpaper: (c) => 'MiSans',
  );

  /// 是否壁纸模式（只给带参数的令牌内部用）
  static final AppToken<bool> wallpaperFlag = AppToken(
    light: (c) => false,
    white: (c) => false,
    cyber: (c) => false,
    wallpaper: (c) => true,
  );
}

/// 页面取令牌的入口：`ref.watch(themeProvider).themeColor.xxx()`
extension ThemeTokenX on ThemeColors {
  /// 固定标题字色：浅色 / 白色纯黑；赛博跟赛博自定义主字色；壁纸模式跟壁纸版主字色（没设就是白）
  Color titleText() => resolve(AppTokens.titleText);

  /// 固定说明字色：浅色 / 白色 textSecondary；赛博 / 壁纸模式跟各自的自定义次字色
  Color descText() => resolve(AppTokens.descText);

  /// 搜索框占位字色
  Color hintText() => resolve(AppTokens.hintText);

  /// 搜索框说明字色
  Color searchDescText() => resolve(AppTokens.searchDescText);

  /// 分段标签未选中字色
  Color faintLabelText() => resolve(AppTokens.faintLabelText);

  /// 底部弹层标题字色
  Color sheetTitleText() => resolve(AppTokens.sheetTitleText);

  /// 登录页说明字色
  Color loginDescText() => resolve(AppTokens.loginDescText);

  /// 不跟自定义字色的正文色：深色配色白，浅色配色黑（确认弹窗标题、底部导航未选中图标）
  Color plainText() => resolve(AppTokens.plainText);

  /// 悬浮按钮 / 小按钮底色：深色配色青色，浅色配色白
  Color fabColor() => resolve(AppTokens.fabColor);

  /// 弹层里次要图标的颜色
  Color dimIcon() => resolve(AppTokens.dimIcon);

  /// 切换账号页说明字色
  Color mutedDescText() => resolve(AppTokens.mutedDescText);

  /// 登录页链接字色
  Color loginLinkText() => resolve(AppTokens.loginLinkText);

  /// 搜索框图标色
  Color searchIcon() => resolve(AppTokens.searchIcon);

  /// 选择器选中项字色
  Color selectedText() => resolve(AppTokens.selectedText);

  /// 弱化强调色：深色配色青色，浅色配色灰蓝（脚本编辑页工具图标、「成功」标签）
  Color mutedAccent() => resolve(AppTokens.mutedAccent);

  /// 图标色：深色配色青色，浅色配色用组件默认（null）
  Color? accentOrNull() => resolve(AppTokens.accentOrNull);

  /// 图标色：深色配色标题白，浅色配色用组件默认（null）
  Color? titleOrNull() => resolve(AppTokens.titleOrNull);

  /// 登录页复选框对勾颜色
  Color loginCheckColor() => resolve(AppTokens.loginCheckColor);

  /// 页面底色：浅色 bg2Color；赛博纯黑；壁纸模式透明透出壁纸
  Color pageBg() => resolve(AppTokens.pageBg);

  /// 自带背景层的页面底色：浅色 bg2Color；深色配色透明
  Color pageBgClear() => resolve(AppTokens.pageBgClear);

  /// 页面底色（浅色用主题默认）
  Color? pageBgOrNull() => resolve(AppTokens.pageBgOrNull);

  /// Scaffold 底色：深色配色透明透出 CyberBackground；浅色用主题默认（null）
  Color? scaffoldBg() => resolve(AppTokens.scaffoldBg);

  /// 脚本相关页底色：浅色 codeBgColor；深色配色透明
  Color codePageBg() => resolve(AppTokens.codePageBg);

  /// 不透明卡片底色
  Color cardBg() => resolve(AppTokens.cardBg);

  /// 脚本历史卡片底色
  Color historyCardBg() => resolve(AppTokens.historyCardBg);

  /// 搜索框底色
  Color searchCellBg() => resolve(AppTokens.searchCellBg);

  /// 首页功能图标角标底色
  Color badgeBg() => resolve(AppTokens.badgeBg);

  /// 浮起表面底色
  Color raisedSurfaceBg() => resolve(AppTokens.raisedSurfaceBg);

  /// 可选中胶囊未选中底色
  Color chipUnselectedBg() => resolve(AppTokens.chipUnselectedBg);

  /// 登录输入框填充色
  Color loginFieldFill() => resolve(AppTokens.loginFieldFill);

  /// 底部导航液态玻璃底色
  Color navGlassColor() => resolve(AppTokens.navGlassColor);

  /// 分隔线
  Color dividerColor() => resolve(AppTokens.dividerColor);

  /// 搜索框边框
  Color glowBorder() => resolve(AppTokens.glowBorder);

  /// 分段标签容器边框
  Color glowBorderOrNone() => resolve(AppTokens.glowBorderOrNone);

  /// 分段标签滑块底色
  Color segmentThumbColor() => resolve(AppTokens.segmentThumbColor);

  /// 分段标签滑块顶部高光
  Color? segmentThumbTopGlow() => resolve(AppTokens.segmentThumbTopGlow);

  /// 分段标签滑块底部辉光
  Color? segmentThumbBottomGlow() => resolve(AppTokens.segmentThumbBottomGlow);

  /// 分段标签滑块投影
  List<BoxShadow>? segmentThumbShadow() =>
      resolve(AppTokens.segmentThumbShadow);

  /// 分段标签容器边框（带宽度）
  Border segmentBgBorder() => resolve(AppTokens.segmentBgBorder);

  /// 登录输入框边框
  Color loginFieldBorder() => resolve(AppTokens.loginFieldBorder);

  /// 脚本历史卡片投影色
  Color historyCardShadow() => resolve(AppTokens.historyCardShadow);

  /// 搜索框（主题版胶囊）边框
  Color searchCellBorder() => resolve(AppTokens.searchCellBorder);

  /// 发光弹层高光色
  Color sheetGlow() => resolve(AppTokens.sheetGlow);

  /// 确认弹窗边框
  Color confirmBorder() => resolve(AppTokens.confirmBorder);

  /// 弹层拖动条颜色
  Color dragHandleColor() => resolve(AppTokens.dragHandleColor);

  /// 搜索框（主题版胶囊）内外投影
  List<BoxShadow> searchCellShadows() => resolve(AppTokens.searchCellShadows);

  /// 京豆签到卡片内外投影
  List<BoxShadow> jdckCardShadows() => resolve(AppTokens.jdckCardShadows);

  /// 登录页字段标题文字样式
  TextStyle loginLabelStyle() => resolve(AppTokens.loginLabelStyle);

  /// 登录页输入文字样式
  TextStyle loginInputStyle() => resolve(AppTokens.loginInputStyle);

  /// 登录页输入框占位文字样式
  TextStyle loginHintStyle() => resolve(AppTokens.loginHintStyle);

  /// 登录按钮渐变色
  List<Color> loginButtonColors() => resolve(AppTokens.loginButtonColors);

  /// 登录按钮渐变色（弱化态）
  List<Color> loginButtonColorsSoft() =>
      resolve(AppTokens.loginButtonColorsSoft);

  /// 登录页标题字重
  FontWeight loginTitleWeight() => resolve(AppTokens.loginTitleWeight);

  /// 配置页分组标题字重
  FontWeight? configTitleWeight() => resolve(AppTokens.configTitleWeight);

  /// 京豆签到卡片遮罩色
  Color jdckShadow() => resolve(AppTokens.jdckShadow);

  /// 京豆签到页输入区填充色
  Color jdckFill() => resolve(AppTokens.jdckFill);

  /// 京豆签到页弱化底色
  Color jdckMutedBg() => resolve(AppTokens.jdckMutedBg);

  /// 京豆签到页按钮底色
  Color jdckButtonBg() => resolve(AppTokens.jdckButtonBg);

  /// 京豆签到卡片描边色
  Color jdckBorder() => resolve(AppTokens.jdckBorder);

  /// 京豆签到卡片圆角
  double jdckCardRadius() => resolve(AppTokens.jdckCardRadius);

  /// 成功状态色
  Color successColor() => resolve(AppTokens.successColor);

  /// 危险状态色
  Color dangerColor() => resolve(AppTokens.dangerColor);

  /// 警告状态色
  Color warningColor() => resolve(AppTokens.warningColor);

  /// 删除 / 取消操作色
  Color destructiveColor() => resolve(AppTokens.destructiveColor);

  /// 仪表盘成功色（iOS 绿）
  Color successGreenColor() => resolve(AppTokens.successGreenColor);

  /// 切换账号页成功色
  Color successAccentColor() => resolve(AppTokens.successAccentColor);

  /// 切换账号页失败色
  Color dangerSoftColor() => resolve(AppTokens.dangerSoftColor);

  /// 任务标签：危险（深橙红）
  Color dangerDeepColor() => resolve(AppTokens.dangerDeepColor);

  /// 应用设置标签：危险（亮红）
  Color dangerBrightColor() => resolve(AppTokens.dangerBrightColor);

  /// 任务标签：警告（琥珀）
  Color warningAmberColor() => resolve(AppTokens.warningAmberColor);

  /// 任务标签：紫色的深色配色替代色
  Color purpleChipColor() => resolve(AppTokens.purpleChipColor);

  /// 首页功能图标描边色
  Color featureIconAccent() => resolve(AppTokens.featureIconAccent);

  /// 任务空闲状态色
  Color idleStateColor() => resolve(AppTokens.idleStateColor);

  /// 正文小字
  double fontSizeBody() => resolve(AppTokens.fontSizeBody);

  /// 仪表盘卡片标题
  double fontSizeTitle() => resolve(AppTokens.fontSizeTitle);

  /// 仪表盘表格文字
  double fontSizeCaption() => resolve(AppTokens.fontSizeCaption);

  /// 仪表盘统计数值
  double fontSizeValue() => resolve(AppTokens.fontSizeValue);

  /// 仪表盘版本号
  double fontSizeHero() => resolve(AppTokens.fontSizeHero);

  /// 仪表盘图表刻度
  double fontSizeMicro() => resolve(AppTokens.fontSizeMicro);

  /// 任务相关列表正文
  double fontSizeSm() => resolve(AppTokens.fontSizeSm);

  /// 任务结果页数量
  double fontSizeCount() => resolve(AppTokens.fontSizeCount);

  /// 环境变量名称
  double fontSizeName() => resolve(AppTokens.fontSizeName);

  /// 环境变量备注
  double fontSizeMeta() => resolve(AppTokens.fontSizeMeta);

  /// 次级页面标题
  double fontSizePageTitle() => resolve(AppTokens.fontSizePageTitle);

  /// 列表卡片左右边距
  double cardMargin() => resolve(AppTokens.cardMargin);

  /// 列表项内边距和间距
  double listGap() => resolve(AppTokens.listGap);

  /// 编辑模式遮罩投影透明度
  double editOverlayShadowAlpha() => resolve(AppTokens.editOverlayShadowAlpha);

  /// 滑动操作按钮描边透明度
  double slideActionBorderAlpha() => resolve(AppTokens.slideActionBorderAlpha);

  /// 滑动操作按钮填充透明度
  double slideActionFillAlpha() => resolve(AppTokens.slideActionFillAlpha);

  /// 首页功能图标强填充透明度
  double featureIconFillStrongAlpha() =>
      resolve(AppTokens.featureIconFillStrongAlpha);

  /// 首页功能图标柔光透明度
  double featureIconSoftAlpha() => resolve(AppTokens.featureIconSoftAlpha);

  /// 日志行边框透明度
  double logBorderAlpha() => resolve(AppTokens.logBorderAlpha);

  /// 搜索框底色透明度
  double searchCellBgAlpha() => resolve(AppTokens.searchCellBgAlpha);

  /// 搜索框边框宽度
  double searchCellBorderWidth() => resolve(AppTokens.searchCellBorderWidth);

  /// 仪表盘标签投影透明度
  double dashboardChipShadowAlpha() =>
      resolve(AppTokens.dashboardChipShadowAlpha);

  /// 底部导航液态玻璃饱和度
  double navGlassSaturation() => resolve(AppTokens.navGlassSaturation);

  /// 仪表盘标签裁剪
  Clip dashboardClip() => resolve(AppTokens.dashboardClip);

  /// 标题字色：壁纸模式取赛博 / 壁纸版主字色，其它外观跟主题标题字色
  Color adaptiveTitle() => resolve(AppTokens.adaptiveTitle);

  /// 说明字色：壁纸模式取赛博 / 壁纸版次字色，其它外观跟主题说明字色
  Color adaptiveDesc() => resolve(AppTokens.adaptiveDesc);

  /// 标题字色：壁纸模式用固定主字色，其它外观跟主题标题字色
  Color titleTextOrTheme() => resolve(AppTokens.titleTextOrTheme);

  /// 说明字色：壁纸模式用搜索框说明色，其它外观跟主题说明色
  Color searchDescOrTheme() => resolve(AppTokens.searchDescOrTheme);

  /// 说明字色：壁纸模式用登录页说明色，其它外观跟主题说明色
  Color loginDescOrTheme() => resolve(AppTokens.loginDescOrTheme);

  /// 搜索框次要文字 / 图标色：壁纸模式用说明色，其它外观用占位色
  Color searchDescOrHint() => resolve(AppTokens.searchDescOrHint);

  /// 脚本页底色：壁纸模式透明透出壁纸，其它外观用脚本页底色
  Color codeBgWallpaperClear() => resolve(AppTokens.codeBgWallpaperClear);

  /// 强调色：壁纸模式青色，其它外观主题主色
  Color cyanOrPrimary() => resolve(AppTokens.cyanOrPrimary);

  /// 订阅页定时规则字色：壁纸模式淡青色，其它外观跟主题说明色
  Color cyanSoftOrDesc() => resolve(AppTokens.cyanSoftOrDesc);

  /// 登录输入框文字样式
  TextStyle loginInputTextStyle() => resolve(AppTokens.loginInputTextStyle);

  /// 登录输入框占位文字样式
  TextStyle loginHintTextStyle() => resolve(AppTokens.loginHintTextStyle);

  /// 卡片描边：壁纸模式青色描边，其它外观不描（用组件默认）
  Color? cardStrokeOrNull() => resolve(AppTokens.cardStrokeOrNull);

  /// 等宽字体：壁纸模式不指定，其它外观用赛博等宽字体
  String? monoFontElseNone() => resolve(AppTokens.monoFontElseNone);

  /// 间距：壁纸模式 16，其它外观 0
  double wallpaperOnlyGap() => resolve(AppTokens.wallpaperOnlyGap);

  /// 间距：壁纸模式 0，其它外观 16
  double themeOnlyGap() => resolve(AppTokens.themeOnlyGap);

  /// 卡片展开转场里源卡片的模糊值：壁纸模式跟随卡片模糊设置，其它外观 0
  double sourceCardBlurSigma() => resolve(AppTokens.sourceCardBlurSigma);

  /// 页面底色：壁纸模式透明透出壁纸，其它外观跟主题（浅色 / 白色用主题默认）
  Color? pageBgWallpaperClear() => resolve(AppTokens.pageBgWallpaperClear);

  /// 推送设置页输入框文字样式：壁纸模式用 MiSans
  TextStyle pushFieldStyle() => resolve(AppTokens.pushFieldStyle);

  /// 用户自定义主字色（没设回退主题标题字色）
  Color customTitle() => resolve(AppTokens.customTitle);

  /// 用户自定义次字色（没设回退主题说明字色）
  Color customDesc() => resolve(AppTokens.customDesc);

  /// 任务页主字色：壁纸模式跟主题标题字色（WallpaperThemeColors 自己读壁纸版的键），其它外观跟自定义主字色
  Color taskPrimaryText() => resolve(AppTokens.taskPrimaryText);

  /// 任务页次字色：壁纸模式跟主题说明字色，其它外观跟自定义次字色
  Color taskSecondaryText() => resolve(AppTokens.taskSecondaryText);

  /// 关于页标题字色：壁纸模式跟自定义主字色，其它外观跟主题标题字色
  Color aboutTitleText() => resolve(AppTokens.aboutTitleText);

  /// 任务页通知条外壳：壁纸模式连续曲率圆角、无阴影，其它外观圆角 + 投影浮层
  Decoration noticeBarDecoration() => resolve(AppTokens.noticeBarDecoration);

  /// 字体设置页底色：壁纸模式透明透出壁纸，其它外观 bg2Color（赛博下是深灰不是纯黑）
  Color pageBgWallpaperBg2() => resolve(AppTokens.pageBgWallpaperBg2);

  /// 字体设置页「字体颜色」分组里的分隔线和色块描边：壁纸模式淡白，其它外观跟主题分割线色
  Color settingDivider() => resolve(AppTokens.settingDivider);

  /// 京东账号页账号下拉列表卡的投影：壁纸模式不加（外层毛玻璃容器负责层次），其它外观用签到卡片投影
  List<BoxShadow>? jdckPhoneListShadows() =>
      resolve(AppTokens.jdckPhoneListShadows);

  /// 京东账号页账号选择框的轮廓：壁纸模式带细青描边，其它外观不描边
  OutlinedBorder jdckSelectorShape() => resolve(AppTokens.jdckSelectorShape);

  /// 京东账号页账号选择框底色：壁纸模式输入区填充色，其它外观弱化底色
  Color jdckSelectorBg() => resolve(AppTokens.jdckSelectorBg);

  /// 列表内容进场位移：壁纸模式纯淡入、位移 0（毛玻璃卡片整体位移会迫使 BackdropFilter 逐帧重采样模糊），其它外观淡入 + 轻微上移 14 归位
  double contentEntranceOffsetY() => resolve(AppTokens.contentEntranceOffsetY);

  /// 字体：壁纸模式 MiSans，其它外观用主题默认字体
  String? wallpaperFontFamily() => resolve(AppTokens.wallpaperFontFamily);

  /// 是否壁纸模式（只给带参数的令牌内部用）
  bool wallpaperFlag() => resolve(AppTokens.wallpaperFlag);

  /// 状态文字：深色配色用状态色，浅色配色用普通标题色
  Color stateText(Color dark) => onDarkPalette ? dark : titleColor();

  /// 状态文字：深色配色用状态色，浅色配色纯黑
  Color stateText2(Color dark) =>
      onDarkPalette ? dark : AppleColors.textPrimary;

  /// 图标色：深色配色用传入色，浅色配色用主色
  Color stateIcon(Color dark) => onDarkPalette ? dark : _primaryColor;

  /// 确认弹窗按钮底色（深色配色降透明度）
  Color confirmBtnBg(Color color) =>
      onDarkPalette ? color.withValues(alpha: 0.2) : color;

  /// 仪表盘标签底色
  Color dashboardChipBg(Color accent) =>
      onDarkPalette ? accent.withValues(alpha: 0.45) : const Color(0x1F000000);

  /// 任务胶囊卡片描边（置顶加亮）
  Color capsuleBorderColor(bool isPinned) => onDarkPalette
      ? CyberColors.cyan.withValues(alpha: isPinned ? 0.6 : 0.2)
      : Colors.white;

  /// 任务胶囊卡片底色
  Color capsuleCardBg(bool isPinned, bool newPinnedStyle) => onDarkPalette
      ? CyberColors.cardBg
      : (newPinnedStyle
            ? (isPinned ? const Color(0xFFF7F7F7) : const Color(0xFFEDEDF2))
            : (isPinned ? const Color(0xFFEDEDF2) : const Color(0xFFF7F7F7)));

  /// 任务胶囊卡片描边宽度（置顶加粗）
  double capsuleBorderWidth(bool isPinned, bool newPinnedStyle) =>
      onDarkPalette ? (isPinned ? (newPinnedStyle ? 1.25 : 1.5) : 1) : 1;

  /// 京豆签到卡片底色（开模糊时半透明）
  Color jdckChipBg(bool blurEnabled) => onDarkPalette
      ? (blurEnabled ? Colors.black.withValues(alpha: 0.5) : CyberColors.cardBg)
      : (blurEnabled ? const Color(0x80FFFFFF) : AppleColors.bgSecondary);

  /// 运行状态指示投影（深色配色才有）
  List<BoxShadow>? runningShadow(Color color) => onDarkPalette
      ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4)]
      : null;

  /// 色块辉光（深色配色才有）
  List<BoxShadow>? glowShadow(Color color) =>
      onDarkPalette ? [BoxShadow(color: color, blurRadius: 4)] : null;

  /// 日志行文字：深色配色白，浅色配色跟随系统标签色
  Color logText(BuildContext context) => onDarkPalette
      ? CupertinoColors.white
      : CupertinoColors.label.resolveFrom(context);

  /// 日志行次要文字：深色配色固定灰，浅色配色跟随系统次要标签色
  Color logDimText(BuildContext context) => onDarkPalette
      ? const Color(0xFF8D8D8D)
      : CupertinoColors.secondaryLabel.resolveFrom(context);

  /// 登录页历史账号卡片的编辑图标色：壁纸模式按深色配色取，其它外观跟主题说明字色
  Color loginAgreementText(bool isDark) => resolve(AppTokens.wallpaperFlag)
      ? (onDarkPalette
            ? CyberColors.descColor
            : (isDark ? Colors.white54 : Colors.black45))
      : descColor();

  /// 字重：壁纸模式用固定值，其它外观跟全局字重设置（页面把全局字重传进来）
  FontWeight? wallpaperFixedWeight(FontWeight? wallpaper, FontWeight other) =>
      resolve(AppTokens.wallpaperFlag) ? wallpaper : other;

  /// 登录按钮装饰：壁纸模式 G2 连续曲率 + 主色渐变，其它外观主题版圆角 + 登录按钮渐变色
  Decoration loginButtonDecoration(bool canClick) =>
      resolve(AppTokens.wallpaperFlag)
      ? ShapeDecoration(
          gradient: LinearGradient(
            colors: canClick
                ? const [CyberColors.cyan, CyberColors.cyan]
                : [
                    CyberColors.cyan.withValues(alpha: 0.6),
                    CyberColors.cyan.withValues(alpha: 0.6),
                  ],
          ),
          shape: appCornerBorder(radius: AppleColors.radiusButton),
        )
      : BoxDecoration(
          gradient: LinearGradient(
            colors: canClick ? loginButtonColors() : loginButtonColorsSoft(),
          ),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppleColors.radiusButton),
          ),
        );

  /// 输入框装饰：赛博填充 + 青色聚焦描边 + 灰色占位，浅色 / 白色用默认装饰（只给主题版 TextField 用）
  InputDecoration cyberFieldDecoration(String hint) => onDarkPalette
      ? InputDecoration(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.05),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: CyberColors.cyan.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          hintStyle: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 14,
          ),
        ).copyWith(hintText: hint)
      : InputDecoration(hintText: hint);

  /// 字体设置页「字体颜色」分组标题：壁纸模式只有一组，其它外观按当前分段
  String colorGroupTitle(bool cyberGroup) => resolve(AppTokens.wallpaperFlag)
      ? "字体颜色"
      : (cyberGroup ? "深色模式字体颜色" : "浅色模式字体颜色");

  /// 字体设置页分组的默认预览主色（没设自定义颜色时用）：壁纸模式跟主题标题字色，其它外观用分段的固定默认色
  Color colorGroupDefaultPrimary(bool cyberGroup) =>
      resolve(AppTokens.wallpaperFlag)
      ? titleColor()
      : (cyberGroup ? kCyberPrimaryTextDefault : kThemePrimaryTextDefault);

  /// 字体设置页分组的默认预览次色（没设自定义颜色时用）：壁纸模式跟主题说明字色，其它外观用分组的固定默认色
  Color colorGroupDefaultSecondary(bool cyberGroup) =>
      resolve(AppTokens.wallpaperFlag)
      ? descColor()
      : (cyberGroup ? kCyberSecondaryTextDefault : kThemeSecondaryTextDefault);

  /// 京东账号页账号下拉列表卡底色：壁纸模式遮罩色，其它外观按「毛玻璃效果」开关取
  Color jdckPhoneListBg(bool blurEnabled) =>
      resolve(AppTokens.wallpaperFlag) ? jdckShadow() : jdckChipBg(blurEnabled);
}
