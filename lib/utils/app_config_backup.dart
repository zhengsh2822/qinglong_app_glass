import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qinglong_app/agent/agent_config.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/services/wallpaper_service.dart';
import 'package:qinglong_app/base/single_account_page.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/base/userinfo_viewmodel.dart';
import 'package:qinglong_app/main.dart';
import 'package:qinglong_app/utils/crypto_utils.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

/// App 级配置备份：账号连接信息 + 本地界面设置（主题/壁纸/字体/毛玻璃等）。
///
/// 与青龙面板数据无关，因此**未登录状态也能导出/导入**，用于换签名、
/// 换机或重装后快速恢复。备份内容整体走 AES-GCM 加密（口令由用户设置）。
class AppConfigBackup {
  static const String kind = "qinglong_app_config";
  static const int version = 1;

  /// 壁纸配置在 SharedPreferences 中的键（与 WallpaperService 保持一致，只在壁纸模式用）
  static const String wallpaperPrefKey = "wallpaper_config_v1";

  /// 备份里的壁纸相对路径是否安全：只接受 documents 目录下的普通相对路径（如 `wallpapers/xxx`）。
  /// 拒绝绝对路径、反斜杠和 `..`，防止导入来路不明的备份时把文件写到应用目录的其它位置。
  static bool isSafeWallpaperRelPath(String rel) {
    if (rel.isEmpty || rel.contains('\\') || rel.contains(':')) return false;
    final parts = rel.split('/');
    return parts.every((s) => s.isNotEmpty && s != '.' && s != '..');
  }

  /// 全局设置白名单：只收界面/行为偏好，不收临时状态、AI 会话、京东 Cookie 等。
  /// 单包里一份清单，取两版的并集：分外观的自定义字色键（主题版的赛博 / 非赛博两对 + 壁纸版的
  /// 两把）、壁纸 / 模糊专属键、本地壁纸配置都在里面（ADR-0007：备份文件不用映射）。
  static const List<String> _globalKeys = [
    spThemeStyle,
    spThemeFollowSystem,
    spAppearanceLaunchMigrated,
    spTextScaleFactor,
    spTextFontWeight,
    spCyberPrimaryTextColor,
    spCyberSecondaryTextColor,
    spThemePrimaryTextColor,
    spThemeSecondaryTextColor,
    spPrimaryTextColor,
    spSecondaryTextColor,
    spShowLine,
    spShowWrap,
    spUseWebCodeEditor,
    spAutoShowLog,
    spLogAutoJump2Bottom,
    spAndroidKeyboardError,
    spSingleInstance,
    spClassicPageTransition,
    spBgBlurSigma,
    spBlurEffect,
    spCardBlurSigma,
    spCardGlassEnabled,
    spCardSolidOpacity,
    spCardSolidColor,
    spOpenAuth,
    spVIP,
    spVIPLOGO,
    spLocalBackUpFileExperiedTime,
    spWebDavUrl,
    spWebDavUser,
    spWebDavPassword,
    spWebDavDir,
    spWebDavEncryptPass,
    spWebDavAuto,
    wallpaperPrefKey,
    spWebDavAllowSelfSigned,
  ];

  /// AI 助手配置（AgentConfigStore 的存储键）。
  /// 必须包含 `agent_device_secret_v1`：API Key / 远程 Token 由它加密，
  /// 少了它换机导入后密钥无法解密。
  /// 两个包都用这份显式清单，不用 `agent_` 前缀匹配：前缀会把 AI 会话分块
  /// 一起收进备份（已拍板：备份不包含 AI 会话记录）。
  static const List<String> _aiConfigKeys = [
    'agent_backend_v1',
    'agent_llm_base_url_v1',
    'agent_llm_api_key_v1',
    'agent_llm_model_v1',
    'agent_llm_temperature_v1',
    'agent_remote_endpoint_v1',
    'agent_remote_token_v1',
    'agent_scopes_v1',
    'agent_device_secret_v1',
    'agent_use_skill_v1',
    'agent_llm_protocol_v1',
    'agent_mcp_enabled_v1',
    'agent_mcp_port_v1',
    'agent_mcp_lan_v1',
    'agent_mcp_client_v1',
    'agent_mcp_account_index_v1',
    'agent_session_keep_days',
  ];

  /// 京东助手配置（jdck_page 按账号索引存储：jdck_xxx_$index）：手机号、短信开关、面板地址和面板 API 凭据。
  /// 两个包统一保护京东助手的 Cookie：名字里带 cookie 的键一律不进备份。
  /// （现在的版本并不把 Cookie 存在本地，这里是显式兜底，以后新增这类键也拦得住。）
  static bool isJdckConfigKey(String key) =>
      key.startsWith('jdck_') && !key.toLowerCase().contains('cookie');

  /// 账号槽位级设置，实际 key 形如 `${base}_$index`。
  static const List<String> _accountScopedBases = [
    spICloud,
    spEnvBackTime,
    spSubscribeBackTime,
    spConfigBackTime,
    spWebDavAuto,
    spWebDavLastBackTime,
    spWebDavLastAutoBackTime,
  ];

