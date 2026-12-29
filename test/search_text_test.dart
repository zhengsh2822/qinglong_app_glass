import 'package:flutter_test/flutter_test.dart';
import 'package:qinglong_app/module/env/env_bean.dart';
import 'package:qinglong_app/module/task/task_bean.dart';
import 'package:qinglong_app/utils/search_text.dart';

void main() {
  group('normalizeSearchQuery 规范化', () {
    test('前导、尾随、首尾多余空格均被忽略', () {
      expect(normalizeSearchQuery(' Flash '), 'flash');
      expect(normalizeSearchQuery('Flash '), 'flash');
      expect(normalizeSearchQuery('  Flash'), 'flash');
      expect(normalizeSearchQuery('  Flash  '), 'flash');
    });

    test('全角空格、NBSP、制表与换行等空白全部去除并转小写', () {
      expect(normalizeSearchQuery('　Flash\u00A0'), 'flash');
      expect(normalizeSearchQuery('\tFlash\n'), 'flash');
      expect(
        normalizeSearchQuery('Ｆlash'),
        'Ｆlash'.toLowerCase(),
      ); // 全角字母不特殊处理，仅空格
    });

    test('词内多余空格与纯空白输入', () {
      expect(normalizeSearchQuery('Fl  ash'), 'flash');
      expect(normalizeSearchQuery('   '), '');
      expect(normalizeSearchQuery('　 \u00A0 '), '');
      expect(normalizeSearchQuery(''), '');
    });
  });

  group('统一匹配规则（忽略大小写与无关空白）', () {
    test('Flash 带任意位置空格都能命中名称 Flash', () {
      for (final raw in [
        'Flash',
        ' Flash ',
        'Flash ',
        '  Flash',
        '　Flash　',
        'Fl ash',
        'F  l  a  s  h',
      ]) {
        expect(
          matchesSearchText('Flash', raw),
          isTrue,
          reason: '查询 [$raw] 应命中 Flash',
        );
      }
    });

    test('纯空格查询等价于未输入（目标为 null 或空串也命中）', () {
      expect(matchesSearchText('Flash', '   '), isTrue);
      expect(matchesSearchText('Flash', '　'), isTrue);
      expect(matchesSearchText(null, '   '), isTrue);
      expect(matchesSearchText('', ''), isTrue);
    });

    test('查询带空格也能匹配目标中带空格的文本', () {
      expect(matchesSearchText('Flash 脚本', 'Flash 脚本'), isTrue);
      expect(matchesSearchText('Flash脚本', 'Flash 脚本'), isTrue);
      expect(matchesSearchText('Flash 脚本', ' Flash脚本 '), isTrue);
      expect(matchesSearchText('FLASH脚本', 'flash脚本'), isTrue);
    });

    test('不该命中的词不误命中', () {
      expect(matchesSearchText('Flash', 'FlashX'), isFalse);
      expect(matchesSearchText('Flash', 'Fl ashX'), isFalse);
      expect(matchesSearchText(null, 'flash'), isFalse);
      expect(matchesSearchText('', 'flash'), isFalse);
    });

    test('多字段任一命中即算匹配（OR）', () {
      final fields = <String?>['定时任务A', 'bash Flash.sh', '0 0 * * *'];
      expect(matchesAnySearchField(fields, ' Flash '), isTrue);
      expect(matchesAnySearchField(fields, '　任务a　'), isTrue);
      expect(matchesAnySearchField(fields, '不存在的关键词'), isFalse);
      expect(matchesAnySearchField(<String?>[null, null], '   '), isTrue);
    });
  });

  group('EnvBean / TaskBean matchSearch 与列表全选一致性', () {
    test('EnvBean.matchSearch 忽略空格并覆盖 name/value/remarks', () {
      final bean = EnvBean(name: 'Flash', value: 'ab cd 123', remarks: '备注 脚本');
      expect(bean.matchSearch(' Flash '), isTrue);
      expect(bean.matchSearch('abcd123'), isTrue); // 值内空白忽略
      expect(bean.matchSearch(' abcd '), isTrue);
      expect(bean.matchSearch('备注脚本'), isTrue);
      expect(bean.matchSearch('   '), isTrue);
      expect(bean.matchSearch('其他'), isFalse);
    });

    test('TaskBean.matchSearch 覆盖 name/command/schedule，列表与全选同源', () {
      final bean = TaskBean(
        name: 'Flash签到',
        command: 'bash task_flash.sh',
        schedule: '0 9 * * *',
      );
      expect(bean.matchSearch('Flash '), isTrue);
      expect(bean.matchSearch(' Fl ash '), isTrue);
      expect(bean.matchSearch('bash task_flash.sh '), isTrue);
      expect(bean.matchSearch('0 9 * * *'), isTrue);
      expect(bean.matchSearch('   '), isTrue);
      expect(bean.matchSearch('其他任务'), isFalse);
    });
  });
}
