import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

class AppColors {
  static const Color danger = Color(0xffEA4D3E);
  static const Color warning = Color(0xffF19A39);
  static const Color success = Color(0xff5D5E70);
  static const Color purple = Color(0xffA356D6);
  static const Color greyText = Color(0xff999999);
  static const Color greyBg = Color(0xffF7F7F7);
  static const Color divider = Color(0xffE0E0E0);
  static const Color dividerDark = Color(0xff444444);
}

/// 赛博终端配色方案（即 App 的深色模式）
///
/// 中性色一律不带色相：早期版本沿用了一套带蓝紫底调的深色（#0A0A0F / #12121A /
/// #1A1A2E / #4A4A5E / #E0E0FF / #8888AA），在 OLED 上整屏发紫。页面里不要再用
/// 色值字面量拼深色底，统一引用这里的常量。
class CyberColors {
  /// 页面底色：纯黑（OLED 纯黑，不发光）
  static const Color bg = Color(0xFF000000);

  /// 卡片背景（不带模糊，纯色保证列表滚动性能）
  static const Color cardBg = Color(0xFF121212);

  /// 比卡片再抬一级的深色面：置顶卡片 / 分段控件未选中 / 日志行底
  static const Color surfaceRaised = Color(0xFF1A1A1A);

  /// 赛博青色 - 主色
  static const Color cyan = Color(0xFF00F0FF);

  /// 荧光绿 - 成功状态
  static const Color neonGreen = Color(0xFF00FF94);

  /// 警告红 - 失败状态
  static const Color neonRed = Color(0xFFFF3B5C);

  /// 警告黄 - 暂停/停止状态
  static const Color neonYellow = Color(0xFFFFB800);

  /// 待机灰（输入框默认边框等）
  static const Color idleGray = Color(0xFF4A4A4A);

  /// 导航未选中 + 输入框提示固定灰色（不跟随用户自定义字体色）
  /// 规范：#808080（中性灰），与系统级 iOS 占位符色接近
  static const Color hintGray = Color(0xFF808080);

  /// 网格线颜色
  static const Color gridLine = Color(0x14FFFFFF);

  /// 边框微光
  static const Color borderGlow = Color(0x3300F0FF);

  /// 卡片描边（壁纸包的毛玻璃卡片用）：50% 透明度青色，提升边缘清晰度，防止卡片在壁纸上糊成一团。
  /// 主题包里没人读它，放着不影响。
  static const Color cardStroke = Color(0x8000F0FF);

  /// 标题白色。
  /// 【合并实验】壁纸包跟随壁纸版：读壁纸版的自定义字色键，未设置时用白色；主题包保持主题版的常量。
  /// 两个包都是 getter，所以引用它的地方不能再写 const。
  static Color get titleWhite {
    if (kWallpaperEdition) {
      final custom = SpUtil.getInt(spPrimaryTextColor, defValue: -1);
      if (custom >= 0) return Color(custom);
      return const Color(0xFFFFFFFF);
    }
    return const Color(0xFFF0F0F0);
  }

  /// 描述文字。
  /// 【合并实验】壁纸包读壁纸版的次字体颜色键，未设置时用 9A9A9A；主题包保持主题版的常量。
  static Color get descColor {
    if (kWallpaperEdition) {
      final custom = SpUtil.getInt(spSecondaryTextColor, defValue: -1);
      if (custom >= 0) return Color(custom);
      return const Color(0xFF9A9A9A);
    }
    return const Color(0xFF8D8D8D);
  }

  /// 等宽字体族（使用系统monospace字体，无需额外依赖）
  static const String monoFont = 'monospace';
}

/// Apple UI Design 配色与样式常量
/// 主色 #00cccc，遵循 iOS HIG 标准色板
class AppleColors {
  // ===== 间距 =====
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;

  // ===== 圆角 =====
  static const double radiusSmall = 8.0;

  /// 输入框圆角：主题包是 G2 连续曲率圆角矩形（14），壁纸包是壁纸版的胶囊形（24）。
  static double get radiusInput => kWallpaperEdition ? 24.0 : 14.0;
  static const double radiusButton = 12.0;
  static const double radiusCard = 18.0;

  // ===== 背景色 =====
  /// 主背景（页面 scaffold）
  static const Color bgPrimary = Color(0xFFF9F9F9);

  /// 浅色/白色模式的页面背景（scaffold）
  static const Color bgPage = Color(0xFFF3F3F3);

  /// 卡片/内容背景
  static const Color bgSecondary = Color(0xFFFFFFFF);

  /// 三级背景（分段控件等）
  static const Color bgTertiary = Color(0xFFF2F2F7);

  // ===== 文字色 =====
  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0x993C3C43);
  static const Color textTertiary = Color(0x4D3C3C43);

  // ===== 主色 =====
  static const Color accent = Color(0xFF00CCCC);

  // ===== 卡片装饰 =====
  static const Color cardBorder = Color(0xFFE5E5EA);
  static const Color cardShadow = Color(0x1A000000);

  /// 卡片纯色背景
  static const Color cardBgSolid = Color(0xFFFFFFFF);

  /// 玻璃效果边框
  static const Color glassBorder = Color(0xFFE5E5EA);

  /// 提示文字颜色
  static const Color textHint = Color(0x993C3C43);
}
