import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release manifest allows network access', () {
    // Flutter adds INTERNET only to debug/profile manifests; without it in
    // main, release builds cannot reach Supabase (sign-in fails).
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('release manifest asks for precise location (pickup spot, shop door) and nothing in the background', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.ACCESS_FINE_LOCATION'));
    expect(manifest, contains('android.permission.ACCESS_COARSE_LOCATION'));
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });
}
