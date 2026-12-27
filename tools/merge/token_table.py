# -*- coding: utf-8 -*-
"""阶段 3 外观令牌目录（唯一的事实来源；apply_tokens.py 读它生成代码、校验、替换）。

令牌原则（ADR-0009）：页面不再写 `isCyber ? 甲 : 乙`，颜色一律 `themeColor.xxx()` 取值；每个令牌把
四种外观的取值并排写在一处，取值遵循「外观不变」——赛博 / 壁纸模式沿用旧三目的赛博分支，
浅色 / 白色沿用另一分支；壁纸模式和赛博不同的地方单独写 wallpaper。

TOKENS 每项：name, type（默认 Color）, doc, light, cyber；white 缺省同 light，wallpaper 缺省同 cyber。
light / cyber / wallpaper 是 Dart 表达式，c 代表当前 ThemeColors；"SITE" 表示从第一处旧三目里抄原文。
PARAM_TOKENS 是带参数的令牌（取值依赖运行时变量），直接写方法体，用 onDarkPalette 区分配色。
PAIRS：旧三目「赛博分支|非赛博分支」（空白随意）→ ("token", 名字) 或 ("trivial", 直接替换的表达式)。"""

T_CYBER = "CyberColors.titleWhite"
T_WALL = "_wallpaperPrimaryOf(const Color(0xFFFFFFFF))"
D_CYBER = "CyberColors.descColor"
D_WALL = "_wallpaperSecondaryOf(const Color(0xFF9A9A9A))"
# 两个投影令牌的取值：原来写的是 SITE 占位（从第一处旧三目里抄原文），那两处三目现在已经替换掉，
# 再跑 --write 抄不到会生成占位符，所以把抄到的原文固定在这里。
SITE = {
    "searchCellShadows": (
        "[ BoxShadow( color: const Color(0xFFFAFAFA).withValues(alpha: 0.6), blurRadius: 2, spreadRadius: 0.1, offset: const Offset(0, -1), ), BoxShadow( color: Colors.white.withValues(alpha: 0.5), blurRadius: 3, spreadRadius: 0.2, offset: const Offset(0, 1), ), BoxShadow( color: const Color(0x0A000000), blurRadius: 4, offset: const Offset(0, 1), ), BoxShadow( color: const Color(0x05000000), blurRadius: 2, offset: const Offset(0, 1), ), ]",
        "[ BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.18), blurRadius: 2, spreadRadius: 0.1, offset: const Offset(0, -1), ), BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.06), blurRadius: 4, spreadRadius: 0.2, offset: const Offset(0, 1), ), BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.04), blurRadius: 7, spreadRadius: 0.2, offset: const Offset(0, 3), ), BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.015), blurRadius: 11, spreadRadius: 0.3, offset: const Offset(0, 5), ), ]",
    ),
    "jdckCardShadows": (
        "[ BoxShadow( color: const Color(0xFFF2F2F4).withValues(alpha: 0.6), blurRadius: 2.5, spreadRadius: 0.2, offset: const Offset(0, -1), ), BoxShadow( color: Colors.white.withValues(alpha: 0.16), blurRadius: 8, spreadRadius: 0.4, offset: const Offset(0, 2), ), BoxShadow( color: const Color(0x1F000000), blurRadius: 12, offset: const Offset(0, 4), ), ]",
        "[ BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.28), blurRadius: 2.5, spreadRadius: 0.2, offset: const Offset(0, -1), ), BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.12), blurRadius: 8, spreadRadius: 0.4, offset: const Offset(0, 2), ), BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.08), blurRadius: 14, spreadRadius: 0.5, ), ]",
    ),
}

