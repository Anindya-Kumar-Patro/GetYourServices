import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_gallery/gallery/groups.dart';
import 'package:gys_gallery/gallery/specimen.dart';
import 'package:gys_gallery/main.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Golden matrix: every gallery page × light/dark × en/or/hi × 1.0/2.0 text.
///
/// Each page is laid out at full length (no scrolling), so a component that
/// overflows at 200% text fails the test with a RenderFlex error rather
/// than hiding below the fold. Animations are disabled so pulses and
/// spinners settle.
void main() {
  setUpAll(() async {
    await loadAppFonts();
    // Show focus rings as a keyboard or switch-access user would see them.
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  });

  const width = 390.0;
  // 1× keeps the committed matrix small (~13 MB for 84 images). For sharper
  // review copies: --dart-define=GOLDEN_DPR=2 --dart-define=GOLDEN_DIR=review
  // (test/review/ is git-ignored).
  const dpr = int.fromEnvironment('GOLDEN_DPR', defaultValue: 1) * 1.0;
  const dir = String.fromEnvironment('GOLDEN_DIR', defaultValue: 'goldens/gallery');
  final contentKey = GlobalKey();

  Widget app(GalleryGroup g, {required bool dark, required String lang, required double scale, bool rtl = false}) {
    final locale = Locale(lang);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: GysLocales.supported,
      localizationsDelegates: GysLocales.delegates,
      theme: dark ? AppTheme.dark(locale) : AppTheme.light(locale),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: rtl ? Directionality(textDirection: TextDirection.rtl, child: child!) : child!,
      ),
      home: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: KeyedSubtree(
            key: contentKey,
            child: GroupSheet(group: g, copy: PreviewCopy.of(lang)),
          ),
        ),
      ),
    );
  }

  for (final g in galleryGroups) {
    for (final dark in [false, true]) {
      for (final lang in ['en', 'or', 'hi']) {
        for (final scale in [1.0, 2.0]) {
          final name = '${g.id}_${dark ? 'dark' : 'light'}_${lang}_${scale == 1 ? '100' : '200'}';
          testWidgets('gallery $name', (tester) async {
            // Lay out tall, measure, then shrink the surface to the content.
            tester.view
              ..physicalSize = const Size(width * dpr, 12000 * dpr)
              ..devicePixelRatio = dpr;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(app(g, dark: dark, lang: lang, scale: scale));
            await tester.pump(const Duration(milliseconds: 500));
            final h = tester.getSize(find.byKey(contentKey)).height.ceilToDouble();
            tester.view.physicalSize = Size(width * dpr, h * dpr);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            await expectLater(find.byType(MaterialApp), matchesGoldenFile('$dir/$name.png'));
          });
        }
      }
    }
  }

  // TalkBack and touch: every gallery page in light English at both sizes.
  for (final g in galleryGroups) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('a11y guidelines ${g.id} ${scale == 1 ? '100' : '200'}', (tester) async {
        final handle = tester.ensureSemantics();
        tester.view
          ..physicalSize = const Size(width * dpr, 12000 * dpr)
          ..devicePixelRatio = dpr;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(app(g, dark: false, lang: 'en', scale: scale));
        await tester.pump(const Duration(milliseconds: 500));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }

  // Edge case S1-15: RTL isn't a target, but nothing may assume LTR in a way
  // that breaks under a right-to-left Directionality (overflow throws here).
  for (final g in galleryGroups) {
    testWidgets('rtl_directionality_lays_out ${g.id}', (tester) async {
      tester.view
        ..physicalSize = const Size(width * dpr, 12000 * dpr)
        ..devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(g, dark: false, lang: 'en', scale: 2, rtl: true));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });
  }
}
