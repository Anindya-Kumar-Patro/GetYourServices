import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gys_test_support/gys_test_support.dart';

/// A 100×100 white PNG with [changed] pixels painted black.
Future<Uint8List> _png(int changed) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawRect(const ui.Rect.fromLTWH(0, 0, 100, 100), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
  final black = ui.Paint()..color = const ui.Color(0xFF000000);
  for (var i = 0; i < changed; i++) {
    canvas.drawRect(ui.Rect.fromLTWH((i % 100).toDouble(), (i ~/ 100).toDouble(), 1, 1), black);
  }
  final image = await recorder.endRecording().toImage(100, 100);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  late Directory dir;
  late TolerantGoldenComparator comparator;
  final golden = Uri.parse('base.png');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('gys_golden');
    await File('${dir.path}/base.png').writeAsBytes(await _png(0));
    // 0.5 % of 10 000 pixels = 50 pixels may differ.
    comparator = TolerantGoldenComparator(Uri.file('${dir.path}/anchor_test.dart'), tolerancePercent: 0.5);
  });

  tearDown(() => dir.delete(recursive: true));

  test('identical images pass', () async {
    expect(await comparator.compare(await _png(0), golden), isTrue);
  });

  test('differences within the tolerance pass', () async {
    expect(await comparator.compare(await _png(40), golden), isTrue);
  });

  test('differences beyond the tolerance fail', () async {
    await expectLater(comparator.compare(await _png(80), golden), throwsA(isA<TestFailure>()));
  });

  test(
    'tolerance is exact (0) unless GOLDEN_TOLERANCE is set',
    () => expect(goldenTolerancePercent, 0),
    skip: const String.fromEnvironment('GOLDEN_TOLERANCE').isNotEmpty ? 'GOLDEN_TOLERANCE is set for this run' : false,
  );
}