TOKENS = [
    # ---------- 文字 ----------
    dict(name="titleText", doc="固定标题字色：浅色 / 白色纯黑；赛博跟赛博自定义主字色；壁纸模式跟壁纸版主字色（没设就是白）",
         light="AppleColors.textPrimary", cyber=T_CYBER, wallpaper=T_WALL),
    dict(name="descText", doc="固定说明字色：浅色 / 白色 textSecondary；赛博 / 壁纸模式跟各自的自定义次字色",
         light="AppleColors.textSecondary", cyber=D_CYBER, wallpaper=D_WALL),
    dict(name="hintText", doc="搜索框占位字色", light="AppleColors.textHint", cyber="CyberColors.hintGray"),
    dict(name="searchDescText", doc="搜索框说明字色", light="AppleColors.textHint", cyber=D_CYBER, wallpaper=D_WALL),
    dict(name="faintLabelText", doc="分段标签未选中字色", light="const Color(0xB33C3C43)", cyber="CyberColors.hintGray"),
    dict(name="sheetTitleText", doc="底部弹层标题字色", light="const Color(0xFF1A1A1A)", cyber=T_CYBER, wallpaper=T_WALL),
    dict(name="loginDescText", doc="登录页说明字色", light="const Color(0xff555555)", cyber=D_CYBER, wallpaper=D_WALL),
    dict(name="plainText", doc="不跟自定义字色的正文色：深色配色白，浅色配色黑（确认弹窗标题、底部导航未选中图标）",
         light="Colors.black", cyber="Colors.white"),
    dict(name="fabColor", doc="悬浮按钮 / 小按钮底色：深色配色青色，浅色配色白", light="Colors.white", cyber="CyberColors.cyan"),
    dict(name="dimIcon", doc="弹层里次要图标的颜色",
         light="Colors.black.withValues(alpha: 0.3)", cyber="CyberColors.titleWhite.withValues(alpha: 0.5)",
         wallpaper="_wallpaperPrimaryOf(const Color(0xFFFFFFFF)).withValues(alpha: 0.5)"),
    dict(name="mutedDescText", doc="切换账号页说明字色", light="c.descColor()", cyber="Colors.blueGrey"),
    dict(name="loginLinkText", doc="登录页链接字色", light="c.titleColor()", cyber="CyberColors.cyan"),
    dict(name="searchIcon", doc="搜索框图标色", light="AppleColors.textHint", cyber="CyberColors.cyan"),
    dict(name="selectedText", doc="选择器选中项字色", light="AppleColors.textPrimary", cyber="CyberColors.cyan"),
    dict(name="mutedAccent", doc="弱化强调色：深色配色青色，浅色配色灰蓝（脚本编辑页工具图标、「成功」标签）",
         light="AppColors.success", cyber="CyberColors.cyan"),
    dict(name="accentOrNull", type="Color?", doc="图标色：深色配色青色，浅色配色用组件默认（null）", light="null", cyber="CyberColors.cyan"),
    dict(name="titleOrNull", type="Color?", doc="图标色：深色配色标题白，浅色配色用组件默认（null）",
         light="null", cyber=T_CYBER, wallpaper=T_WALL),
    dict(name="loginCheckColor", doc="登录页复选框对勾颜色", light="Colors.white", cyber="CyberColors.bg"),
    # ---------- 底色 ----------
    dict(name="pageBg", doc="页面底色：浅色 bg2Color；赛博纯黑；壁纸模式透明透出壁纸",
         light="c.bg2Color()", cyber="CyberColors.bg", wallpaper="Colors.transparent"),
    dict(name="pageBgClear", doc="自带背景层的页面底色：浅色 bg2Color；深色配色透明", light="c.bg2Color()", cyber="Colors.transparent"),
    dict(name="pageBgOrNull", type="Color?", doc="页面底色（浅色用主题默认）",
         light="null", cyber="CyberColors.bg", wallpaper="Colors.transparent"),
    dict(name="scaffoldBg", type="Color?", doc="Scaffold 底色：深色配色透明透出 CyberBackground；浅色用主题默认（null）",
         light="null", cyber="Colors.transparent"),
    dict(name="codePageBg", doc="脚本相关页底色：浅色 codeBgColor；深色配色透明", light="c.codeBgColor()", cyber="Colors.transparent"),
    dict(name="cardBg", doc="不透明卡片底色", light="Colors.white", cyber="CyberColors.cardBg"),
    dict(name="historyCardBg", doc="脚本历史卡片底色", light="AppleColors.bgPrimary", cyber="CyberColors.cardBg"),
    dict(name="searchCellBg", doc="搜索框底色", light="AppleColors.bgTertiary", cyber="CyberColors.cardBg"),
    dict(name="badgeBg", doc="首页功能图标角标底色", light="const Color(0xFFF3F3F6)", cyber="CyberColors.cardBg"),
    dict(name="raisedSurfaceBg", doc="浮起表面底色", light="Colors.white", cyber="CyberColors.surfaceRaised"),
    dict(name="chipUnselectedBg", doc="可选中胶囊未选中底色", light="AppleColors.bgSecondary", cyber="Colors.white.withValues(alpha: 0.05)"),
    dict(name="loginFieldFill", doc="登录输入框填充色", light="Colors.white.withValues(alpha: 0.05)",
         white="Colors.black.withValues(alpha: 0.03)", cyber="Colors.white.withValues(alpha: 0.05)"),
    dict(name="navGlassColor", doc="底部导航液态玻璃底色", light="const Color(0x99FFFFFF)", cyber="const Color(0x99121212)"),
    # ---------- 线条 / 投影 ----------
    dict(name="dividerColor", doc="分隔线", light="const Color(0xFFE5E5EA)", cyber="const Color(0x22FFFFFF)"),
    dict(name="glowBorder", doc="搜索框边框", light="AppleColors.glassBorder", cyber="CyberColors.borderGlow"),
    dict(name="glowBorderOrNone", doc="分段标签容器边框", light="Colors.transparent", cyber="CyberColors.borderGlow"),
    dict(name="segmentThumbColor", doc="分段标签滑块底色", light="const Color(0xFFE5E5E5)", cyber="Colors.transparent"),
    dict(name="segmentThumbTopGlow", type="Color?", doc="分段标签滑块顶部高光", light="Colors.white.withValues(alpha: 0.9)", cyber="null"),
    dict(name="segmentThumbBottomGlow", type="Color?", doc="分段标签滑块底部辉光", light="null", cyber="const Color(0x22CCCCCC)"),
    dict(name="segmentThumbShadow", type="List<BoxShadow>?", doc="分段标签滑块投影", light="const [BoxShadow(color: AppleColors.cardShadow, blurRadius: 12, offset: Offset(0, 4))]", cyber="null"),
    dict(name="segmentBgBorder", type="Border", doc="分段标签容器边框（带宽度）", light="Border.all(color: Colors.white, width: 1)",
         cyber="Border.all(color: CyberColors.cyan.withValues(alpha: 0.2), width: 1)"),
    dict(name="loginFieldBorder", doc="登录输入框边框", light="c.title2Color().withValues(alpha: 0.2)", cyber="Colors.transparent"),
    dict(name="historyCardShadow", doc="脚本历史卡片投影色", light="Colors.black.withValues(alpha: 0.06)", cyber="CyberColors.cyan.withValues(alpha: 0.18)"),
    dict(name="searchCellBorder", doc="搜索框（主题版胶囊）边框", light="const Color(0xFFF2F2F4)", cyber="CyberColors.cyan.withValues(alpha: 0.28)"),
    dict(name="sheetGlow", doc="发光弹层高光色", light="Colors.black.withValues(alpha: 0.15)", cyber="CyberColors.cyan.withValues(alpha: 0.4)"),
    dict(name="confirmBorder", doc="确认弹窗边框", light="AppleColors.textPrimary.withValues(alpha: 0.3)", cyber="Colors.white.withValues(alpha: 0.3)"),
    dict(name="dragHandleColor", doc="弹层拖动条颜色", light="Colors.black.withValues(alpha: 0.25)", cyber="Colors.white.withValues(alpha: 0.25)"),
    dict(name="searchCellShadows", type="List<BoxShadow>", doc="搜索框（主题版胶囊）内外投影", light=SITE["searchCellShadows"][0], cyber=SITE["searchCellShadows"][1]),
    dict(name="jdckCardShadows", type="List<BoxShadow>", doc="京豆签到卡片内外投影", light=SITE["jdckCardShadows"][0], cyber=SITE["jdckCardShadows"][1]),
    # ---------- 登录页整组样式 ----------
    dict(name="loginLabelStyle", type="TextStyle", doc="登录页字段标题文字样式",
         light="TextStyle(fontSize: 14, color: c.descColor())", cyber="const TextStyle(fontSize: 14, color: CyberColors.cyan, fontFamily: 'MiSans')"),
    dict(name="loginInputStyle", type="TextStyle", doc="登录页输入文字样式",
         light="TextStyle(fontSize: 16, color: c.title2Color())", cyber="TextStyle(fontSize: 14, color: CyberColors.titleWhite, fontFamily: 'MiSans')",
         wallpaper="TextStyle(fontSize: 14, color: _wallpaperPrimaryOf(const Color(0xFFFFFFFF)), fontFamily: 'MiSans')"),
    dict(name="loginHintStyle", type="TextStyle", doc="登录页输入框占位文字样式",
         light="TextStyle(fontSize: 15, color: c.hintColor())", cyber="TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.3), fontFamily: 'MiSans')"),
    dict(name="loginButtonColors", type="List<Color>", doc="登录按钮渐变色",
         light="[AppleColors.accent, AppleColors.accent.withValues(alpha: 0.85)]", cyber="[CyberColors.cyan, CyberColors.cyan.withValues(alpha: 0.85)]"),
    dict(name="loginButtonColorsSoft", type="List<Color>", doc="登录按钮渐变色（弱化态）",
         light="[AppleColors.accent.withValues(alpha: 0.6), AppleColors.accent.withValues(alpha: 0.6)]",
         cyber="[CyberColors.cyan.withValues(alpha: 0.3), CyberColors.cyan.withValues(alpha: 0.2)]"),
    dict(name="loginTitleWeight", type="FontWeight", doc="登录页标题字重", light="FontWeight.normal", cyber="FontWeight.bold"),
    dict(name="configTitleWeight", type="FontWeight?", doc="配置页分组标题字重", light="FontWeight.w600", cyber="null"),
    # ---------- 京豆签到页 ----------
    dict(name="jdckShadow", doc="京豆签到卡片遮罩色", light="const Color(0x80FFFFFF)", cyber="Colors.black.withValues(alpha: 0.5)"),
    dict(name="jdckFill", doc="京豆签到页输入区填充色", light="Colors.white.withValues(alpha: 0.55)", cyber="Colors.white.withValues(alpha: 0.08)"),
    dict(name="jdckMutedBg", doc="京豆签到页弱化底色", light="AppleColors.bgSecondary", cyber="const Color(0x20FFFFFF)"),
    dict(name="jdckButtonBg", doc="京豆签到页按钮底色", light="_primaryColor", cyber="const Color(0x20FFFFFF)"),
    dict(name="jdckBorder", doc="京豆签到卡片描边色", light="const Color(0x1A000000)", cyber="CyberColors.cyan.withValues(alpha: 0.5)"),
    dict(name="jdckCardRadius", type="double", doc="京豆签到卡片圆角", light="AppleColors.radiusSmall", cyber="12"),
    # ---------- 状态色 ----------
    dict(name="successColor", doc="成功状态色", light="AppColors.success", cyber="CyberColors.neonGreen"),
    dict(name="dangerColor", doc="危险状态色", light="AppColors.danger", cyber="CyberColors.neonRed"),
    dict(name="warningColor", doc="警告状态色", light="AppColors.warning", cyber="CyberColors.neonYellow"),
    dict(name="destructiveColor", doc="删除 / 取消操作色", light="const Color(0xFFFF3B30)", cyber="CyberColors.neonRed"),
    dict(name="successGreenColor", doc="仪表盘成功色（iOS 绿）", light="const Color(0xFF34C759)", cyber="CyberColors.neonGreen"),
    dict(name="successAccentColor", doc="切换账号页成功色", light="AppleColors.accent", cyber="CyberColors.neonGreen"),
    dict(name="dangerSoftColor", doc="切换账号页失败色", light="const Color(0xffFB5858)", cyber="CyberColors.neonRed"),
    dict(name="dangerDeepColor", doc="任务标签：危险（深橙红）", light="AppColors.danger", cyber="const Color(0xFFFF3D00)"),
    dict(name="dangerBrightColor", doc="应用设置标签：危险（亮红）", light="const Color(0xffEA4D3E)", cyber="const Color(0xFFFF3D5C)"),
    dict(name="warningAmberColor", doc="任务标签：警告（琥珀）", light="AppColors.warning", cyber="const Color(0xFFFFC107)"),
    dict(name="purpleChipColor", doc="任务标签：紫色的深色配色替代色", light="AppColors.purple", cyber="const Color(0xFF333333)"),
    dict(name="featureIconAccent", doc="首页功能图标描边色", light="const Color(0xFF009B9F)", cyber="const Color(0xFF7CF8FF)"),
    dict(name="idleStateColor", doc="任务空闲状态色", light="const Color(0xFFB0B0B8)", cyber="CyberColors.idleGray", wallpaper="const Color(0xFF57575D)"),
    # ---------- 字号 ----------
    dict(name="fontSizeBody", type="double", doc="正文小字", light="13", cyber="12"),
    dict(name="fontSizeTitle", type="double", doc="仪表盘卡片标题", light="17", cyber="15"),
    dict(name="fontSizeCaption", type="double", doc="仪表盘表格文字", light="12", cyber="11"),
    dict(name="fontSizeValue", type="double", doc="仪表盘统计数值", light="17", cyber="18"),
    dict(name="fontSizeHero", type="double", doc="仪表盘版本号", light="17", cyber="20"),
    dict(name="fontSizeMicro", type="double", doc="仪表盘图表刻度", light="10", cyber="9"),
    dict(name="fontSizeSm", type="double", doc="任务相关列表正文", light="15", cyber="14"),
    dict(name="fontSizeCount", type="double", doc="任务结果页数量", light="18", cyber="20"),
    dict(name="fontSizeName", type="double", doc="环境变量名称", light="17", cyber="16"),
    dict(name="fontSizeMeta", type="double", doc="环境变量备注", light="13", cyber="14"),
    dict(name="fontSizePageTitle", type="double", doc="次级页面标题", light="16", cyber="15"),
    # ---------- 间距 / 透明度 ----------
    dict(name="cardMargin", type="double", doc="列表卡片左右边距", light="AppleColors.spaceMd", cyber="12"),
    dict(name="listGap", type="double", doc="列表项内边距和间距", light="AppleColors.spaceMd", cyber="15"),
    dict(name="editOverlayShadowAlpha", type="double", doc="编辑模式遮罩投影透明度", light="0.10", cyber="0.55"),
    dict(name="slideActionBorderAlpha", type="double", doc="滑动操作按钮描边透明度", light="0.28", cyber="0.6"),
    dict(name="slideActionFillAlpha", type="double", doc="滑动操作按钮填充透明度", light="0.10", cyber="0.15"),
    dict(name="featureIconFillStrongAlpha", type="double", doc="首页功能图标强填充透明度", light="0.22", cyber="0.24"),
    dict(name="featureIconSoftAlpha", type="double", doc="首页功能图标柔光透明度", light="0.24", cyber="0.28"),
    dict(name="logBorderAlpha", type="double", doc="日志行边框透明度", light="0.35", cyber="0.55"),
    dict(name="searchCellBgAlpha", type="double", doc="搜索框底色透明度", light="0.85", cyber="0.5"),
    dict(name="searchCellBorderWidth", type="double", doc="搜索框边框宽度", light="1", cyber="0.5"),
    dict(name="dashboardChipShadowAlpha", type="double", doc="仪表盘标签投影透明度", light="0.12", cyber="0.5"),
    dict(name="navGlassSaturation", type="double", doc="底部导航液态玻璃饱和度", light="1.4", cyber="1.2"),
    dict(name="dashboardClip", type="Clip", doc="仪表盘标签裁剪", light="Clip.none", cyber="Clip.antiAlias"),
]

