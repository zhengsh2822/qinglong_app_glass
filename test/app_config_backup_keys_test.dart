import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/utils/app_config_backup.dart';

void main() {
  group('备份收哪些京东助手的键', () {
    test('手机号、短信开关、面板地址和面板 API 凭据进备份', () {
      for (final k in [
        'jdck_phoneStr_0',
        'jdck_selectedPhone_1',
        'jdck_smsEnabled_0',
        'jdck_passwordHidden_0',
        'jdck_ql_address_0',
        'jdck_ql_client_id_0',
        'jdck_ql_client_secret_0',
        'jdck_ql_token_0',
      ]) {
        expect(AppConfigBackup.isJdckConfigKey(k), isTrue, reason: k);
      }
    });

    test('名字里带 cookie 的键不进备份（两个包统一保护）', () {
      for (final k in ['jdck_cookie_0', 'jdck_Cookie_2']) {
        expect(AppConfigBackup.isJdckConfigKey(k), isFalse, reason: k);
      }
    });

    test('不是京东助手的键不收', () {
      expect(AppConfigBackup.isJdckConfigKey('spThemeStyle'), isFalse);
      expect(AppConfigBackup.isJdckConfigKey('jdck'), isFalse);
      expect(AppConfigBackup.isJdckConfigKey('agent_session_v5_0'), isFalse);
    });
  });
}
