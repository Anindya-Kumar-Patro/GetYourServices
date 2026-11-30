import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:gys_gallery/preview/home_preview.dart';
import 'package:gys_gallery/preview/order_preview.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> shoot(
    WidgetTester tester, {
    required String name,
    required Widget Function(PreviewCopy) screen,
    required String lang,
    required bool dark,
    double height = 844,
  }) async {
    tester.view
      ..physicalSize = Size(390 * 3, height * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final locale = Locale(lang);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: GysLocales.supported,
        localizationsDelegates: GysLocales.delegates,
        theme: dark ? AppTheme.dark(locale) : AppTheme.light(locale),
        home: screen(PreviewCopy.of(lang)),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/preview_${name}_${dark ? 'dark' : 'light'}_$lang.png'),
    );
  }

  for (final dark in [false, true]) {
    for (final lang in ['en', 'or']) {
      testWidgets('home preview ${dark ? 'dark' : 'light'} $lang', (t) async {
        await shoot(
          t,
          name: 'home',
          screen: (c) => HomePreview(copy: c),
          lang: lang,
          dark: dark,
        );
      });
    }
    testWidgets('home preview full length ${dark ? 'dark' : 'light'} en', (t) async {
      await shoot(
        t,
        name: 'home_full',
        screen: (c) => HomePreview(copy: c),
        lang: 'en',
        dark: dark,
        height: 1640,
      );
    });
    testWidgets('order preview ${dark ? 'dark' : 'light'} en', (t) async {
      await shoot(
        t,
        name: 'order',
        screen: (c) => OrderPreview(copy: c),
        lang: 'en',
        dark: dark,
      );
    });
  }
}