# ---------- 壁纸模式分支收敛（wallpaperMode ? 甲 : 乙） ----------
# 阶段 2 批量替换留下的外观三目：壁纸模式取「壁纸分支」，浅色 / 白色 / 赛博都取「其它分支」。
# 写法 wp(name, doc, 壁纸分支, 其它分支, type=...)；apply_tokens.py 按「壁纸分支 | 其它分支」匹配页面里的三目，
# 校验令牌取值和三目原文逐一相同后再替换。页面私有的取值（依赖页面里的变量）不走这里，在页面里定义私有 AppToken。
def wp(name, doc, wallpaper, other, type="Color"):
    return dict(name=name, type=type, doc=doc, light=other, white=other, cyber=other, wallpaper=wallpaper, wp=True)


TOKENS += [
    wp(name="adaptiveTitle", doc="标题字色：壁纸模式取赛博 / 壁纸版主字色，其它外观跟主题标题字色",
       wallpaper="CyberColors.titleWhite", other="c.titleColor()"),
    wp(name="adaptiveDesc", doc="说明字色：壁纸模式取赛博 / 壁纸版次字色，其它外观跟主题说明字色",
       wallpaper="CyberColors.descColor", other="c.descColor()"),
    wp(name="titleTextOrTheme", doc="标题字色：壁纸模式用固定主字色，其它外观跟主题标题字色",
       wallpaper="c.titleText()", other="c.titleColor()"),
    wp(name="searchDescOrTheme", doc="说明字色：壁纸模式用搜索框说明色，其它外观跟主题说明色",
       wallpaper="c.searchDescText()", other="c.descColor()"),
    wp(name="loginDescOrTheme", doc="说明字色：壁纸模式用登录页说明色，其它外观跟主题说明色",
       wallpaper="c.loginDescText()", other="c.descColor()"),
    wp(name="searchDescOrHint", doc="搜索框次要文字 / 图标色：壁纸模式用说明色，其它外观用占位色",
       wallpaper="c.searchDescText()", other="c.hintText()"),
    wp(name="codeBgWallpaperClear", doc="脚本页底色：壁纸模式透明透出壁纸，其它外观用脚本页底色",
       wallpaper="Colors.transparent", other="c.codeBgColor()"),
    wp(name="cyanOrPrimary", doc="强调色：壁纸模式青色，其它外观主题主色",
       wallpaper="CyberColors.cyan", other="_primaryColor"),
    wp(name="cyanSoftOrDesc", doc="订阅页定时规则字色：壁纸模式淡青色，其它外观跟主题说明色",
       wallpaper="CyberColors.cyan.withValues(alpha: 0.7)", other="c.descColor()"),
    wp(name="loginInputTextStyle", type="TextStyle", doc="登录输入框文字样式",
       wallpaper="c.loginInputStyle()", other="TextStyle(fontSize: 16, color: c.titleColor())"),
    wp(name="loginHintTextStyle", type="TextStyle", doc="登录输入框占位文字样式",
       wallpaper="c.loginHintStyle()", other="TextStyle(fontSize: 15, color: c.hintColor())"),
    wp(name="cardStrokeOrNull", type="Color?", doc="卡片描边：壁纸模式青色描边，其它外观不描（用组件默认）",
       wallpaper="CyberColors.cardStroke", other="null"),
    wp(name="monoFontElseNone", type="String?", doc="等宽字体：壁纸模式不指定，其它外观用赛博等宽字体",
       wallpaper="null", other="CyberColors.monoFont"),
    wp(name="wallpaperOnlyGap", type="double", doc="间距：壁纸模式 16，其它外观 0",
       wallpaper="AppleColors.spaceMd", other="0"),
    wp(name="themeOnlyGap", type="double", doc="间距：壁纸模式 0，其它外观 16",
       wallpaper="0", other="AppleColors.spaceMd"),
    wp(name="sourceCardBlurSigma", type="double", doc="卡片展开转场里源卡片的模糊值：壁纸模式跟随卡片模糊设置，其它外观 0",
       wallpaper="SpUtil.getDouble(spCardBlurSigma, defValue: 4)", other="0"),
    wp(name="pageBgWallpaperClear", type="Color?", doc="页面底色：壁纸模式透明透出壁纸，其它外观跟主题（浅色 / 白色用主题默认）",
       wallpaper="Colors.transparent", other="c.pageBgOrNull()"),
    wp(name="pushFieldStyle", type="TextStyle", doc="推送设置页输入框文字样式：壁纸模式用 MiSans",
       wallpaper="TextStyle(fontSize: 14, color: c.titleOrNull(), fontFamily: 'MiSans')",
       other="TextStyle(fontSize: 14, color: c.titleOrNull())"),
    # 用户自定义字色（字体设置页设的；没设回退主题字色）。键和回退跟 ThemeViewModel 的
    # customPrimaryTextColor / customSecondaryTextColor 一致：浅色 / 白色读主题版的键，赛博读赛博的键，壁纸模式读壁纸版的键
    dict(name="customTitle", doc="用户自定义主字色（没设回退主题标题字色）",
         light="_customOf(spThemePrimaryTextColor, c.titleColor())", white="_customOf(spThemePrimaryTextColor, c.titleColor())",
         cyber="_customOf(_cyberPrimaryTextKey, c.titleColor())", wallpaper="_customOf(spPrimaryTextColor, c.titleColor())"),
    dict(name="customDesc", doc="用户自定义次字色（没设回退主题说明字色）",
         light="_customOf(spThemeSecondaryTextColor, c.descColor())", white="_customOf(spThemeSecondaryTextColor, c.descColor())",
         cyber="_customOf(_cyberSecondaryTextKey, c.descColor())", wallpaper="_customOf(spSecondaryTextColor, c.descColor())"),
    wp(name="taskPrimaryText", doc="任务页主字色：壁纸模式跟主题标题字色（WallpaperThemeColors 自己读壁纸版的键），其它外观跟自定义主字色",
       wallpaper="c.titleColor()", other="c.customTitle()"),
    wp(name="taskSecondaryText", doc="任务页次字色：壁纸模式跟主题说明字色，其它外观跟自定义次字色",
       wallpaper="c.descColor()", other="c.customDesc()"),
    wp(name="aboutTitleText", doc="关于页标题字色：壁纸模式跟自定义主字色，其它外观跟主题标题字色",
       wallpaper="c.customTitle()", other="c.titleColor()"),
    wp(name="noticeBarDecoration", type="Decoration",
       doc="任务页通知条外壳：壁纸模式连续曲率圆角、无阴影，其它外观圆角 + 投影浮层",
       wallpaper="ShapeDecoration(color: c.blackAndWhite(), shape: appCornerBorder(radius: 18))",
       other="BoxDecoration(color: c.blackAndWhite(), borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(spreadRadius: 0, color: Color(0x4d000000), blurRadius: 15, offset: Offset(0, 2))])"),
    wp(name="pageBgWallpaperBg2", doc="字体设置页底色：壁纸模式透明透出壁纸，其它外观 bg2Color（赛博下是深灰不是纯黑）",
       wallpaper="Colors.transparent", other="c.bg2Color()"),
    wp(name="settingDivider", doc="字体设置页「字体颜色」分组里的分隔线和色块描边：壁纸模式淡白，其它外观跟主题分割线色",
       wallpaper="const Color(0x33FFFFFF)", other="c.settingBordorColor()"),
    wp(name="jdckPhoneListShadows", type="List<BoxShadow>?",
       doc="京东账号页账号下拉列表卡的投影：壁纸模式不加（外层毛玻璃容器负责层次），其它外观用签到卡片投影",
       wallpaper="null", other="c.jdckCardShadows()"),
    wp(name="jdckSelectorShape", type="OutlinedBorder",
       doc="京东账号页账号选择框的轮廓：壁纸模式带细青描边，其它外观不描边",
       wallpaper="appCornerBorder(radius: AppleColors.radiusButton, side: BorderSide(color: CyberColors.cardStroke, width: 0.5))",
       other="appCornerBorder(radius: AppleColors.radiusButton)"),
    wp(name="jdckSelectorBg", doc="京东账号页账号选择框底色：壁纸模式输入区填充色，其它外观弱化底色",
       wallpaper="c.jdckFill()", other="c.jdckMutedBg()"),
    wp(name="contentEntranceOffsetY", type="double",
       doc="列表内容进场位移：壁纸模式纯淡入、位移 0（毛玻璃卡片整体位移会迫使 BackdropFilter 逐帧重采样模糊），其它外观淡入 + 轻微上移 14 归位",
       wallpaper="0", other="14"),
    wp(name="wallpaperFontFamily", type="String?", doc="字体：壁纸模式 MiSans，其它外观用主题默认字体",
       wallpaper="'MiSans'", other="null"),
    # 给带参数的令牌 wallpaperFixedWidth / wallpaperFixedWeight 判断「是不是壁纸模式」用，页面不要取它
    dict(name="wallpaperFlag", type="bool", doc="是否壁纸模式（只给带参数的令牌内部用）",
         light="false", white="false", cyber="false", wallpaper="true"),
]


