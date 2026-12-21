/// Test-only helpers. Import from `test/flutter_test_config.dart`.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Brightness;

import 'package:flutter_test/flutter_test.dart';

/// Golden tolerance in percent of differing pixels, from
/// `--dart-define=GOLDEN_TOLERANCE=0.5`. Zero (exact) by default, so local
/// runs on the Mac that rendered the goldens stay strict; CI on Linux passes a
/// small tolerance for anti-aliasing differences between platforms.
final double goldenTolerancePercent = double.tryParse(const String.fromEnvironment('GOLDEN_TOLERANCE')) ?? 0;

/// Installs [TolerantGoldenComparator] (when a tolerance is set), then runs
/// the package's tests. Call from `flutter_test_config.dart`.
Future<void> runWithGoldenTolerance(FutureOr<void> Function() testMain) async {
  if (auditShotsDir.isNotEmpty) {
    // Audit mode: every golden becomes a screenshot in [auditShotsDir], taken
    // in dark mode at 200 % text. Nothing is compared or overwritten.
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher
      ..platformBrightnessTestValue = Brightness.dark
      ..textScaleFactorTestValue = 2;
    goldenFileComparator = AuditShotComparator(Directory(auditShotsDir));
    await testMain();
    return;
  }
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

/// Folder for audit screenshots, from `--dart-define=AUDIT_SHOTS=/abs/dir`.
/// Empty (off) by default. See `tool/audit_shots.sh`.
const String auditShotsDir = String.fromEnvironment('AUDIT_SHOTS');

/// The text scale whose run captures goldens: 100 % normally, 200 % in audit
/// mode (so audit screenshots really are at 200 %). Tests that loop over
/// scales write `if (scale == goldenScale)` around `matchesGoldenFile`.
final double goldenScale = auditShotsDir.isEmpty ? 1.0 : 2.0;

/// Writes each golden image to [dir] instead of comparing it.
class AuditShotComparator extends GoldenFileComparator {
  new(this.dir);

  final Directory dir;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    await update(golden, imageBytes);
    return true;
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {
    dir.createSync(recursive: true);
    await File('${dir.path}/${golden.pathSegments.last}').writeAsBytes(imageBytes);
  }
}
