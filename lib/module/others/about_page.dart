import 'dart:io';

import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qinglong_app/base/ql_app_bar.dart';
import 'package:qinglong_app/base/http/system_proxy.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/ui/confirm_dialog.dart';
import 'package:qinglong_app/base/ui/version_prompt_guard.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/module/others/update/panel_upgrade_page.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_corner.dart';
import 'package:qinglong_app/base/ui/cyber/cyber_background.dart';
import 'package:qinglong_app/base/ui/lazy_load_state.dart';
import 'package:qinglong_app/utils/share_utils.dart';
import 'package:qinglong_app/base/ui/qlvisible.dart';
import 'package:qinglong_app/base/ui/settings_widgets.dart';
import 'package:qinglong_app/module/home/system_bean.dart';
import 'package:qinglong_app/utils/extension.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/utils/version_compare.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';

import 'package:qinglong_app/base/ui/app_card.dart';

/// 发布仓库统一固定为 [kReleaseRepo]（见 edition.dart），不再按外观分流：
/// 关于页「下载地址」、分享链接和应用内更新检测（GitHub Releases latest）共用同一仓库。

class AboutPage extends ConsumerStatefulWidget {
  const AboutPage({super.key});

  @override
  ConsumerState createState() => _AboutPageState();

  /// 检查新版安装包（顶层入口，供 app 冷启动主动提醒复用）。
  /// [autoRemind] = true 表示冷启动主动提醒：命中新版本且未提醒过才弹窗，
  /// 弹窗后记录"已提醒"，同一版本不再重复打扰；已最新/网络异常时静默。
  /// = false 表示关于页手动刷新：只要未更新到最新，每次都弹窗提醒。
  static Future<void> checkGithubUpdate(
    BuildContext context, {
    bool autoRemind = false,
  }) {
    return _AboutPageState.checkGithubUpdate(context, autoRemind: autoRemind);
  }
}