PARAM_TOKENS = [
    dict(name="stateText", params="Color dark", rtype="Color", doc="状态文字：深色配色用状态色，浅色配色用普通标题色",
         body="onDarkPalette ? dark : titleColor()"),
    dict(name="stateText2", params="Color dark", rtype="Color", doc="状态文字：深色配色用状态色，浅色配色纯黑",
         body="onDarkPalette ? dark : AppleColors.textPrimary"),
    dict(name="stateIcon", params="Color dark", rtype="Color", doc="图标色：深色配色用传入色，浅色配色用主色",
         body="onDarkPalette ? dark : _primaryColor"),
    dict(name="confirmBtnBg", params="Color color", rtype="Color", doc="确认弹窗按钮底色（深色配色降透明度）",
         body="onDarkPalette ? color.withValues(alpha: 0.2) : color"),
    dict(name="dashboardChipBg", params="Color accent", rtype="Color", doc="仪表盘标签底色",
         body="onDarkPalette ? accent.withValues(alpha: 0.45) : const Color(0x1F000000)"),
    dict(name="capsuleBorderColor", params="bool isPinned", rtype="Color", doc="任务胶囊卡片描边（置顶加亮）",
         body="onDarkPalette ? CyberColors.cyan.withValues(alpha: isPinned ? 0.6 : 0.2) : Colors.white"),
    dict(name="capsuleCardBg", params="bool isPinned, bool newPinnedStyle", rtype="Color", doc="任务胶囊卡片底色",
         body="onDarkPalette\n"
              "        ? CyberColors.cardBg\n"
              "        : (newPinnedStyle\n"
              "            ? (isPinned ? const Color(0xFFF7F7F7) : const Color(0xFFEDEDF2))\n"
              "            : (isPinned ? const Color(0xFFEDEDF2) : const Color(0xFFF7F7F7)))"),
    dict(name="capsuleBorderWidth", params="bool isPinned, bool newPinnedStyle", rtype="double", doc="任务胶囊卡片描边宽度（置顶加粗）",
         body="onDarkPalette ? (isPinned ? (newPinnedStyle ? 1.25 : 1.5) : 1) : 1"),
    dict(name="jdckChipBg", params="bool blurEnabled", rtype="Color", doc="京豆签到卡片底色（开模糊时半透明）",
         body="onDarkPalette\n"
              "        ? (blurEnabled ? Colors.black.withValues(alpha: 0.5) : CyberColors.cardBg)\n"
              "        : (blurEnabled ? const Color(0x80FFFFFF) : AppleColors.bgSecondary)"),
    dict(name="runningShadow", params="Color color", rtype="List<BoxShadow>?", doc="运行状态指示投影（深色配色才有）",
         body="onDarkPalette ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4)] : null"),
    dict(name="glowShadow", params="Color color", rtype="List<BoxShadow>?", doc="色块辉光（深色配色才有）",
         body="onDarkPalette ? [BoxShadow(color: color, blurRadius: 4)] : null"),
    dict(name="logText", params="BuildContext context", rtype="Color", doc="日志行文字：深色配色白，浅色配色跟随系统标签色",
         body="onDarkPalette ? CupertinoColors.white : CupertinoColors.label.resolveFrom(context)"),
    dict(name="logDimText", params="BuildContext context", rtype="Color", doc="日志行次要文字：深色配色固定灰，浅色配色跟随系统次要标签色",
         body="onDarkPalette ? const Color(0xFF8D8D8D) : CupertinoColors.secondaryLabel.resolveFrom(context)"),
    dict(name="loginAgreementText", params="bool isDark", rtype="Color",
         doc="登录页历史账号卡片的编辑图标色：壁纸模式按深色配色取，其它外观跟主题说明字色",
         body="resolve(AppTokens.wallpaperFlag)\n"
              "        ? (onDarkPalette ? CyberColors.descColor : (isDark ? Colors.white54 : Colors.black45))\n"
              "        : descColor()"),
]

