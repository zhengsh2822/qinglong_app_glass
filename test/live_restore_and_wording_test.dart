import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/multi_account_userinfo_viewmodel.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/blur_effect.dart';
import 'package:qinglong_app/base/ui/card_glass_mode.dart';
import 'package:qinglong_app/module/others/blur_settings_page.dart';
import 'package:qinglong_app/main.dart' show getIt;
import 'package:qinglong_app/utils/app_config_backup.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel pathProviderChannel =
      MethodChannel('plugins.flutter.io/path_provider');

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall call) async {
      if (call.method == 'getApplicationDocumentsDirectory' ||
          call.method == 'getTemporaryDirectory' ||
          call.method == 'getApplicationSupportDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    });
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    if (!getIt.isRegistered<MultiAccountUserInfoViewModel>()) {
      getIt.registerSingleton<MultiAccountUserInfoViewModel>(
        MultiAccountUserInfoViewModel(),
      );
    }
  });

  tearDown(() {
    if (getIt.isRegistered<MultiAccountUserInfoViewModel>()) {
      getIt.unregister<MultiAccountUserInfoViewModel>();
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
  });

  testWidgets('卡片样式页文案统一为液态玻璃卡/纯色卡，不含旧高斯模糊或开发词介绍', (tester) async {
    await SpUtil.putBool(spCardGlassEnabled, true);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const BlurSettingsPage(),
        ),
      ),
    );
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('液态玻璃卡'), findsWidgets);
    expect(find.text('毛玻璃卡'), findsNothing);
    expect(find.textContaining('毛玻璃'), findsNothing);
    expect(find.textContaining('高斯模糊'), findsNothing);
    expect(find.textContaining('prism', findRichText: true), findsNothing);
  });

  test(
    'pubspec.yaml 已移除 liquid_glass_easy 与 flutter_displaymode，旧液态玻璃包目录已删除',
    () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('liquid_glass_easy'), isFalse);
      expect(pubspec.contains('flutter_displaymode'), isFalse);
      expect(Directory('packages/liquid_glass_easy').existsSync(), isFalse);
      expect(
        File('lib/base/ui/liquid_glass_shapes.dart').existsSync(),
        isFalse,
      );
    },
  );

  testWidgets(
    '配置恢复后 applyRestoredSettingsLive 立即热更新主题/卡片样式/液态玻璃开关/字重（不重启 App）',
    (tester) async {
      // 1. 先造一份目标配置：浅色模式(0) + 纯色卡(false) + 液态玻璃开关 false + 字重 600
      await SpUtil.putInt(spThemeStyle, 0);
      await SpUtil.putBool(spCardGlassEnabled, false);
      await SpUtil.putBool(spBlurEffect, false);
      await SpUtil.putInt(spTextFontWeight, 600);
      // PBKDF2 加密与文件 I/O 走真实异步，需 runAsync
      final tmp = File('${Directory.systemTemp.path}/live_restore_test.qlbak');
      await tester.runAsync(() async {
        final bytes = await AppConfigBackup.exportBytes('test-pass-1234');
        await tmp.writeAsBytes(bytes, flush: true);
      });
      addTearDown(() {
        if (tmp.existsSync()) tmp.deleteSync();
      });

      // 2. 把当前环境改成另一套值：赛博模式(3) + 液态玻璃卡(true) + 液态玻璃开关 true + 字重 400
      await SpUtil.putInt(spThemeStyle, 3);
      await SpUtil.putBool(spCardGlassEnabled, true);
      await SpUtil.putBool(spBlurEffect, true);
      await SpUtil.putInt(spTextFontWeight, 400);

      late BuildContext pageContext;
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Consumer(
              builder: (context, ref, _) {
                pageContext = context;
                container = ProviderScope.containerOf(context, listen: false);
                final themeMode = ref.watch(themeProvider).themeMode;
                return Scaffold(body: Center(child: Text('mode=$themeMode')));
              },
            ),
          ),
        ),
      );
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }

      // 3. 恢复文件（真实异步解密）+ 免重启热应用
      final bool allApplied = (await tester.runAsync(() async {
            await AppConfigBackup.restoreFromFile(tmp.path, 'test-pass-1234');
            return AppConfigBackup.applyRestoredSettingsLive(pageContext);
          })) ??
          false;
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }

      expect(tester.takeException(), isNull);
      expect(allApplied, isTrue);
      expect(container.read(themeProvider).themeMode, 0);
      expect(appearanceMode.value, 0);
      expect(container.read(cardGlassEnabledProvider), isFalse);
      expect(container.read(blurEffectProvider), isFalse);
      expect(container.read(textWeightProvider), 600);
      expect(find.text('mode=0'), findsOneWidget, reason: '界面在运行中直接按恢复主题重建');
    },
  );
}
