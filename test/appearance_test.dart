import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/app_colors.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/ui/app_page_route.dart';
import 'package:qinglong_app/base/ui/container_page_route.dart';
import 'package:qinglong_app/base/ui/wallpaper_page_route.dart';
import 'package:qinglong_app/utils/app_config_backup.dart';
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 单包形态的运行时外观：启动迁移接线、壁纸模式的外观切换、字色键、系统栏、路由工厂。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // SpUtil 是单例：setMockInitialValues 换掉的是平台存储，单例手里还攥着旧的 SharedPreferences
  // 实例（带旧缓存）。所以预置数据一律先清空、再通过同一个实例写进去。
  Future<void> initWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    for (final MapEntry<String, Object> e in values.entries) {
      final Object v = e.value;
      if (v is int) {
        await SpUtil.putInt(e.key, v);
      } else if (v is String) {
        await SpUtil.putString(e.key, v);
      } else if (v is bool) {
        await SpUtil.putBool(e.key, v);
      }
    }
  }

  const String wallpaperKey = AppConfigBackup.wallpaperPrefKey;

  group('启动迁移接线（migrateAppearanceOnLaunch）', () {
    test('从壁纸版升级：外观值还是赛博值 → 改写成壁纸模式并写回存储', () async {
      await initWith({spThemeStyle: modeCyber, wallpaperKey: '{}'});

      expect(migrateAppearanceOnLaunch(), modeWallpaper);
      expect(SpUtil.getInt(spThemeStyle), modeWallpaper);
    });

    test('从主题版升级：外观值原样保留，不写存储', () async {
      await initWith({spThemeStyle: modeCyber});

      expect(migrateAppearanceOnLaunch(), modeCyber);
      expect(SpUtil.getInt(spThemeStyle), modeCyber);
    });

    test('装过壁纸版但外观值不是赛博：不动', () async {
      await initWith({spThemeStyle: modeLight, wallpaperKey: '{}'});

      expect(migrateAppearanceOnLaunch(), modeLight);
      expect(SpUtil.getInt(spThemeStyle), modeLight);
    });

    test('全新安装：没有存储值 → 默认赛博，不往存储里写', () async {
      await initWith({});

      expect(migrateAppearanceOnLaunch(), modeCyber);
      expect(SpUtil.getInt(spThemeStyle, defValue: -1), -1);
    });

    test('迁移之后 initialThemeMode 返回迁移后的外观值', () async {
      await initWith({spThemeStyle: modeCyber, wallpaperKey: '{}'});
      migrateAppearanceOnLaunch();

      expect(initialThemeMode(), modeWallpaper);
    });

    test('回归：迁移一次后用户再手动选深色模式，重启不再被改回壁纸模式', () async {
      // 首次冷启动：从壁纸版升上来（有壁纸配置键 + 旧值 3）→ 迁移到壁纸模式 4
      await initWith({
        spThemeStyle: modeCyber,
        wallpaperKey: '{"type":"gradient"}',
      });
      expect(migrateAppearanceOnLaunch(), modeWallpaper);
      expect(SpUtil.getInt(spThemeStyle), modeWallpaper);
      expect(SpUtil.getBool(spAppearanceLaunchMigrated), isTrue);

      // 用户在运行中手动切到「深色模式」（写入 modeCyber=3，壁纸配置键仍在）
      await SpUtil.putInt(spThemeStyle, modeCyber);

      // 连续模拟 3 次冷启动：每次都保持深色模式，不再回壁纸
      for (int i = 0; i < 3; i++) {
        expect(
          migrateAppearanceOnLaunch(),
          modeCyber,
          reason: '第 ${i + 1} 次重启应保持深色模式',
        );
        expect(SpUtil.getInt(spThemeStyle), modeCyber);
      }
    });

    test('回归：合并版内设置过壁纸再切深色模式（首次运行新包已有壁纸键），此后重启保持深色', () async {
      // 设备已有迁移标记（如已跑过新版一次，或从备份恢复置位），即使当前值是 3 也绝不再改写
      await initWith({
        spThemeStyle: modeCyber,
        wallpaperKey: '{"type":"solid"}',
        spAppearanceLaunchMigrated: true,
      });

      expect(migrateAppearanceOnLaunch(), modeCyber);
      expect(SpUtil.getInt(spThemeStyle), modeCyber);
    });

    test('迁移标记在首次迁移后持久化到存储（重启/备份可读到）', () async {
      await initWith({spThemeStyle: modeLight});
      expect(
        SpUtil.getBool(spAppearanceLaunchMigrated, defValue: false),
        isFalse,
      );
      migrateAppearanceOnLaunch();
      expect(
        SpUtil.getBool(spAppearanceLaunchMigrated, defValue: false),
        isTrue,
      );
      expect(SpUtil.getInt(spThemeStyle), modeLight);
    });
  });

  group('外观切换', () {
    test('切到壁纸模式：外观值、全局镜像、配色和主题底色都是壁纸模式的', () async {
      await initWith({});
      final ThemeViewModel vm = ThemeViewModel();
      expect(appearanceMode.value, vm.themeMode);

      vm.changeThemeInstant(modeWallpaper);

      expect(vm.themeMode, modeWallpaper);
      expect(vm.isWallpaper, isTrue);
      expect(vm.usesCyberPalette, isTrue, reason: '壁纸模式恒为深色配色');
      expect(appearanceMode.value, modeWallpaper);
      expect(SpUtil.getInt(spThemeStyle), modeWallpaper);
      expect(vm.themeColor, isA<WallpaperThemeColors>());
      expect(vm.themeColor.settingBgColor(), Colors.transparent);
      expect(vm.themeColor.appBarBg(), everyElement(Colors.transparent));
      expect(vm.currentTheme.scaffoldBackgroundColor, Colors.transparent);
      expect(vm.currentTheme.canvasColor, Colors.transparent);
    });

    test('壁纸 → 赛博 → 浅色 来回切：每次都落到对应的配色', () async {
      await initWith({});
      final ThemeViewModel vm = ThemeViewModel();

      vm.changeThemeInstant(modeWallpaper);
      vm.changeThemeInstant(modeCyber);
      expect(vm.isWallpaper, isFalse);
      expect(vm.usesCyberPalette, isTrue);
      expect(appearanceMode.value, modeCyber);
      expect(vm.themeColor, isA<CyberThemeColors>());
      expect(vm.themeColor.settingBgColor(), CyberColors.bg);
      expect(vm.currentTheme.scaffoldBackgroundColor, CyberColors.bg);

      vm.changeThemeInstant(modeLight);
      expect(vm.usesCyberPalette, isFalse);
      expect(appearanceMode.value, modeLight);
      expect(vm.themeColor, isA<LightThemeColors>());

      vm.changeThemeInstant(modeWallpaper);
      expect(vm.themeColor, isA<WallpaperThemeColors>());
    });

    test('壁纸模式不跟随系统明暗变化', () async {
      await initWith({});
      final ThemeViewModel vm = ThemeViewModel();
      vm.changeThemeInstant(modeWallpaper);
      await SpUtil.putBool(spThemeFollowSystem, true);

      vm.changeThemeWithSystemStatus();

      expect(vm.themeMode, modeWallpaper);
    });

    test('白色主题的切换能离开壁纸模式', () async {
      await initWith({});
      final ThemeViewModel vm = ThemeViewModel();
      vm.changeThemeInstant(modeWallpaper);

      vm.changeThemeInstant(modeWhite);

      expect(vm.themeMode, modeWhite);
      expect(vm.isWallpaper, isFalse);
    });

    test('字色：赛博读赛博的键，壁纸模式读壁纸版自己的键（ADR-0007）', () async {
      await initWith({
        spCyberPrimaryTextColor: 0xFF111111,
        spPrimaryTextColor: 0xFF222222,
      });
      final ThemeViewModel vm = ThemeViewModel();
      expect(vm.themeMode, modeCyber);
      expect(vm.primaryTextColor, const Color(0xFF111111));
      expect(vm.themeColor.titleColor(), const Color(0xFF111111));

      vm.changeThemeInstant(modeWallpaper);
      expect(vm.primaryTextColor, const Color(0xFF222222));
      expect(vm.themeColor.titleColor(), const Color(0xFF222222));
      expect(CyberColors.titleWhite, const Color(0xFF222222));

      vm.changeThemeInstant(modeCyber);
      expect(vm.themeColor.titleColor(), const Color(0xFF111111));
      expect(CyberColors.titleWhite, const Color(0xFFF0F0F0));
    });

    test('壁纸模式没设置过字色：用壁纸版的默认值（纯白 / 9A9A9A）', () async {
      await initWith({});
      final ThemeViewModel vm = ThemeViewModel();
      vm.changeThemeInstant(modeWallpaper);

      expect(vm.themeColor.titleColor(), const Color(0xFFFFFFFF));
      expect(vm.themeColor.descColor(), const Color(0xFF9A9A9A));
    });
  });

  group('随外观取值的其它出口', () {
    test('系统栏图标：壁纸模式用浅色，浅色外观用深色', () {
      expect(
        systemUiOverlayStyleFor(modeWallpaper).statusBarIconBrightness,
        Brightness.light,
      );
      expect(
        systemUiOverlayStyleFor(modeCyber).statusBarIconBrightness,
        Brightness.light,
      );
      expect(
        systemUiOverlayStyleFor(modeLight).statusBarIconBrightness,
        Brightness.dark,
      );
    });

    test('输入框圆角：壁纸模式是胶囊形（24），其它是 14', () {
      appearanceMode.value = modeWallpaper;
      expect(AppleColors.radiusInput, 24.0);
      appearanceMode.value = modeCyber;
      expect(AppleColors.radiusInput, 14.0);
    });

    test('路由工厂按当前外观选路由类', () {
      Widget build(BuildContext _) => const SizedBox();

      appearanceMode.value = modeWallpaper;
      expect(appPageRoute(builder: build), isA<WallpaperPageRoute>());
      expect(
        appPageRoute(builder: build, blurred: true),
        isA<WallpaperPageRoute>(),
      );

      appearanceMode.value = modeCyber;
      expect(appPageRoute(builder: build), isA<ContainerPageRoute>());
      appearanceMode.value = modeLight;
      expect(appPageRoute(builder: build), isA<ContainerPageRoute>());
    });
  });
}