P = "Colors.transparent"
CYAN = "CyberColors.cyan"

# 旧三目 → 令牌 / 直接替换。trivial 的表达式原样放回页面。
PAIRS = {
    # 青色就是主色：直接换成主色
    # 青色 = 赛博 / 壁纸模式的主色；非赛博分支原样保留（SELF_B）
    f"{CYAN} | primaryColor": ("trivial", "SELF_B"),
    f"{CYAN} | theme.primaryColor": ("trivial", "SELF_B"),
    f"{CYAN} | AppleColors.accent": ("trivial", "ref.watch(themeProvider).primaryColor"),
    f"{CYAN} | (wallpaperMode ? AppleColors.accent : themeModel.primaryColor)": ("trivial", "themeModel.primaryColor"),
    f"{CYAN} | Theme.of( context, ).appBarTheme.iconTheme?.color": ("trivial", "Theme.of(context).appBarTheme.iconTheme?.color"),
    # 已有令牌
    f"{T_CYBER} | ref.watch(themeProvider).themeColor.titleColor()": ("trivial", "SELF_B"),
    f"{D_CYBER} | ref.read(themeProvider).themeColor.descColor()": ("trivial", "SELF_B"),
    # 两边同值
    "const Color(0xFFA356D6) | const Color(0xffA356D6)": ("trivial", "AppColors.purple"),
    "CyberColors.bg | Colors.black": ("trivial", "Colors.black"),
    "11 | 11": ("trivial", "11"),
    "12 | 12": ("trivial", "12"),
    "const SizedBox.shrink() | const SizedBox.shrink()": ("trivial", "const SizedBox.shrink()"),
    "SystemUiOverlayStyle.light | (ref.watch(themeProvider).themeMode == modeDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)":
        ("trivial", "systemUiOverlayStyleFor(ref.watch(themeProvider).themeMode)"),
    # 文字
    f"{T_CYBER} | AppleColors.textPrimary": ("token", "titleText"),
    f"{T_CYBER} | ref.watch(themeProvider).themeColor.title2Color()": ("token", "titleText"),
    f"{D_CYBER} | AppleColors.textSecondary": ("token", "descText"),
    "ref .watch(themeProvider) .themeColor .descColor() | AppleColors.textSecondary": ("token", "descText"),
    f"{D_CYBER} | AppleColors.textHint": ("token", "searchDescText"),
    f"CyberColors.hintGray | AppleColors.textHint": ("token", "hintText"),
    f"CyberColors.hintGray | const Color(0xB33C3C43)": ("token", "faintLabelText"),
    f"{T_CYBER} | const Color(0xFF1A1A1A)": ("token", "sheetTitleText"),
    f"{D_CYBER} | const Color(0xff555555)": ("token", "loginDescText"),
    "Colors.white | AppleColors.textPrimary": ("token", "plainText"),
    "Colors.white | Colors.black": ("token", "plainText"),
    f"{CYAN} | Colors.white": ("token", "fabColor"),
    f"{T_CYBER}.withValues(alpha: 0.5) | Colors.black.withValues(alpha: 0.3)": ("token", "dimIcon"),
    f"Colors.blueGrey | ref.watch(themeProvider).themeColor.descColor()": ("token", "mutedDescText"),
    f"{CYAN} | ref.read(themeProvider).themeColor.titleColor()": ("token", "loginLinkText"),
    f"{CYAN} | AppleColors.textHint": ("token", "searchIcon"),
    f"{CYAN} | AppleColors.textPrimary": ("token", "selectedText"),
    f"{CYAN} | const Color(0xff5D5E70)": ("token", "mutedAccent"),
    f"{CYAN} | null": ("token", "accentOrNull"),
    f"{T_CYBER} | null": ("token", "titleOrNull"),
    "CyberColors.bg | Colors.white": ("token", "loginCheckColor"),
    # 底色
    f"CyberColors.bg | ref.watch(themeProvider).themeColor.bg2Color()": ("token", "pageBg"),
    f"{P} | ref.watch(themeProvider).themeColor.bg2Color()": ("token", "pageBgClear"),
    f"CyberColors.bg | null": ("token", "pageBgOrNull"),
    f"{P} | null": ("token", "scaffoldBg"),
    f"{P} | ref.watch(themeProvider).themeColor.codeBgColor()": ("token", "codePageBg"),
    "CyberColors.cardBg | Colors.white": ("token", "cardBg"),
    "CyberColors.cardBg | AppleColors.bgSecondary": ("token", "cardBg"),
    "CyberColors.cardBg | AppleColors.cardBgSolid": ("token", "cardBg"),
    "CyberColors.cardBg | AppleColors.bgPrimary": ("token", "historyCardBg"),
    "CyberColors.cardBg | AppleColors.bgTertiary": ("token", "searchCellBg"),
    "CyberColors.cardBg | const Color(0xFFF3F3F6)": ("token", "badgeBg"),
    "CyberColors.surfaceRaised | Colors.white": ("token", "raisedSurfaceBg"),
    "CyberColors.surfaceRaised | CupertinoColors.white": ("token", "raisedSurfaceBg"),
    "CyberColors.surfaceRaised | const Color(0xFFFFFFFF)": ("token", "raisedSurfaceBg"),
    "Colors.white.withValues(alpha: 0.05) | AppleColors.bgSecondary": ("token", "chipUnselectedBg"),
    "Colors.white.withValues(alpha: 0.05) | (ref.watch(themeProvider).themeMode == modeWhite ? Colors.black.withValues(alpha: 0.03) : Colors.white.withValues(alpha: 0.05))":
        ("token", "loginFieldFill"),
    "const Color(0x99121212) | const Color(0x99FFFFFF)": ("token", "navGlassColor"),
    # 线条 / 投影
    "const Color(0x22FFFFFF) | const Color(0xFFE5E5EA)": ("token", "dividerColor"),
    "CyberColors.borderGlow | AppleColors.glassBorder": ("token", "glowBorder"),
    f"CyberColors.borderGlow | {P}": ("token", "glowBorderOrNone"),
    f"{P} | const Color(0xFFE5E5E5)": ("token", "segmentThumbColor"),
    f"null | Colors.white.withValues(alpha: 0.9)": ("token", "segmentThumbTopGlow"),
    f"const Color(0x22CCCCCC) | null": ("token", "segmentThumbBottomGlow"),
    f"null | const [ BoxShadow( color: AppleColors.cardShadow, blurRadius: 12, offset: Offset(0, 4), ), ]": ("token", "segmentThumbShadow"),
    f"Border.all(color: {CYAN}.withValues(alpha: 0.2), width: 1) | Border.all(color: Colors.white, width: 1)": ("token", "segmentBgBorder"),
    f"{P} | ref .watch(themeProvider) .themeColor .title2Color() .withValues(alpha: 0.2)": ("token", "loginFieldBorder"),
    f"{CYAN}.withValues(alpha: 0.18) | Colors.black.withValues(alpha: 0.06)": ("token", "historyCardShadow"),
    f"{CYAN}.withValues(alpha: 0.28) | const Color(0xFFF2F2F4)": ("token", "searchCellBorder"),
    f"{CYAN}.withValues(alpha: 0.4) | Colors.black.withValues(alpha: 0.15)": ("token", "sheetGlow"),
    "Colors.white.withValues(alpha: 0.3) | AppleColors.textPrimary.withValues(alpha: 0.3)": ("token", "confirmBorder"),
    "Colors.white.withValues(alpha: 0.25) | Colors.black.withValues(alpha: 0.25)": ("token", "dragHandleColor"),
    # 登录页
    "const TextStyle( fontSize: 14, color: CyberColors.cyan, fontFamily: 'MiSans', ) | TextStyle( fontSize: 14, color: ref.watch(themeProvider).themeColor.descColor(), )": ("token", "loginLabelStyle"),
    "TextStyle( fontSize: 14, color: CyberColors.titleWhite, fontFamily: 'MiSans', ) | TextStyle( fontSize: 16, color: ref.watch(themeProvider).themeColor.title2Color(), )": ("token", "loginInputStyle"),
    "TextStyle( fontSize: 14, color: Colors.white.withValues(alpha: 0.3), fontFamily: 'MiSans', ) | TextStyle( fontSize: 15, color: ref.watch(themeProvider).themeColor.hintColor(), )": ("token", "loginHintStyle"),
    f"[ {CYAN}, {CYAN}.withValues(alpha: 0.85), ] | [ AppleColors.accent, AppleColors.accent.withValues(alpha: 0.85), ]": ("token", "loginButtonColors"),
    f"[ {CYAN}.withValues(alpha: 0.3), {CYAN}.withValues(alpha: 0.2), ] | [ AppleColors.accent.withValues(alpha: 0.6), AppleColors.accent.withValues(alpha: 0.6), ]": ("token", "loginButtonColorsSoft"),
    "FontWeight.bold | FontWeight.normal": ("token", "loginTitleWeight"),
    "null | FontWeight.w600": ("token", "configTitleWeight"),
    # 京豆签到页
    "Colors.black.withValues(alpha: 0.5) | const Color(0x80FFFFFF)": ("token", "jdckShadow"),
    "Colors.white.withValues(alpha: 0.08) | Colors.white.withValues(alpha: 0.55)": ("token", "jdckFill"),
    "const Color(0x20FFFFFF) | AppleColors.bgSecondary": ("token", "jdckMutedBg"),
    "const Color(0x20FFFFFF) | primaryColor": ("token", "jdckButtonBg"),
    f"{CYAN}.withValues(alpha: 0.5) | const Color(0x1A000000)": ("token", "jdckBorder"),
    "12 | AppleColors.radiusSmall": ("token", "jdckCardRadius"),
    # 状态色
    "CyberColors.neonGreen | AppColors.success": ("token", "successColor"),
    "CyberColors.neonRed | AppColors.danger": ("token", "dangerColor"),
    "CyberColors.neonRed | const Color(0xffEA4D3E)": ("token", "dangerColor"),
    "CyberColors.neonYellow | AppColors.warning": ("token", "warningColor"),
    "CyberColors.neonRed | const Color(0xFFFF3B30)": ("token", "destructiveColor"),
    "CyberColors.neonGreen | const Color(0xFF34C759)": ("token", "successGreenColor"),
    "CyberColors.neonGreen | AppleColors.accent": ("token", "successAccentColor"),
    "CyberColors.neonRed | const Color(0xffFB5858)": ("token", "dangerSoftColor"),
    "const Color(0xFFFF3D00) | AppColors.danger": ("token", "dangerDeepColor"),
    "const Color(0xFFFF3D5C) | const Color(0xffEA4D3E)": ("token", "dangerBrightColor"),
    "const Color(0xFF00F0FF) | AppColors.success": ("token", "mutedAccent"),
    "const Color(0xFF00F0FF) | const Color(0xff5D5E70)": ("token", "mutedAccent"),
    "const Color(0xFFFFC107) | AppColors.warning": ("token", "warningAmberColor"),
    "const Color(0xFF333333) | AppColors.purple": ("token", "purpleChipColor"),
    "const Color(0xFF7CF8FF) | const Color(0xFF009B9F)": ("token", "featureIconAccent"),
    "(wallpaperMode ? const Color(0xFF57575D) : CyberColors.idleGray) | const Color(0xFFB0B0B8)": ("token", "idleStateColor"),
    # 字号 / 间距 / 透明度
    "12 | 13": ("token", "fontSizeBody"),
    "15 | 17": ("token", "fontSizeTitle"),
    "11 | 12": ("token", "fontSizeCaption"),
    "18 | 17": ("token", "fontSizeValue"),
    "20 | 17": ("token", "fontSizeHero"),
    "9 | 10": ("token", "fontSizeMicro"),
    "14 | 15": ("token", "fontSizeSm"),
    "20 | 18": ("token", "fontSizeCount"),
    "16 | 17": ("token", "fontSizeName"),
    "14 | 13": ("token", "fontSizeMeta"),
    "15 | 16": ("token", "fontSizePageTitle"),
    "12 | AppleColors.spaceMd": ("token", "cardMargin"),
    "15 | AppleColors.spaceMd": ("token", "listGap"),
    "0.55 | 0.10": ("token", "editOverlayShadowAlpha"),
    "0.6 | 0.28": ("token", "slideActionBorderAlpha"),
    "0.15 | 0.10": ("token", "slideActionFillAlpha"),
    "0.24 | 0.22": ("token", "featureIconFillStrongAlpha"),
    "0.28 | 0.24": ("token", "featureIconSoftAlpha"),
    "0.55 | 0.35": ("token", "logBorderAlpha"),
    "0.5 | 0.85": ("token", "searchCellBgAlpha"),
    "0.5 | 1": ("token", "searchCellBorderWidth"),
    "0.5 | 0.12": ("token", "dashboardChipShadowAlpha"),
    "1.2 | 1.4": ("token", "navGlassSaturation"),
    "Clip.antiAlias | Clip.none": ("token", "dashboardClip"),
    # 带参数的令牌
    "color | AppleColors.textPrimary": ("param", "stateText2(color)"),
    "countColor | AppleColors.textPrimary": ("param", "stateText2(countColor)"),
    "stateColor | ref.watch(themeProvider).themeColor.titleColor()": ("param", "stateText(stateColor)"),
    "statusColor | ref.watch(themeProvider).themeColor.titleColor()": ("param", "stateText(statusColor)"),
    "subTextColor | primaryColor": ("param", "stateIcon(subTextColor)"),
    "btnColor.withValues(alpha: 0.2) | btnColor": ("param", "confirmBtnBg(btnColor)"),
    "widget.primaryColor.withValues(alpha: 0.45) | const Color(0x1F000000)": ("param", "dashboardChipBg(widget.primaryColor)"),
    f"{CYAN}.withValues(alpha: isPinned ? 0.6 : 0.2) | Colors.white": ("param", "capsuleBorderColor(isPinned)"),
    "(isPinned ? (newPinnedStyle ? 1.25 : 1.5) : 1) | 1": ("param", "capsuleBorderWidth(isPinned, newPinnedStyle)"),
    "(blurEnabled ? Colors.black.withValues(alpha: 0.5) : CyberColors.cardBg) | (blurEnabled ? const Color(0x80FFFFFF) : AppleColors.bgSecondary)": ("param", "jdckChipBg(blurEnabled)"),
    "[ BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4), ] | null": ("param", "runningShadow(color)"),
    "[BoxShadow(color: color, blurRadius: 4)] | null": ("param", "glowShadow(color)"),
    "CupertinoColors.white | CupertinoColors.label.resolveFrom(context)": ("param", "logText(context)"),
    "const Color(0xFF8D8D8D) | CupertinoColors.secondaryLabel.resolveFrom(context)": ("param", "logDimText(context)"),
    f"{D_CYBER} | (isDark ? Colors.white54 : Colors.black45)": ("param", "loginAgreementText(isDark)"),
}

