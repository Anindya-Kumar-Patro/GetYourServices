// Frame timings for the gallery on a real device (edge case S1-7).
//
//   cd apps/gallery
//   flutter drive --profile -d <device> \
//     --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart
//
// Results: build/integration_response_data.json (one summary per scenario).
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_gallery/gallery/groups.dart';
import 'package:gys_gallery/main.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Some pages loop forever (skeleton shimmer, loading spinners), so wait a
  // fixed stretch of real frames instead of pumpAndSettle.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> flingThrough(WidgetTester tester) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 4; i++) {
      await tester.fling(scrollable, const Offset(0, -900), 2500);
      await settle(tester);
    }
    for (var i = 0; i < 4; i++) {
      await tester.fling(scrollable, const Offset(0, 900), 2500);
      await settle(tester);
    }
  }

  Future<void> openTile(WidgetTester tester, String title) async {
    final tile = find.text(title);
    await tester.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(tile);
    await settle(tester);
  }

  testWidgets('gallery_frame_timings', (tester) async {
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    await tester.pumpWidget(const GalleryApp());
    await settle(tester);

    // Scroll every component page and both preview screens.
    await binding.watchPerformance(() async {
      for (final title in [for (final g in galleryGroups) g.title, 'Customer home', 'Order detail']) {
        await openTile(tester, title);
        await flingThrough(tester);
        await tester.binding.handlePopRoute(); // system Back; demo bars have their own back buttons
        await settle(tester);
      }
    }, reportKey: 'scroll_all_pages');

    // Runtime theme switch (ThemeExtension lerp), edge case S1-13.
    await tester.scrollUntilVisible(find.text('Dark'), -200, scrollable: find.byType(Scrollable).first);
    await binding.watchPerformance(() async {
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text(i.isEven ? 'Dark' : 'Light'));
        await settle(tester);
      }
    }, reportKey: 'theme_switch');

    // Language switch rebuilds every string (Odia ↔ English), edge case S1-14.
    await binding.watchPerformance(() async {
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text(i.isEven ? 'ଓଡ଼ିଆ' : 'English'));
        await settle(tester);
      }
    }, reportKey: 'locale_switch');
  });
}
