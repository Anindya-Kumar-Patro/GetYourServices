import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// postgrest-dart's `.order(column)` sorts DESCENDING unless told otherwise,
/// which once reversed the home shortcuts and the area list on a real phone
/// (fakes hid it). Every call must say which way it sorts.
void main() {
  test('every .order() states ascending: true or false', () {
    final bare = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in RegExp(r'\.order\(([^)]*)\)').allMatches(src)) {
        if (!m.group(1)!.contains('ascending:')) bare.add('${f.path}: ${m.group(0)}');
      }
    }
    expect(bare, isEmpty);
  });
}