# 用前缀匹配的组（原文太长，按键里写不下）：按「甲|乙」开头的文本匹配
PAIR_PREFIX = {
    "[ BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.18), blurRadius: 2,": ("token", "searchCellShadows"),
    "[ BoxShadow( color: CyberColors.cyan.withValues(alpha: 0.28), blurRadius: 2.5,": ("token", "jdckCardShadows"),
    "CyberColors.cardBg | newPinnedStyle ? (isPinned ? const Color(0xFFF7F7F7) : const Color(0xFFEDEDF2)) : (isPinned ? const Color(0xFFEDEDF2) : const Color(0xFFF7F7F7))": ("param", "capsuleCardBg(isPinned, newPinnedStyle)"),
}

# 校验时按「值相等」放行的组合（令牌写法和原分支写法不同但取值相同）
# (令牌, 列, 原文这一侧的规范值, 令牌这一侧的规范值)
EQUIV_OK = {
    ("titleText", "light", "c.title2Color()", "#FF000000"),
    ("descText", "light", "c.descColor()", "#993C3C43"),
    ("descText", "cyber", "c.descColor()", "CyberColors.descColor"),
    ("loginFieldFill", "light", "ref.watch(themeProvider).themeMode==modeWhite?Colors.black.withValues(alpha:0.03):Colors.white.withValues(alpha:0.05)", "Colors.white.withValues(alpha:0.05)"),
    ("jdckButtonBg", "light", "primaryColor", "_primaryColor"),
    ("idleStateColor", "cyber", "wallpaperMode ? const Color(0xFF57575D) : CyberColors.idleGray", "#FF4A4A4A"),
    ("raisedSurfaceBg", "light", "CupertinoColors.white", "#FFFFFFFF"),
}

