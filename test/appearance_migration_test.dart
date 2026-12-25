import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance_migration.dart';
import 'package:qinglong_app/base/theme.dart'
    show modeCyber, modeDark, modeLight, modeWhite;

void main() {
  group('首次启动的外观值迁移', () {
    test('从主题版升级：各外观值原样保留（赛博值不会被当成壁纸模式）', () {
      for (final mode in [modeLight, modeWhite, modeDark, modeCyber]) {
        expect(
          resolveAppearanceOnLaunch(storedMode: mode, fromWallpaperEdition: false),
          mode,
          reason: '外观值 $mode 应保持不变',
        );
      }
    });

    test('从壁纸版升级：壁纸版留下的赛博值改写成壁纸模式', () {
      expect(
        resolveAppearanceOnLaunch(storedMode: modeCyber, fromWallpaperEdition: true),
        modeWallpaper,
      );
    });

    test('全新安装：存储里没有外观值，迁移后仍然没有（由调用方取默认值）', () {
      expect(
        resolveAppearanceOnLaunch(storedMode: null, fromWallpaperEdition: false),
        isNull,
      );
      // 装过壁纸版、但还没写过外观值的极端情况：也不凭空造出一个值
      expect(
        resolveAppearanceOnLaunch(storedMode: null, fromWallpaperEdition: true),
        isNull,
      );
    });

    test('两版先后装过：装过壁纸版，但外观值不是壁纸版留下的赛博值时不动', () {
      for (final mode in [modeLight, modeWhite, modeDark]) {
        expect(
          resolveAppearanceOnLaunch(storedMode: mode, fromWallpaperEdition: true),
          mode,
          reason: '外观值 $mode 应保持不变',
        );
      }
      // 已经是壁纸模式的（迁移过一次）不会被再次改写
      expect(
        resolveAppearanceOnLaunch(
          storedMode: modeWallpaper,
          fromWallpaperEdition: true,
        ),
        modeWallpaper,
      );
      expect(
        resolveAppearanceOnLaunch(
          storedMode: modeWallpaper,
          fromWallpaperEdition: false,
        ),
        modeWallpaper,
      );
    });
  });
}
