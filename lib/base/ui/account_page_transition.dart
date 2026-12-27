import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/ui/container_transform_route.dart';
import 'package:qinglong_app/module/others/change_account_page.dart';

/// 顶部标题 / 空白区域 → 账号页的统一共享转场。
///
/// 这些区域没有卡片材质：容器以标题矩形为起点展开。
/// 圆角使用 app 统一标准 [AppleColors.radiusCard]，与账号卡片/添加账号卡一致。
///
/// 容器的整页背景和底色按**当前外观**取（[ContainerTransformRoute.followAppearance]，
/// 见 `routeAccountBackdrop`）：壁纸模式 = 容器里垫壁纸层 + 壁纸版原样的收回底色；
/// 其它外观 = 无壁纸层 + 主题页面底色。不在推入时按外观分支——那样在页面上
/// 切换外观后背景不会跟着变（二级页路由 `ContainerPageRoute` 修过的同类问题）。
Future<void> pushAccountPageFromTitle({
  required BuildContext context,
  required Rect sourceRect,
  required Widget sourceChild,
}) {
  return Navigator.of(context).push(
    ContainerTransformRoute(
      sourceRect: sourceRect,
      sourceChild: sourceChild,
      followAppearance: true,
      sourceRadius: AppleColors.radiusCard,
      sourceBlurSigma: 0,
      sourceHighlightOpacity: 0,
      sourceBorderColor: Colors.transparent,
      pageBuilder: (context, animation) =>
          ChangeAccountPage(animation: animation),
    ),
  );
}