# 壁纸模式分支收敛用到的带参数令牌（见上面 wp(...) 那一组）
PARAM_TOKENS.append(
    dict(name="wallpaperFixedWeight", params="FontWeight? wallpaper, FontWeight other", rtype="FontWeight?",
         doc="字重：壁纸模式用固定值，其它外观跟全局字重设置（页面把全局字重传进来）",
         body="resolve(AppTokens.wallpaperFlag) ? wallpaper : other"),
)
# 登录按钮装饰（壁纸模式和其它外观的形状、渐变都不同，页面只传能不能点）
PARAM_TOKENS.append(
    dict(name="loginButtonDecoration", params="bool canClick", rtype="Decoration",
         doc="登录按钮装饰：壁纸模式 G2 连续曲率 + 主色渐变，其它外观主题版圆角 + 登录按钮渐变色",
         body="resolve(AppTokens.wallpaperFlag)\n"
              "        ? ShapeDecoration(\n"
              "            gradient: LinearGradient(\n"
              "              colors: canClick\n"
              "                  ? const [CyberColors.cyan, CyberColors.cyan]\n"
              "                  : [CyberColors.cyan.withValues(alpha: 0.6), CyberColors.cyan.withValues(alpha: 0.6)],\n"
              "            ),\n"
              "            shape: appCornerBorder(radius: AppleColors.radiusButton),\n"
              "          )\n"
              "        : BoxDecoration(\n"
              "            gradient: LinearGradient(\n"
              "              colors: canClick ? loginButtonColors() : loginButtonColorsSoft(),\n"
              "            ),\n"
              "            borderRadius: const BorderRadius.all(\n"
              "              Radius.circular(AppleColors.radiusButton),\n"
              "            ),\n"
              "          )"),
)

