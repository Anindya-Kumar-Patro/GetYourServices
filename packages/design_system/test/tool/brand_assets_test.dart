import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the app icons and splash marks from [BrandMarkPainter] (the brand
/// package's "Open Threshold" vector).
///
///   cd packages/design_system
///   flutter test test/tool/brand_assets_test.dart --dart-define=RENDER_BRAND=true
///   cd ../../apps/customer && dart run flutter_launcher_icons && dart run flutter_native_splash:create
///   (same in apps/partner)
void main() {
  const render = bool.fromEnvironment('RENDER_BRAND');
  final ivory = AppColors.light.bg;
  final maroon = AppColors.light.primary;
  final gold = AppColors.light.accent;
  const white = Color(0xFFFFFFFF);

  Future<void> save(WidgetTester tester, Widget art, double size, String path) async {
    final key = GlobalKey();
    tester.view
      ..physicalSize = Size.square(size)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox.square(dimension: size, child: art),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  /// [markFraction] of the canvas, centred, on [background] (null = clear).
  Widget art({required Color mark, required Color accent, Color? background, double markFraction = 0.6}) => ColoredBox(
    color: background ?? const Color(0x00000000),
    child: FractionallySizedBox(
      widthFactor: markFraction,
      heightFactor: markFraction,
      child: CustomPaint(
        painter: BrandMarkPainter(color: mark, accent: accent),
      ),
    ),
  );

  for (final app in ['customer', 'partner']) {
    // Customer: full colour on ivory. Partner: the guide's single-colour
    // "white on maroon" variant, so the two apps are told apart at a glance
    // on a shop owner's phone.
    final partner = app == 'partner';
    final bg = partner ? maroon : ivory;
    final fg = partner ? white : maroon;
    final fgAccent = partner ? white : gold;
    final dir = '../../apps/$app/assets/brand';

    testWidgets('render $app icon', (t) async {
      await save(t, art(mark: fg, accent: fgAccent, background: bg), 1024, '$dir/icon.png');
    }, skip: !render);
    testWidgets('render $app adaptive foreground', (t) async {
      // flutter_launcher_icons insets the foreground by 16% and Android shows
      // the inner 66%: at 0.62 the mark fills ~60% of the visible circle,
      // matching the legacy icon.
      await save(t, art(mark: fg, accent: fgAccent, markFraction: 0.62), 1024, '$dir/icon_foreground.png');
    }, skip: !render);
    testWidgets('render $app monochrome', (t) async {
      await save(
        t,
        art(mark: const Color(0xFF000000), accent: const Color(0xFF000000), markFraction: 0.62),
        1024,
        '$dir/icon_monochrome.png',
      );
    }, skip: !render);
    testWidgets('render $app splash mark', (t) async {
      // Splash is ivory with a maroon mark for both apps (brief). Android 12+
      // shows the centre 2/3 of a 1152 canvas inside a circle.
      await save(t, art(mark: maroon, accent: gold, markFraction: 0.5), 1152, '$dir/splash.png');
    }, skip: !render);
    testWidgets('render $app dark splash mark', (t) async {
      // Dark phones: the dark canvas and the dark theme's rose primary, so
      // the hand-over to the dark Flutter splash doesn't flash ivory.
      const d = AppColors.dark;
      await save(t, art(mark: d.primary, accent: d.accent, markFraction: 0.5), 1152, '$dir/splash_dark.png');
    }, skip: !render);
  }
}
