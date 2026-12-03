/// Test-only helpers. Import from `test/flutter_test_config.dart`.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Golden tolerance in percent of differing pixels, from
/// `--dart-define=GOLDEN_TOLERANCE=0.5`. Zero (exact) by default, so local
/// runs on the Mac that rendered the goldens stay strict; CI on Linux passes a
/// small tolerance for anti-aliasing differences between platforms.
final double goldenTolerancePercent = double.tryParse(const String.fromEnvironment('GOLDEN_TOLERANCE')) ?? 0;

/// Installs [TolerantGoldenComparator] (when a tolerance is set), then runs
/// the package's tests. Call from `flutter_test_config.dart`.
Future<void> runWithGoldenTolerance(FutureOr<void> Function() testMain) async {
  if (goldenTolerancePercent > 0 && goldenFileComparator is LocalFileComparator) {
    final local = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = TolerantGoldenComparator(
      // basedir is the test file's folder; any file inside it works as the anchor.
      local.basedir.resolve('flutter_test_config.dart'),
      tolerancePercent: goldenTolerancePercent,
    );
  }
  await testMain();
}

/// A [LocalFileComparator] that accepts up to [tolerancePercent] % differing
/// pixels. Failures still write the diff images next to the test.
class TolerantGoldenComparator extends LocalFileComparator {
  new(super.testFile, {required this.tolerancePercent})
    : assert(tolerancePercent >= 0 && tolerancePercent < 5, 'keep golden tolerance small');

  final double tolerancePercent;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent * 100 <= tolerancePercent) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw TestFailure(error);
  }
}
