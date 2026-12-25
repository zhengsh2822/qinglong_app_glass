import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/ui/container_transform_route.dart';
import 'package:qinglong_app/base/ui/wallpaper_background.dart';
import 'package:qinglong_app/module/others/change_account_page.dart';

/// 顶部标题 / 空白区域 → 账号页的统一共享转场。
///
/// 这些区域没有卡片材质：容器以标题矩形为起点展开。
/// 圆角使用 app 统一标准 [AppleColors.radiusCard]，与账号卡片/添加账号卡一致。
///
/// 【合并实验】容器的底按包取：
/// - 主题包：无壁纸层，底色为当前主题 scaffoldBackground（三种非壁纸外观靠它跟随主题）；
/// - 壁纸包：内嵌壁纸背景随容器展开渐显，收回完成帧的底色写死 `0xFF080A0D`
///   （壁纸版原样，不随主题）。
Future<void> pushAccountPageFromTitle({
  required BuildContext context,
  required Rect sourceRect,
  required Widget sourceChild,
}) {
  return Navigator.of(context).push(
    ContainerTransformRoute(
      sourceRect: sourceRect,
      sourceChild: sourceChild,
      background: kWallpaperEdition
          ? const WallpaperBackground(cacheBlur: true)
          : null,
      sourceRadius: AppleColors.radiusCard,
      sourceBlurSigma: 0,
      sourceHighlightOpacity: 0,
      sourceBorderColor: Colors.transparent,
      pageBackground: kWallpaperEdition
          ? const Color(0xFF080A0D)
          : Theme.of(context).scaffoldBackgroundColor,
      pageBuilder:
          (context, animation) => ChangeAccountPage(animation: animation),
    ),
  );
}
