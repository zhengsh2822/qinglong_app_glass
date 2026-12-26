import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/utils/app_config_backup.dart';

void main() {
  group('备份里的壁纸相对路径校验', () {
    test('应用自己写的相对路径通过', () {
      expect(AppConfigBackup.isSafeWallpaperRelPath('wallpapers/wp_1700000000000.png'), isTrue);
      expect(AppConfigBackup.isSafeWallpaperRelPath('wallpapers/sub/a.jpg'), isTrue);
    });

    test('能写到应用目录之外的路径被拒绝', () {
      expect(AppConfigBackup.isSafeWallpaperRelPath('../shared_prefs/x.xml'), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath('wallpapers/../../databases/db'), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath('/data/data/other/file'), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath(r'..\..\x'), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath('C:/x'), isFalse);
    });

    test('空路径和空段落被拒绝', () {
      expect(AppConfigBackup.isSafeWallpaperRelPath(''), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath('wallpapers//a.png'), isFalse);
      expect(AppConfigBackup.isSafeWallpaperRelPath('./a.png'), isFalse);
    });
  });
}
