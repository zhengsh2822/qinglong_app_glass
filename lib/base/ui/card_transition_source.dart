import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// 卡片共享转场源（demo PageTransitionSource 的主项目版）。
///
/// 【合并实验】两个包共用一份：页面路由一律走 [appPageRoute]——主题包是主题版的
/// 容器展开路由（带回可打断续播），壁纸包是壁纸版的路由（带卡片模糊和二级页模糊）。
///
/// 包住真实可见卡片（含卡片材质与描边）：
/// 1. 点击时捕获卡片全局矩形（GlobalKey，精确到视觉卡片外框）；
/// 2. 隐藏真实卡片，同时以卡片内容（不含卡片材质）作为源内容
///    push 页面路由——容器首帧与卡片像素一致，从卡片
///    连续展开成整页，而不是在卡片上方盖一层深色面板；
/// 3. 返回时容器收回卡片矩形，源内容淡回，路由移除后恢复真实卡片。
///
/// 注意：卡片内部的 InkWell 需保留编辑模式等本地点击分支
/// （命中测试叶子优先，内层有 onTap 时内层赢出手势仲裁），
/// 非编辑模式下内层 onTap 置 null，点击即由本组件接管。
class CardTransitionSource extends StatefulWidget {
  const CardTransitionSource({
    super.key,
    required this.child,
    required this.sourceBuilder,
    required this.pageBuilder,
    this.blurred = false,
    this.blurSigma,
    this.blurTintColor,
    this.onResult,
  });

  /// 真实可见卡片（含卡片材质与描边）；转场展开期间被隐藏。
  final Widget child;

  /// 卡片内容（不含卡片材质与描边），容器内首帧绘制；
  /// 布局必须与卡片内部一致，否则首帧会跳变。
  final WidgetBuilder sourceBuilder;

  /// 目标页面。
  final WidgetBuilder pageBuilder;

  /// 目标页是否加深壁纸模糊（二级页）。与 [appPageRoute] 的 `blurred` 同义：
  /// 壁纸包里即壁纸版各入口原来写的
  /// `blurSigma: 6, blurTintColor: CyberColors.bg.withValues(alpha: 0.50)`；
  /// 主题包不生效。
  final bool blurred;

  /// 目标页壁纸模糊覆盖（壁纸版原来的两个参数名，页面可以照壁纸版原样调用）。
  /// 壁纸版各入口传的都是上面那一对，所以这里只认「传没传 blurSigma」：
  /// 传了就等同 [blurred]；只传 [blurTintColor] 不算。
  final double? blurSigma;
  final Color? blurTintColor;

  /// 路由 pop 结果回调（详情页删除成功 pop(true) 刷新列表等）。
  final void Function(Object?)? onResult;

  @override
  State<CardTransitionSource> createState() => _CardTransitionSourceState();
}

class _CardTransitionSourceState extends State<CardTransitionSource> {
  final GlobalKey _key = GlobalKey();
  bool _opening = false;

  void _open() {
    if (_opening) return;

    final RenderBox? box =
        _key.currentContext?.findRenderObject() as RenderBox?;
    final Rect? rect =
        (box != null && box.hasSize)
            ? box.localToGlobal(Offset.zero) & box.size
            : null;

    // 卡片内容快照：隐藏真实卡片前构建，与卡片内部布局保持一致。
    final Widget sourceChild = widget.sourceBuilder(context);

    // 经典转场（右滑入）不从卡片展开，源卡片保持原位可见——
    // 仅容器展开模式隐藏源卡片（经典模式隐藏会导致卡片在二级页期间消失）。
    // 两个包都走这道门控（主题版此前没有：经典模式下源卡片一直隐藏到返回
    // 结束，返回动画末尾卡片会突然出现）。
    final bool classic = SpUtil.getBool(
      spClassicPageTransition,
      defValue: false,
    );

    HapticFeedback.lightImpact();
    if (!classic) {
      setState(() => _opening = true);
    }

    Navigator.of(context)
        .push(
          appPageRoute(
            builder: (context) => widget.pageBuilder(context),
            blurred: widget.blurred || widget.blurSigma != null,
            // 布局未完成时退化为普通容器转场（无精确来源，不画源内容）
            sourceRect: rect,
            sourceChild: rect == null ? null : sourceChild,
            sourceRadius: 18,
            // 壁纸包：源卡片实际模糊值（跟随用户的卡片模糊设置）和卡片描边，
            // 都是壁纸版原样。主题包不读壁纸版的存储键，描边交回主题版路由
            // 按主题自己取（传 null），模糊用主题版路由里的常量。
            sourceBlurSigma: kWallpaperEdition
                ? SpUtil.getDouble(spCardBlurSigma, defValue: 4)
                : 0,
            sourceHighlightOpacity: 0.06,
            sourceBorderColor: kWallpaperEdition
                ? CyberColors.cardStroke
                : null,
          ),
        )
        .then((value) {
          widget.onResult?.call(value);
        })
        .whenComplete(() {
          if (mounted) {
            setState(() => _opening = false);
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _key,
      behavior: HitTestBehavior.opaque,
      onTap: _open,
      child: IgnorePointer(
        ignoring: _opening,
        child: Opacity(opacity: _opening ? 0 : 1, child: widget.child),
      ),
    );
  }
}