  static bool _isAccountScoped(String key) {
    for (final base in _accountScopedBases) {
      final prefix = "${base}_";
      if (!key.startsWith(prefix)) continue;
      final suffix = key.substring(prefix.length);
      if (suffix.isNotEmpty && int.tryParse(suffix) != null) return true;
    }
    return false;
  }

  static Map<String, dynamic> _encodeValue(Object? value) {
    if (value is bool) return {"t": "b", "v": value};
    if (value is int) return {"t": "i", "v": value};
    if (value is double) return {"t": "d", "v": value};
    if (value is List<String>) return {"t": "ls", "v": value};
    return {"t": "s", "v": value?.toString() ?? ""};
  }

  static Future<void> _applyValue(String key, Map item) async {
    final type = item["t"];
    final value = item["v"];
    switch (type) {
      case "b":
        if (value is bool) await SpUtil.putBool(key, value);
        break;
      case "i":
        if (value is num) await SpUtil.putInt(key, value.toInt());
        break;
      case "d":
        if (value is num) await SpUtil.putDouble(key, value.toDouble());
        break;
      case "ls":
        if (value is List) {
          await SpUtil.putStringList(
            key,
            value.map((e) => e.toString()).toList(),
          );
        }
        break;
      default:
        if (value != null) await SpUtil.putString(key, value.toString());
    }
  }

  /// 汇总当前 App 配置（账号 + 设置；壁纸模式另含本地壁纸文件）。
  static Future<Map<String, dynamic>> collect() async {
    final settings = <String, Map<String, dynamic>>{};
    final keys = SpUtil.getKeys() ?? <String>{};
    for (final key in keys) {
      if (_globalKeys.contains(key) ||
          _isAccountScoped(key) ||
          _aiConfigKeys.contains(key) ||
          isJdckConfigKey(key)) {
        settings[key] = _encodeValue(SpUtil.getDynamic(key));
      }
    }

    // 本地壁纸是文件（docs/wallpapers/xxx），只存配置会导致重装后图片丢失。
    // 备份里内嵌这个文件；没设置本地壁纸时 wallpaper 为 null（主题版用户导出的备份也一样）。
    String? wallpaperPath;
    String? wallpaperData;
    try {
      final raw = SpUtil.getString(wallpaperPrefKey);
      if (raw.isNotEmpty) {
        final cfg = jsonDecode(raw);
        if (cfg is Map && cfg["type"] == "local") {
          final rel = cfg["localPath"]?.toString() ?? "";
          if (rel.isNotEmpty) {
            final docs = await getApplicationDocumentsDirectory();
            final file = File("${docs.path}/$rel");
            if (await file.exists()) {
              wallpaperPath = rel;
              wallpaperData = base64Encode(await file.readAsBytes());
            }
          }
        }
      }
    } catch (_) {
      // 壁纸读取失败不影响其余配置备份
    }

    List<dynamic> history = [];
    List<dynamic> tokens = [];
    try {
      final h = jsonDecode(SpUtil.getString(spLoginHistory, defValue: "[]"));
      if (h is List) history = h;
    } catch (_) {}
    try {
      final t = jsonDecode(SpUtil.getString(spTokenBeanList, defValue: "[]"));
      if (t is List) tokens = t;
    } catch (_) {}

    return {
      "kind": kind,
      "v": version,
      "createdAt": DateTime.now().toIso8601String(),
      "accounts": {"history": history, "tokens": tokens},
      "settings": settings,
      // 本地壁纸文件（base64）；没设置本地壁纸时为 null
      "wallpaper": wallpaperPath == null
          ? null
          : {"path": wallpaperPath, "data": wallpaperData},
    };
  }

  /// 生成加密备份字节（文件名由 [suggestFileName] 提供，交给系统另存为）。
  static Future<Uint8List> exportBytes(String password) async {
    final payload = await collect();
    final plain = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    return CryptoUtils.encryptBytes(plain, password);
  }

  static String suggestFileName() {
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(RegExp(r"[:.]"), "-")
        .split("+")
        .first;
    return "qinglong_app_config_$stamp.qlbak";
  }