# 推送设置页输入框的装饰：原来在 base/ui/cyber/cyber_dialog.dart 的 CyberInputDecoration（其余弹窗已无人用）
PARAM_TOKENS.append(
    dict(name="cyberFieldDecoration", params="String hint", rtype="InputDecoration",
         doc="输入框装饰：赛博填充 + 青色聚焦描边 + 灰色占位，浅色 / 白色用默认装饰（只给主题版 TextField 用）",
         body="onDarkPalette\n"
              "        ? InputDecoration(\n"
              "            filled: true,\n"
              "            fillColor: Colors.white.withValues(alpha: 0.05),\n"
              "            enabledBorder: OutlineInputBorder(\n"
              "              borderRadius: BorderRadius.circular(14),\n"
              "              borderSide: BorderSide.none,\n"
              "            ),\n"
              "            focusedBorder: OutlineInputBorder(\n"
              "              borderRadius: BorderRadius.circular(14),\n"
              "              borderSide: BorderSide(\n"
              "                color: CyberColors.cyan.withValues(alpha: 0.5),\n"
              "                width: 1,\n"
              "              ),\n"
              "            ),\n"
              "            contentPadding: const EdgeInsets.symmetric(\n"
              "              horizontal: 16,\n"
              "              vertical: 12,\n"
              "            ),\n"
              "            hintStyle: TextStyle(\n"
              "              color: Colors.white.withValues(alpha: 0.3),\n"
              "              fontSize: 14,\n"
              "            ),\n"
              "          ).copyWith(hintText: hint)\n"
              "        : InputDecoration(hintText: hint)"),
)

# 字体设置页（text_size_page）：壁纸模式只有一组颜色（分段隐藏、固定在赛博分段）；其它外观按当前分段
# （cyberGroup：false = 浅色组，true = 深色组）。壁纸模式的默认色跟主题字色，其它外观用分段的固定默认色
PARAM_TOKENS.extend([
    dict(name="colorGroupTitle", params="bool cyberGroup", rtype="String",
         doc="字体设置页「字体颜色」分组标题：壁纸模式只有一组，其它外观按当前分段",
         body='resolve(AppTokens.wallpaperFlag) ? "字体颜色" : (cyberGroup ? "深色模式字体颜色" : "浅色模式字体颜色")'),
    dict(name="colorGroupDefaultPrimary", params="bool cyberGroup", rtype="Color",
         doc="字体设置页分组的默认预览主色（没设自定义颜色时用）：壁纸模式跟主题标题字色，其它外观用分段的固定默认色",
         body="resolve(AppTokens.wallpaperFlag) ? titleColor() : (cyberGroup ? kCyberPrimaryTextDefault : kThemePrimaryTextDefault)"),
    dict(name="colorGroupDefaultSecondary", params="bool cyberGroup", rtype="Color",
         doc="字体设置页分组的默认预览次色（没设自定义颜色时用）：壁纸模式跟主题说明字色，其它外观用分组的固定默认色",
         body="resolve(AppTokens.wallpaperFlag) ? descColor() : (cyberGroup ? kCyberSecondaryTextDefault : kThemeSecondaryTextDefault)"),
])

# 京东账号页账号下拉列表卡底色：壁纸模式用遮罩色（外层是毛玻璃容器），其它外观按「毛玻璃效果」开关取
PARAM_TOKENS.append(
    dict(name="jdckPhoneListBg", params="bool blurEnabled", rtype="Color",
         doc="京东账号页账号下拉列表卡底色：壁纸模式遮罩色，其它外观按「毛玻璃效果」开关取",
         body="resolve(AppTokens.wallpaperFlag) ? jdckShadow() : jdckChipBg(blurEnabled)"),
)
