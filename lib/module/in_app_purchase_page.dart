import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/theme.dart';

class InAppPurchasePage extends ConsumerStatefulWidget {
  final bool fromDirectly;

  const InAppPurchasePage({super.key, this.fromDirectly = false});

  @override
  ConsumerState<InAppPurchasePage> createState() => _InAppPurchasePageState();
}

class _InAppPurchasePageState extends ConsumerState<InAppPurchasePage> {
  /// 全局字重（build 顶部统一 watch，供 helper 方法使用）
  FontWeight _globalFw = FontWeight.w400;

  @override
  Widget build(BuildContext context) {
    _globalFw = FontWeight(ref.watch(textWeightProvider));
    return Scaffold(
      appBar: QlAppBar(title: "APP功能介绍", canBack: true),
      body: SingleChildScrollView(
        primary: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSection("核心特色", [
                "赛博 / Apple / 白色三主题，切换带羽化过渡",
                "液态玻璃导航栏 + 胶囊 Tab",
                "多账号同时登录，数据按账号隔离",
                "仪表盘对齐 Web 端（趋势 / Top5 / 运行态）",
                "任务、环境变量、配置、脚本、订阅、日志全功能覆盖",
                "脚本历史版本、单任务多定时规则",
              ], isAdvance: true),
              const SizedBox(height: 15),
              _buildSection("体验优化", [
                "全局字号 / 字重调节",
                "统一文本选择菜单 + iOS 放大镜",
                "脚本常驻过滤 + 正则搜索",
                "日志尾部快速渲染、完整日志与图片预览",
                "悬浮时钟、沉浸搜索框",
              ], isAdvance: true),
              const SizedBox(height: 15),
              _buildSection("高级功能", [
                "AI 助手（内置服务 / 远程服务 + MCP）",
                "AI 会话按账号、面板隔离",
                "本地 / tgz / WebDAV / iCloud 备份",
                "指纹 / 面容解锁、京东助手",
                "拖拽排序、批量操作、超大脚本文件分享",
              ], isAdvance: true),
              const SizedBox(height: 15),
              _buildSection("性能与兼容", [
                "Flutter 3.47.9 + Impeller",
                "小白条 / 状态栏沉浸适配",
                "长列表懒加载，超长脚本流畅",
                "后台暂停轮询，省电省流量",
              ], isAdvance: false),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  "本应用不会收集任何关于您的信息，使用前请仔细阅读用户协议",
                  style: TextStyle(
                    color: ref.watch(themeProvider).themeColor.descColor(),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    String title,
    List<String> items, {
    bool isAdvance = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: ref.watch(themeProvider).themeColor.titleColor(),
            fontSize: 18,
            fontWeight: _globalFw,
          ),
        ),
        const SizedBox(height: 10),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: BasicFuncWidget(title: item, advance: isAdvance),
          ),
        ),
      ],
    );
  }
}

class BasicFuncWidget extends ConsumerWidget {
  final String title;
  final bool advance;

  const BasicFuncWidget({super.key, required this.title, this.advance = false});

  @override
  Widget build(BuildContext context, ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Image.asset(
            advance ? "assets/images/icon_b.png" : "assets/images/icon_a.png",
            fit: BoxFit.cover,
            width: 13,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: ref.watch(themeProvider).themeColor.descColor(),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