class _AboutPageState extends ConsumerState<AboutPage>
    with LazyLoadState<AboutPage> {
  String desc = "";
  String versionCode = "";

  /// 全局字重（build 顶部统一 watch，供标题/按钮使用）
  FontWeight _globalFw = FontWeight.w400;

  @override
  void initState() {
    super.initState();
    getInfo();
  }

  @override
  Widget build(BuildContext context) {
    // 标题字重跟随全局粗细调节
    _globalFw = FontWeight(ref.watch(textWeightProvider));
    SystemBean? systemBean;

    try {
      systemBean = getIt<SystemBean>(
        instanceName: (SingleAccountPageState.of(context)?.index ?? 0)
            .toString(),
      );
    } catch (e) {
      systemBean = SystemBean(version: "2.10.13", fromAutoGet: false);
    }
    final Widget scaffold = Scaffold(
      resizeToAvoidBottomInset: false,
      // 壁纸模式恒透明（全局壁纸层透出）；其它外观：赛博透明让 CyberBackground 的渐变透出，否则主题底色
      backgroundColor: ref.watch(themeProvider).themeColor.pageBgClear(),
      appBar: QlAppBar(canBack: true, title: "关于软件"),
      body: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.of(context).size.width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: MediaQuery.of(context).size.height / 25),
              Center(
                child: ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: appCornerBorder(radius: 18),
                  ),
                  child: Image.asset("assets/images/ql.png", height: 60),
                ),
              ),
              const SizedBox(height: 15),
              Center(
                child: Text(
                  "青龙客户端",
                  style: TextStyle(
                    fontWeight: _globalFw,
                    color: ref.watch(themeProvider).themeColor.titleColor(),
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Center(
                child: Text(
                  "基于青龙开源项目打造的第三方${getPlatformName()}客户端",
                  style: TextStyle(
                    color: ref.watch(themeProvider).themeColor.descColor(),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              AppSettingsCard(
                child: Column(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: appCornerBorder(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(18),
                            topRight: Radius.circular(18),
                          ),
                        ),
                        onTap: () => checkGithubUpdate(context),
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 15,
                            right: 15,
                            top: 10,
                            bottom: 10,
                          ),
                          child: Row(
                            children: [
                              Text(
                                "版本",
                                style: TextStyle(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .titleColor(),
                                  fontSize: 16,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                "$desc ($versionCode)",
                                style: TextStyle(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descColor(),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 5),
                              // 小刷新图标提示：点击检测 GitHub 新版安装包
                              Icon(
                                CupertinoIcons.refresh,
                                size: 14,
                                color: ref
                                    .watch(themeProvider)
                                    .themeColor
                                    .descColor(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(indent: 15, height: 1),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: appCornerBorder(
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(18),
                            bottomRight: Radius.circular(18),
                          ),
                        ),
                        onTap: () {
                          _checkUpdate();
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 15,
                            right: 15,
                            bottom: 10,
                            top: 10,
                          ),
                          child: Row(
                            children: [
                              Text(
                                "青龙服务端",
                                style: TextStyle(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .titleColor(),
                                  fontSize: 16,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                "${systemBean.version}",
                                style: TextStyle(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descColor(),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              const SectionHeader(
                title: "主要改进",
                padding: EdgeInsets.symmetric(horizontal: 30),
              ),
              const SizedBox(height: 10),
              AppSettingsCard(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 15,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    "基于 ayoulx/qinglong-app 二次开发：\n"
                    // 介绍文案：四个外观 + 液态玻璃 / 胶囊 Tab / G2 圆角
                    "· 多外观（浅色 / 白色 / 赛博 / 壁纸）+ 液态玻璃 / 胶囊 Tab / G2 圆角\n"
                    "· 多账号与 AI 会话隔离\n"
                    "· 仪表盘对齐 Web 端\n"
                    "· AI 助手（内置 / 远程 + MCP）\n"
                    "· 脚本历史版本、多定时规则\n"
                    "· 日志增强 + 统一选择菜单\n"
                    "· 本地 / WebDAV / iCloud 备份\n"
                    "· 状态栏与手势条沉浸适配\n"
                    "· 省电与流畅度优化\n",
                    style: TextStyle(
                      // 壁纸模式用自定义主字色，其它外观用主题标题色
                      color: ref
                          .watch(themeProvider)
                          .themeColor
                          .aboutTitleText(),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              const SectionHeader(
                title: "反馈",
                padding: EdgeInsets.symmetric(horizontal: 30),
              ),
              const SizedBox(height: 10),
              AppSettingsCard(
                child: Column(
                  children: [
                    QlVisible(
                      childReplace: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: appCornerBorder(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(18),
                              topRight: Radius.circular(18),
                            ),
                          ),
                          onTap: () async {
                            try {
                              await launchUrl(
                                Uri.tryParse(
                                  // 统一正式仓库，与当前外观无关
                                  "https://github.com/$kReleaseRepo/releases",
                                )!,
                              );
                            } catch (e) {
                              logger.e(e);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 15,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  CupertinoIcons.cloud_download,
                                  color: ref.watch(themeProvider).primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 15),
                                Text(
                                  "下载地址",
                                  style: TextStyle(
                                    color: ref
                                        .watch(themeProvider)
                                        .themeColor
                                        .titleColor(),
                                    fontSize: 16,
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(width: 5),
                                Icon(
                                  CupertinoIcons.right_chevron,
                                  size: 16,
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descColor(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: appCornerBorder(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(18),
                              topRight: Radius.circular(18),
                            ),
                          ),
                          onTap: () async {},
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 15,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  CupertinoIcons.heart,
                                  color: ref.watch(themeProvider).primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 15),
                                Text(
                                  "在 App Store 评分",
                                  style: TextStyle(
                                    color: ref
                                        .watch(themeProvider)
                                        .themeColor
                                        .titleColor(),
                                    fontSize: 16,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  CupertinoIcons.right_chevron,
                                  size: 16,
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .descColor(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Divider(indent: 50, height: 1),
                    SettingsTapRow(
                      icon: CupertinoIcons.shield,
                      title: "用户协议",
                      onTap: () {
                        _launchURL("https://newtab.work/PrivacyPolicy.html");
                      },
                    ),
                    const Divider(indent: 50, height: 1),
                    SettingsTapRow(
                      icon: CupertinoIcons.paperplane,
                      title: "App更新通知",
                      onTap: () {
                        _launchURL("https://t.me/qinglongapp");
                      },
                    ),
                    const Divider(indent: 50, height: 1),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: appCornerBorder(
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(18),
                            bottomRight: Radius.circular(18),
                          ),
                        ),
                        onTap: () {
                          if (Platform.isAndroid) {
                            ShareUtils.shareApp();
                          } else {
                            ShareUtils.shareApp();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 15,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.share,
                                color: ref.watch(themeProvider).primaryColor,
                                size: 20,
                              ),
                              const SizedBox(width: 15),
                              Text(
                                "分享App",
                                style: TextStyle(
                                  color: ref
                                      .watch(themeProvider)
                                      .themeColor
                                      .titleColor(),
                                  fontSize: 16,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                CupertinoIcons.right_chevron,
                                size: 16,
                                color: ref
                                    .watch(themeProvider)
                                    .themeColor
                                    .descColor(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  "APP不会收集任何关于您的信息,使用前请仔细阅读用户协议",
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
    return AppPage(child: scaffold);
  }

  void _launchURL(String url) async {
    try {
      await launchUrl(Uri.tryParse(url.trimLeft())!);
    } catch (e) {
      logger.e(e);
    }
  }

  void getInfo() async {
    // 由 build_apk.ps1 统一注入真实 versionName / versionCode，不再手改硬编码字符串
    desc = const String.fromEnvironment('APP_VERSION_NAME', defaultValue: '3.0.0');
    versionCode = const String.fromEnvironment(
      'APP_VERSION_CODE',
      defaultValue: '300',
    );
    if (mounted) setState(() {});
  }

  @override
  void onLazyLoad() {}

  Future<void> _checkUpdate() async {
    // 与「版本」行共用同一个版本弹窗守卫：双击/连点或与其它版本提示并发时不叠加弹窗
    await VersionPromptGuard.instance.runExclusive(() async {
      var response = await SingleAccountPageState.ofApi(context).checkUpdate();
      if (!mounted) return;
      if (response.success) {
        if (response.bean?.hasNewVersion ?? false) {
          // 2.24.0 起面板升级任务化（下载暂存→校验依赖→重启应用，失败可回退）；
          // 旧版 ql update 流程曾因依赖未装完导致面板起不来，应用内升级只对 2.24.0+ 开放
          final String index = (SingleAccountPageState.of(context)?.index ?? 0)
              .toString();
          final bool upgradeSupported = getIt<SystemBean>(instanceName: index)
              .isUpperVersion2_24_0();

          final String content = upgradeSupported
              ? "${response.bean?.lastLog ?? ''}\n\n"
                    "将采用 2.24.0+ 安全升级流程：自动下载校验并准备依赖后，"
                    "由你确认重启面板应用更新；升级过程不影响环境变量、任务、脚本等数据。"
              : "${response.bean?.lastLog ?? ''}\n\n"
                    "当前面板版本低于 2.24.0，暂不支持应用内安全升级"
                    "（旧版更新流程易出现依赖未装完导致面板无法启动）。\n"
                    "请先在服务器/网页端手动升级面板到 2.24.0 及以上。";

          final dynamic confirmed = await showConfirmDialog(
            context,
            title: "青龙服务端发现新版本 ${response.bean?.lastVersion}",
            content: content,
            confirmLabel: upgradeSupported ? "立即更新" : "知道了",
            cancelLabel: upgradeSupported ? "稍后再说" : "关闭",
            routeTag: VersionPromptGuard.panelDialogRouteName,
          );

          if (confirmed == true && upgradeSupported && mounted) {
            Navigator.of(context).push(
              appPageRoute(
                builder: (context) =>
                    PanelUpgradePage(targetVersion: response.bean?.lastVersion),
              ),
            );
          }
        } else {
          "已经是新版本".toast();
        }
      }
    });
  }

  /// 获取新版安装包信息：查询统一仓库 GitHub `releases/latest`（天然排除 draft / prerelease），
  /// 只比较正式 SemVer `versionName`（从 tag 解析），与 versionCode、文件名 `_N`、上传时间彻底解耦。
  ///
  /// 判定矩阵（见《发布与版本管理规范》3.2）：
  /// - 远端 > 本地：有新正式版，弹更新对话框，直达 APK `browser_download_url`（兜底 tag 发布页）
  /// - 远端 == 本地：本地开发迭代不算线上新版，手动检查 toast 带本地构建号
  /// - 远端 < 本地：本地领先线上正式版，手动检查 toast 说明
  ///
  /// [autoRemind] = true（冷启动主动提醒）：命中新正式版且该 tag 未提醒过
  /// （[spGithubLastRemindTag]）才弹窗，先写入已提醒 tag 防并发重弹；异常/无更新时静默。
  static Future<void> checkGithubUpdate(
    BuildContext context, {
    bool autoRemind = false,
  }) async {
    // 进程级唯一版本提示守卫：检测中、弹窗显示中或退场关闭中都忽略重复触发（连多余请求也不发）
    await VersionPromptGuard.instance.runExclusive(() async {
      final String releaseUrl = 'https://github.com/$kReleaseRepo/releases/latest';
      // iOS 跳过安装包版本检测：IPA 靠手动下载安装；手动点击直接打开统一仓库 Release 页。
      if (Platform.isIOS) {
        if (!autoRemind) {
          try {
            await launchUrl(Uri.parse(releaseUrl));
          } catch (e) {
            logger.e(e);
          }
        }
        return;
      }
      try {
        // GitHub API 走系统代理（Clash 等“系统代理”模式）
        final Dio dio = await SystemProxy.createDio();
        final resp = await dio.get(
          'https://api.github.com/repos/$kReleaseRepo/releases/latest',
          options: Options(
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'qinglong-app',
            },
            receiveTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 10),
          ),
        );
        if (!context.mounted) return;
        if (resp.statusCode != 200 || resp.data is! Map) {
          if (!autoRemind) "获取更新信息失败".toast();
          return;
        }
        final Map<dynamic, dynamic> data = resp.data as Map<dynamic, dynamic>;
        final String tagName = data['tag_name']?.toString().trim() ?? '';
        final String localVer = const String.fromEnvironment(
          'APP_VERSION_NAME',
          defaultValue: '3.0.0',
        );
        final String localCode = const String.fromEnvironment(
          'APP_VERSION_CODE',
          defaultValue: '300',
        );
        final ReleaseUpdateStatus status = evaluateReleaseUpdate(
          remoteTag: tagName,
          localVersionName: localVer,
        );

        switch (status) {
          case ReleaseUpdateStatus.invalid:
            if (!autoRemind) "获取更新信息失败".toast();
            return;
          case ReleaseUpdateStatus.upToDate:
            if (!autoRemind) {
              buildUpToDateMessage(
                localBuildCode: localCode,
                isFormalRelease: const bool.fromEnvironment(
                  'IS_FORMAL_RELEASE',
                  defaultValue: false,
                ),
              ).toast();
            }
            return;
          case ReleaseUpdateStatus.aheadOfRemote:
            if (!autoRemind) "当前版本高于线上正式版".toast();
            return;
          case ReleaseUpdateStatus.newerRemote:
            break;
        }
        final String? remoteVer = parseReleaseTag(tagName);
        if (remoteVer == null) {
          if (!autoRemind) "获取更新信息失败".toast();
          return;
        }

        // 冷启动主动提醒：同一正式 tag 只提醒一次，先写 SP 再弹窗
        if (autoRemind) {
          final String lastTag = SpUtil.getString(
            spGithubLastRemindTag,
            defValue: '',
          );
          if (!shouldAutoRemindForVersion(
            remoteTag: tagName,
            lastRemindedTag: lastTag,
          )) {
            return;
          }
          SpUtil.putString(spGithubLastRemindTag, tagName);
        }

        // 制品选择：精确匹配 qinglong_app_glass_v<X.Y.Z>.apk → 唯一非 demo APK → tag 发布页兜底
        final String tagReleaseUrl =
            'https://github.com/$kReleaseRepo/releases/tag/$tagName';
        final String downloadUrl = pickReleaseApkUrl(
          releaseJson: data,
          remoteVer: remoteVer,
          tagReleaseUrl: tagReleaseUrl,
        );

        final body = (data['body']?.toString() ?? '').trim();
        final summary = body.length > 1500
            ? '${body.substring(0, 1500)}\n……\n完整更新说明见发布页'
            : body;
        final published = DateTime.tryParse(
          data['published_at']?.toString() ?? '',
        );
        String timeStr = '';
        if (published != null) {
          final local = published.toLocal();
          timeStr =
              '${local.year}-${local.month.toString().padLeft(2, '0')}-'
              '${local.day.toString().padLeft(2, '0')} '
              '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        }

        final String content =
            '当前版本：$localVer（构建 $localCode）\n'
            '${timeStr.isEmpty ? '' : '发布时间：$timeStr\n'}'
            '$summary';

        // 点击「获取安装包」直达 APK browser_download_url 或 tag 发布页，用浏览器下载后系统安装
        if (!context.mounted) return;
        final bool? confirmed = await showConfirmDialog(
          context,
          title: "发现新版本 $tagName",
          content: content.trimRight(),
          cancelLabel: "稍后",
          confirmLabel: "获取安装包",
          routeTag: VersionPromptGuard.githubDialogRouteName,
        );
        if (confirmed == true) {
          await launchUrl(
            Uri.parse(downloadUrl),
            mode: LaunchMode.externalApplication,
          );
        }
      } catch (e) {
        // 主动提醒模式下网络异常静默，不 toast
        if (!autoRemind) "网络异常，无法获取更新信息".toast();
      }
    });
  }
}

String getPlatformName() {
  if (Platform.isAndroid) {
    return "Android";
  }
  return "iOS";
}