  /// 非 Android 平台兜底：写入临时目录，供系统分享面板另存。
  static Future<File> writeTempFile(Uint8List bytes, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/$name");
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// 从加密文件恢复。口令错误或文件损坏时抛异常。
  static Future<void> restoreFromFile(String path, String password) async {
    final bytes = await File(path).readAsBytes();
    final plain = await CryptoUtils.decryptBytes(bytes, password);
    final decoded = jsonDecode(utf8.decode(plain));
    if (decoded is! Map<String, dynamic> || decoded["kind"] != kind) {
      throw Exception("不是 App 配置备份文件");
    }

    final settings = decoded["settings"];
    if (settings is Map) {
      for (final entry in settings.entries) {
        final item = entry.value;
        if (item is Map) {
          await _applyValue(entry.key.toString(), item);
        }
      }
    }
    // 恢复备份属于用户明确导入的外观设置：置上一次性迁移标记，避免旧备份（无此键）
    // 恢复后下一次冷启动又因 wallpaperPrefKey 存在把恢复出的深色模式改写成壁纸模式。
    await SpUtil.putBool(spAppearanceLaunchMigrated, true);

    // 备份里有内嵌的壁纸文件时，把 base64 写回 documents，重装 / 换机后本地壁纸不丢
    final wallpaper = decoded["wallpaper"];
    if (wallpaper is Map &&
        wallpaper["data"] != null &&
        isSafeWallpaperRelPath(wallpaper["path"]?.toString() ?? '')) {
      try {
        final docs = await getApplicationDocumentsDirectory();
        final target = File("${docs.path}/${wallpaper["path"]}");
        await target.parent.create(recursive: true);
        await target.writeAsBytes(
          base64Decode(wallpaper["data"].toString()),
          flush: true,
        );
      } catch (_) {
        // 壁纸写回失败不影响其余配置恢复
      }
    }

    // AI 密钥是缓存过的明文，导入后必须清缓存，否则仍读到旧 Key（两个包都清）
    AgentConfigStore.clearSecretCache();

    _restoreAccounts(decoded["accounts"]);

    // 刷新内存中的账号列表，登录页无需重启即可看到恢复的账号
    try {
      getIt<MultiAccountUserInfoViewModel>().reload();
    } catch (_) {}
  }

  /// 导入完成后把恢复的设置立即应用到当前运行会话（免重启）。
  ///
  /// 覆盖：主题/跟随系统/自定义字色、壁纸配置（含本地壁纸文件）、全局字重与字号缩放、
  /// 卡片液态玻璃/纯色样式开关与纯色参数、底部液态玻璃开关、账号列表与新增账号槽位元数据。
  /// 返回 true = 全部立即生效；返回 false = 仅「单实例模式」开关较当前运行结构有变化，该项需重启生效。
  static Future<bool> applyRestoredSettingsLive(BuildContext context) async {
    final container = ProviderScope.containerOf(context, listen: false);

    // 先就绪并热重载壁纸配置，保证切到壁纸模式时壁纸服务已拿到恢复后的配置
    await WallpaperService.instance.reloadFromStorage();
    if (!context.mounted) return false;

    // 刷新账号轻量元数据（为恢复合并新增的槽位预注册 VM，已存在槽位保持不动）
    SingleAccountPageState.ensureLightweightSlotsRegistered();

    // 外观主题 / 自定义字色（无过渡直落，避免恢复瞬间闪色）
    container.read(themeProvider).reloadFromStorage();

    // 卡片样式（液态玻璃卡/纯色卡）、纯色参数与底部液态玻璃开关
    container.read(cardGlassEnabledProvider.notifier).state = SpUtil.getBool(
      spCardGlassEnabled,
      defValue: true,
    );
    container.read(blurEffectProvider.notifier).state = SpUtil.getBool(
      spBlurEffect,
      defValue: true,
    );

    // 全局字重与字号缩放
    context.findAncestorStateOfType<QlAppState>()?.reloadTypographyFromSp();

    // 单实例开关涉及槽位结构（1 个槽位 vs N 个槽位），运行中硬切会破坏内层导航栈，保留重启生效
    final navState = MultiAccountPageState.activeInstance;
    if (navState != null && navState.mounted) {
      final bool restoredSingle = SpUtil.getBool(
        spSingleInstance,
        defValue: false,
      );
      if (restoredSingle != navState.isSingleInstanceMode) {
        return false;
      }
    }
    return true;
  }

  /// 账号按 host 合并，避免覆盖当前已有账号。
  /// 备份里没有账号时不做任何写入，防止空备份把现有账号清空。
  static void _restoreAccounts(dynamic accounts) {
    if (accounts is! Map) return;
    final vm = getIt<MultiAccountUserInfoViewModel>();

    final history = accounts["history"];
    if (history is List) {
      for (final item in history) {
        if (item is! Map) continue;
        try {
          final bean = UserInfoBean.fromJson(Map<String, dynamic>.from(item));
          if (bean.host == null) continue;
          if (!vm.historyAccounts.any((e) => e.host == bean.host)) {
            vm.save2HistoryAccount(bean);
          }
        } catch (_) {}
      }
    }

    final tokens = accounts["tokens"];
    if (tokens is List && tokens.isNotEmpty) {
      final merged = <TokenBean>[...vm.tokenBeans];
      var added = false;
      for (final item in tokens) {
        if (item is! Map) continue;
        try {
          final bean = TokenBean.fromJson(Map<String, dynamic>.from(item));
          if (bean.host == null || bean.token == null) continue;
          if (!merged.any((e) => e.host == bean.host)) {
            merged.add(bean);
            added = true;
          }
        } catch (_) {}
      }
      if (added) vm.resetTokenBeans(merged);
    }
  }
}
