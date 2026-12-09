import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';

Uint8List _b(List<int> head) => Uint8List.fromList([...head, ...List.filled(16, 0)]);

void main() {
  test('file type comes from the bytes, not the name', () {
    expect(sniffMime(_b([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(sniffMime(_b([0x89, 0x50, 0x4E, 0x47])), 'image/png');
    expect(sniffMime(_b([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50])), 'image/webp');
    expect(sniffMime(_b([0x25, 0x50, 0x44, 0x46])), 'application/pdf');
    expect(sniffMime(_b([0x50, 0x4B, 0x03, 0x04])), isNull); // a zip / docx
    expect(sniffMime(Uint8List(2)), isNull);
  });
}
