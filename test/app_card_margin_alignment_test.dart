import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qinglong_app/base/appearance_migration.dart' show modeWallpaper;
import 'package:qinglong_app/base/sp_const.dart';
import 'package:qinglong_app/base/theme.dart';
import 'package:qinglong_app/base/theme_scope.dart';
import 'package:qinglong_app/base/ui/app_card.dart';
import 'package:qinglong_app/base/ui/glass_card.dart';
import 'package:qinglong_app/base/ui/other_page_card.dart';
import 'package:qinglong_app/utils/sp_utils.dart';

Widget _host({required int mode, required Widget child}) {
  return ProviderScope(
    overrides: [
      themeProvider.overrideWith(
        (ref) => ThemeViewModel()..changeThemeInstant(mode),
      ),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        return MaterialApp(
          home: ThemeColorsScope(
            colors: ref.watch(themeProvider).themeColor,
            child: Scaffold(body: Center(child: child)),
          ),
        );
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await SpUtil.getInstance();
    await SpUtil.clear();
    await SpUtil.putBool(spCardGlassEnabled, true);
  });

  testWidgets('AppCard 非壁纸默认边距为 0（与壁纸 GlassCard 对齐），显式 margin 保留', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeCyber, child: const AppCard(child: Text('x'))),
    );
    await tester.pump();
    final other = tester.widget<OtherPageCard>(find.byType(OtherPageCard));
    expect(other.margin, EdgeInsets.zero, reason: '非壁纸默认不能再叠加 OtherPageCard 的左右 16');

    await tester.pumpWidget(
      _host(
        mode: modeCyber,
        child: const AppCard(
          margin: EdgeInsets.symmetric(horizontal: 4),
          child: Text('x'),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.widget<OtherPageCard>(find.byType(OtherPageCard)).margin,
      const EdgeInsets.symmetric(horizontal: 4),
    );
  });

  testWidgets('AppCard 壁纸分支默认无边距，与其它外观一致', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeWallpaper, child: const AppCard(child: Text('x'))),
    );
    await tester.pump();
    final glass = tester.widget<GlassCard>(find.byType(GlassCard));
    expect(glass.margin, isNull, reason: 'GlassCard 默认无边距，外部页面 padding 统一留白');
  });

  testWidgets('AppCard.listItem 非壁纸默认左右边距 15', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeCyber, child: const AppCard.listItem(child: Text('x'))),
    );
    await tester.pump();
    expect(
      tester.widget<OtherPageCard>(find.byType(OtherPageCard)).margin,
      const EdgeInsets.symmetric(horizontal: 15),
    );
  });

  testWidgets('AppCard.listItem 壁纸默认左右边距 15', (tester) async {
    await tester.pumpWidget(
      _host(
        mode: modeWallpaper,
        child: const AppCard.listItem(child: Text('x')),
      ),
    );
    await tester.pump();
    expect(
      tester.widget<GlassListItemCard>(find.byType(GlassListItemCard)).margin,
      const EdgeInsets.symmetric(horizontal: 15),
    );
  });

  testWidgets('AppSettingsCard 非壁纸默认左右边距 15，与壁纸 SettingsCard 对齐', (tester) async {
    await tester.pumpWidget(
      _host(mode: modeCyber, child: const AppSettingsCard(child: Text('x'))),
    );
    await tester.pump();
    expect(
      tester.widget<OtherPageCard>(find.byType(OtherPageCard)).margin,
      const EdgeInsets.symmetric(horizontal: 15),
    );
  });
}
