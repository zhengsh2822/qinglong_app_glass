import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/appearance.dart';

/// 内容首次出现的柔和入场（仅非壁纸外观使用）：淡入（+ 可选轻微上移归位）。
///
/// 非壁纸外观接入点：
/// - BaseStateWidget 的 builder（应用管理/订阅管理/依赖管理：LOADING→CONTENT 切换时挂载）；
/// - 页面自身 loading 完成后的内容首现（脚本管理/登录日志/通知日志）。
///
/// **壁纸模式（2027-01-01 起按用户拍板停用此进场优化）直接返回 `widget.child`**：
/// 原优化为 `BackdropFilter` 高斯模糊时代避免掉帧而设计（前 280ms `Opacity` 从 0 淡入），
/// 但 `Opacity < 1` 会触发离屏 `OpacityLayer`（saveLayer），prism 玻璃捕获会把该离屏层视为边界，
/// 导致前 280ms 棱镜卡片采不到壁纸退化为普通色块，透明度到 1 后才跳变回 prism —— 即用户反馈的
/// 「进入页面第一次不是 prism 卡片样式、随后闪烁」。
/// 现在 prism 卡片不会导致进入页面掉帧，故壁纸模式一律从第一帧起 100% 不透明直出 prism 卡片。
class ContentEntrance extends StatefulWidget {
  const ContentEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    this.offsetY = 14,
  });

  final Widget child;
  final Duration duration;

  /// 入场时的垂直位移；传 0 为纯淡入（仅非壁纸外观生效）。
  final double offsetY;

  @override
  State<ContentEntrance> createState() => _ContentEntranceState();
}

class _ContentEntranceState extends State<ContentEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: appearanceMode,
      builder: (context, mode, _) {
        if (mode == modeWallpaper) {
          // 壁纸模式：完全绕过 Opacity / Transform，第一帧起即为实时棱镜玻璃卡片
          return widget.child;
        }
        if (_controller.status == AnimationStatus.dismissed) {
          _controller.forward();
        }
        return AnimatedBuilder(
          animation: _curve,
          child: widget.child,
          builder: (context, child) {
            final double t = _curve.value;
            if (t >= 1.0) {
              // 动画结束后彻底去掉 Opacity / Transform 包裹，不残留 saveLayer
              return child!;
            }
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, widget.offsetY * (1 - t)),
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}
