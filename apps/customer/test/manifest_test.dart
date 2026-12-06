import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release manifest allows network access', () {
    // Flutter adds INTERNET only to debug/profile manifests; without it in
    // main, release builds cannot reach Supabase (sign-in fails).
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });
}
