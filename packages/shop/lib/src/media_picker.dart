import 'dart:typed_data' show Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show maxDocumentBytes;
import 'package:image_picker/image_picker.dart';

/// A picked file, or why it couldn't be read.
sealed class Picked {
  const new();
}

final class PickedBytes extends Picked {
  const new(this.bytes);

  final Uint8List bytes;
}

/// Bigger than the bucket allows; not read into memory.
final class PickedTooBig extends Picked {
  const new();
}

/// Camera and gallery for photos, files for documents. Works on phones and
/// in the browser (image_picker resizes there with a canvas). Tests replace
/// it.
abstract interface class MediaPicker {
  /// Shop and work photos, resized to at most 1600 px and re-encoded, so a
  /// 12 MP phone photo uploads at a few hundred KB. Empty when cancelled.
  Future<List<Uint8List>> photos({required bool camera, int limit = 1});

  /// A document: a camera photo (kept larger so text stays readable) or a
  /// photo / PDF file. Null when cancelled.
  Future<Picked?> document({required bool camera});
}

class DeviceMediaPicker implements MediaPicker {
  const new();

  static final _images = ImagePicker();

  @override
  Future<List<Uint8List>> photos({required bool camera, int limit = 1}) async {
    const max = 1600.0;
    const quality = 82;
    if (camera) {
      final f = await _images.pickImage(
        source: ImageSource.camera,
        maxWidth: max,
        maxHeight: max,
        imageQuality: quality,
      );
      return f == null ? const [] : [await f.readAsBytes()];
    }
    final files = limit <= 1
        ? [?await _images.pickImage(source: ImageSource.gallery, maxWidth: max, maxHeight: max, imageQuality: quality)]
        : await _images.pickMultiImage(maxWidth: max, maxHeight: max, imageQuality: quality, limit: limit);
    return [for (final f in files) await f.readAsBytes()];
  }

  @override
  Future<Picked?> document({required bool camera}) async {
    if (camera) {
      final f = await _images.pickImage(source: ImageSource.camera, maxWidth: 2400, maxHeight: 2400, imageQuality: 85);
      return f == null ? null : PickedBytes(await f.readAsBytes());
    }
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (files.isEmpty) return null;
    final file = files.first;
    if ((await file.length() ?? 0) > maxDocumentBytes) return const PickedTooBig();
    return PickedBytes(await file.readAsBytes());
  }
}

final mediaPickerProvider = Provider<MediaPicker>((ref) => const DeviceMediaPicker());
