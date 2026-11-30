import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the PLACEHOLDER app icons and splash marks from [BrandMarkPainter].
///
///   cd packages/design_system
///   flutter test test/tool/brand_assets_test.dart --dart-define=RENDER_BRAND=true
///   cd ../../apps/customer && dart run flutter_launcher_icons && dart run flutter_native_splash:create
///   (same in apps/partner)
///
/// When the designer's logo arrives, replace the PNGs in apps/*/assets/brand
/// and rerun the two generators; this file can then go.
void main() {
  const render = bool.fromEnvironment('RENDER_BRAND');
  final ivory = AppColors.light.bg;
  final maroon = AppColors.light.primary;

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
  Widget art({required Color mark, required Color eye, Color? background, double markFraction = 0.6}) => ColoredBox(
    color: background ?? const Color(0x00000000),
    child: FractionallySizedBox(
      widthFactor: markFraction,
      heightFactor: markFraction,
      child: CustomPaint(
        painter: BrandMarkPainter(color: mark, eye: eye),
      ),
    ),
  );

  for (final app in ['customer', 'partner']) {
    // Customer: maroon mark on ivory. Partner: ivory on maroon, so the two
    // apps are told apart at a glance on a shop owner's phone.
    final partner = app == 'partner';
    final bg = partner ? maroon : ivory;
    final fg = partner ? ivory : maroon;
    final dir = '../../apps/$app/assets/brand';

    testWidgets('render $app icon', (t) async {
      await save(t, art(mark: fg, eye: bg, background: bg), 1024, '$dir/icon.png');
    }, skip: !render);
    testWidgets('render $app adaptive foreground', (t) async {
      // flutter_launcher_icons insets the foreground by 16% and Android shows
      // the inner 66%: at 0.62 the mark fills ~60% of the visible circle,
      // matching the legacy icon.
      await save(t, art(mark: fg, eye: bg, markFraction: 0.62), 1024, '$dir/icon_foreground.png');
    }, skip: !render);
    testWidgets('render $app monochrome', (t) async {
      await save(
        t,
        art(mark: const Color(0xFF000000), eye: const Color(0x00000000), markFraction: 0.62),
        1024,
        '$dir/icon_monochrome.png',
      );
    }, skip: !render);
    testWidgets('render $app splash mark', (t) async {
      // Splash is ivory with a maroon mark for both apps (brief). Android 12+
      // shows the centre 2/3 of a 1152 canvas inside a circle.
      await save(t, art(mark: maroon, eye: ivory, markFraction: 0.5), 1152, '$dir/splash.png');
    }, skip: !render);
    testWidgets('render $app dark splash mark', (t) async {
      // Dark phones: the dark canvas and the dark theme's rose primary, so
      // the hand-over to the dark Flutter splash doesn't flash ivory.
      const d = AppColors.dark;
      await save(t, art(mark: d.primary, eye: d.bg, markFraction: 0.5), 1152, '$dir/splash_dark.png');
    }, skip: !render);
  }
}
