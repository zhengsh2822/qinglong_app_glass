import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/base/appearance.dart';
import 'package:qinglong_app/base/edition.dart';
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart' show modeCyber, modeLight, modeWhite;
import 'package:qinglong_app/utils/sp_utils.dart';
import 'package:qinglong_app/utils/version_compare.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseReleaseTag 正式 tag 解析', () {
    test('接受带 v/V 或裸三段版本号', () {
      expect(parseReleaseTag('v3.1.0'), '3.1.0');
      expect(parseReleaseTag('3.1.0'), '3.1.0');
      expect(parseReleaseTag('  V3.10.2  '), '3.10.2');
    });

    test('拒绝预发布、构建元数据与非标准 tag', () {
      expect(parseReleaseTag('v3.1.0-rc.1'), isNull);
      expect(parseReleaseTag('v3.1.0+300'), isNull);
      expect(parseReleaseTag('3.1'), isNull);
      expect(parseReleaseTag('ios-v1.2.0'), isNull);
      expect(parseReleaseTag('migrate-to-unified-v3.1.0'), isNull);
      expect(parseReleaseTag(''), isNull);
      expect(parseReleaseTag(null), isNull);
    });
  });

  group('compareSemver 数字段比较（禁止字典序误判）', () {
    test('大段位差异与进位正确', () {
      expect(compareSemver('3.10.0', '3.9.0'), greaterThan(0));
      expect(compareSemver('3.0.10', '3.0.9'), greaterThan(0));
      expect(compareSemver('3.1.0', '3.0.99'), greaterThan(0));
      expect(compareSemver('4.0.0', '3.99.99'), greaterThan(0));
      expect(compareSemver('3.0.0', '3.0.0'), 0);
      expect(compareSemver('3.0.1', '3.1.0'), lessThan(0));
    });
  });

  group('版本更新判定矩阵', () {
    test('cmp == 0：同正式版本，不论本地构建号多大都不算有线上新版', () {
      expect(
        evaluateReleaseUpdate(remoteTag: 'v3.0.0', localVersionName: '3.0.0'),
        ReleaseUpdateStatus.upToDate,
      );
      // 本地 3.0.0 (305) vs 远端 v3.0.0：本地构建号 305 在比较函数里完全不参与
      expect(compareSemver('3.0.0', '3.0.0'), 0);
    });

    test('cmp > 0：远端正式版更高才提示；cmp < 0：本地领先不提示', () {
      expect(
        evaluateReleaseUpdate(remoteTag: 'v3.0.1', localVersionName: '3.0.0'),
        ReleaseUpdateStatus.newerRemote,
      );
      expect(
        evaluateReleaseUpdate(remoteTag: 'v3.1.0', localVersionName: '3.0.0'),
        ReleaseUpdateStatus.newerRemote,
      );
      expect(
        evaluateReleaseUpdate(remoteTag: 'v3.0.0', localVersionName: '3.1.0'),
        ReleaseUpdateStatus.aheadOfRemote,
      );
    });

    test('非标准 tag 返回 invalid', () {
      expect(
        evaluateReleaseUpdate(remoteTag: 'ios-v3.2.0', localVersionName: '3.0.0'),
        ReleaseUpdateStatus.invalid,
      );
      expect(
        evaluateReleaseUpdate(remoteTag: '', localVersionName: '3.0.0'),
        ReleaseUpdateStatus.invalid,
      );
    });
  });

  test('同正式版本手动提示：本地开发包带括号构建号，正式包不带括号', () {
    expect(
      buildUpToDateMessage(localBuildCode: '301', isFormalRelease: false),
      '已是最新正式版（本地构建 301）',
    );
    expect(
      buildUpToDateMessage(localBuildCode: '306', isFormalRelease: true),
      '已是最新正式版',
    );
  });

  group('pickReleaseApkUrl 制品选择', () {
    const tagUrl = 'https://github.com/$kReleaseRepo/releases/tag/v3.1.0';

    test('优先精确匹配 qinglong_app_glass_v<X.Y.Z>.apk，忽略 sha256/ipa/demo', () {
      final json = <String, dynamic>{
        'assets': <Map<String, dynamic>>[
          {
            'name': 'qinglong_app_glass_v3.1.0.apk.sha256',
            'browser_download_url': 'https://x/sha',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0_ios_unsigned.ipa',
            'browser_download_url': 'https://x/ipa',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0_demo.apk',
            'browser_download_url': 'https://x/demo',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0_release_40.apk',
            'browser_download_url': 'https://x/old-naming',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0.apk',
            'browser_download_url': 'https://x/exact',
          },
        ],
      };
      expect(
        pickReleaseApkUrl(releaseJson: json, remoteVer: '3.1.0', tagReleaseUrl: tagUrl),
        'https://x/exact',
      );
    });

    test('无精确匹配且非 demo APK 恰好 1 个时选中它', () {
      final json = <String, dynamic>{
        'assets': <Map<String, dynamic>>[
          {
            'name': 'qinglong_app_glass_v3.1.0_release_40.apk',
            'browser_download_url': 'https://x/only-apk',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0_demo.apk',
            'browser_download_url': 'https://x/demo',
          },
          {
            'name': 'app.ipa',
            'browser_download_url': 'https://x/ipa',
          },
        ],
      };
      expect(
        pickReleaseApkUrl(releaseJson: json, remoteVer: '3.1.0', tagReleaseUrl: tagUrl),
        'https://x/only-apk',
      );
    });

    test('无精确匹配且非 demo APK 多于 1 个或无 APK 时兜底打开 tag 发布页', () {
      final multi = <String, dynamic>{
        'assets': <Map<String, dynamic>>[
          {
            'name': 'qinglong_app_glass_v3.1.0_a.apk',
            'browser_download_url': 'https://x/a',
          },
          {
            'name': 'qinglong_app_glass_v3.1.0_b.apk',
            'browser_download_url': 'https://x/b',
          },
        ],
      };
      expect(
        pickReleaseApkUrl(releaseJson: multi, remoteVer: '3.1.0', tagReleaseUrl: tagUrl),
        tagUrl,
      );
      expect(
        pickReleaseApkUrl(
          releaseJson: const {'assets': []},
          remoteVer: '3.1.0',
          tagReleaseUrl: tagUrl,
        ),
        tagUrl,
      );
    });
  });

  group('统一发布仓库与 tag 去重 SP', () {
    test('四种外观下 releaseRepo 与 kReleaseRepo 恒等于统一主仓库', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await SpUtil.getInstance();
      final original = appearanceMode.value;
      try {
        for (final int m in <int>[modeLight, modeWhite, modeCyber, modeWallpaper]) {
          appearanceMode.value = m;
          expect(releaseRepo, 'zhengsh2822/qinglong_app_glass');
          expect(releaseRepo, kReleaseRepo);
        }
      } finally {
        appearanceMode.value = original;
      }
    });

    test('spGithubLastRemindTag 读写正常', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await SpUtil.getInstance();
      expect(SpUtil.getString(spGithubLastRemindTag, defValue: ''), '');
      await SpUtil.putString(spGithubLastRemindTag, 'v3.1.0');
      expect(SpUtil.getString(spGithubLastRemindTag, defValue: ''), 'v3.1.0');
    });
  });
}
