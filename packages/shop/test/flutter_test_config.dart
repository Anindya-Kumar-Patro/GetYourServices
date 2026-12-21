import 'dart:async';

import 'package:gys_test_support/gys_test_support.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) => runWithGoldenTolerance(testMain);
