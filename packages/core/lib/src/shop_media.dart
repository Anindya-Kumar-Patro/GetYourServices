import 'dart:math' show Random;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// `public.photo_kind`.
enum PhotoKind { front, inside, work }

/// `public.doc_kind` values the onboarding asks for.
enum DocKind { idProof, shopProof }

/// `public.doc_status`.
enum DocStatus { pending, approved, rejected }

/// Most work photos a shop can have (database cap).
const maxWorkPhotos = 40;

/// Work photos needed before a shop can be sent for approval.
const minWorkPhotos = 5;

/// Bucket limits (storage.buckets): photos 5 MB, documents 10 MB.
const int maxPhotoBytes = 5 * 1024 * 1024;
const int maxDocumentBytes = 10 * 1024 * 1024;

/// The partner agreement version the app shows: ₹99 a month, no commission
/// (2026-12-23; to be reviewed by a lawyer before launch). The database only
/// accepts its current version (`private.agreement_version()`).
const agreementVersion = 'v1-fee99';

/// What a file's first bytes say it is: `image/jpeg`, `image/png`,
/// `image/webp`, `application/pdf`, or null for anything else. The name a
/// picker reports isn't trusted.
String? sniffMime(Uint8List b) {
  bool at(int i, List<int> sig) {
    if (b.length < i + sig.length) return false;
    for (var k = 0; k < sig.length; k++) {
      if (b[i + k] != sig[k]) return false;
    }
    return true;
  }

  if (at(0, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (at(0, const [0x52, 0x49, 0x46, 0x46]) && at(8, const [0x57, 0x45, 0x42, 0x50])) return 'image/webp';
  if (at(0, const [0x25, 0x50, 0x44, 0x46])) return 'application/pdf';
  return null;
}

String _ext(String mime) => switch (mime) {
  'image/png' => 'png',
  'image/webp' => 'webp',
  'application/pdf' => 'pdf',
  _ => 'jpg',
};

/// A random, unguessable file name (paths in the public bucket are the only
/// thing hiding a draft shop's photos).
String _randomName() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

@immutable
class ShopPhoto {
  const new({
    required this.id,
    required this.kind,
    required this.path,
    required this.url,
    this.garmentTypeId,
    this.sort = 0,
  });

  final String id;
  final PhotoKind kind;

  /// `<partner_id>/<name>` in the work-photos bucket.
  final String path;
  final String url;
  final int? garmentTypeId;
  final int sort;
}

@immutable
class ShopDocument {
  const new({required this.id, required this.kind, required this.status, required this.uploadedAt, this.note});

  final String id;
  final DocKind kind;
  final DocStatus status;
  final DateTime uploadedAt;

  /// Admin's note when sent back.
  final String? note;
}

@immutable
class AgreementState {
  const new({required this.needed, this.feePaise = 9900, this.acceptedVersion, this.acceptedAt});

  /// The monthly fee in these terms (₹99 = 9900).
  final int feePaise;

  /// Never accepted, or the terms changed since.
  final bool needed;
  final String? acceptedVersion;
  final DateTime? acceptedAt;
}

/// The shop's photos, documents, agreement and sending for approval.
abstract interface class ShopMediaRepository {
  /// Front, inside and work photos; work photos in their order.
  Future<Result<List<ShopPhoto>>> photos(String partnerId);

  /// Uploads a JPEG/PNG/WebP. A new front or inside photo replaces the old.
  Future<Result<ShopPhoto>> addPhoto(String partnerId, PhotoKind kind, Uint8List bytes, {int sort = 0});
  Future<Result<void>> removePhoto(ShopPhoto photo);

  /// Saves the work photos' order (ids, first to last).
  Future<Result<void>> arrangeWorkPhotos(List<String> ids);
  Future<Result<void>> setPhotoGarment(String photoId, int? garmentTypeId);

  /// Newest document of each kind.
  Future<Result<List<ShopDocument>>> documents(String partnerId);

  /// A photo or PDF. A pending one of the same kind is replaced.
  Future<Result<void>> addDocument(String partnerId, DocKind kind, Uint8List bytes);

  Future<Result<AgreementState>> agreement(String partnerId);
  Future<Result<void>> acceptAgreement(String partnerId, Map<String, Object> deviceInfo);

  /// Sends the shop for approval (owner; every required item done).
  Future<Result<void>> submit(String partnerId);
}

PhotoKind _photoKind(Object? v) => switch (v) {
  'front' => PhotoKind.front,
  'inside' => PhotoKind.inside,
  _ => PhotoKind.work,
};

String _docDb(DocKind k) => k == DocKind.idProof ? 'id_proof' : 'shop_proof';

DocStatus _docStatus(Object? v) => switch (v) {
  'approved' => DocStatus.approved,
  'rejected' => DocStatus.rejected,
  _ => DocStatus.pending,
};

class SupabaseShopMediaRepository implements ShopMediaRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);

  /// Uploads get longer on slow mobile networks.
  static const _uploadTimeout = Duration(seconds: 90);
  static const _photos = 'work-photos';
  static const _docs = 'partner-docs';

  Future<Result<T>> _guard<T>(Future<T> Function() run, {Duration timeout = _timeout}) async {
    try {
      return Ok(await run().timeout(timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  ShopPhoto _photo(Map<String, dynamic> r) => ShopPhoto(
    id: r['id'] as String,
    kind: _photoKind(r['kind']),
    path: r['storage_path'] as String,
    url: _client.storage.from(_photos).getPublicUrl(r['storage_path'] as String),
    garmentTypeId: (r['garment_type_id'] as num?)?.toInt(),
    sort: (r['sort'] as num).toInt(),
  );

  @override
  Future<Result<List<ShopPhoto>>> photos(String partnerId) => _guard(() async {
    final rows = await _client
        .from('partner_photos')
        .select('id, kind, storage_path, garment_type_id, sort')
        .eq('partner_id', partnerId)
        .order('sort', ascending: true)
        .order('created_at', ascending: true);
    return [for (final r in rows) _photo(r)];
  });

  @override
  Future<Result<ShopPhoto>> addPhoto(String partnerId, PhotoKind kind, Uint8List bytes, {int sort = 0}) async {
    final mime = sniffMime(bytes);
    if (mime == null || mime == 'application/pdf') return const Err(FileRefused(FileProblem.wrongType));
    if (bytes.length > maxPhotoBytes) return const Err(FileRefused(FileProblem.tooBig));
    final path = '$partnerId/${_randomName()}.${_ext(mime)}';
    return await _guard(() async {
      await _client.storage
          .from(_photos)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime, cacheControl: '31536000'),
          );
      try {
        final old = kind == PhotoKind.work
            ? const <Map<String, dynamic>>[]
            : await _client
                  .from('partner_photos')
                  .select('id, storage_path')
                  .eq('partner_id', partnerId)
                  .eq('kind', kind.name);
        if (old.isNotEmpty) {
          await _client.from('partner_photos').delete().eq('id', old.first['id'] as String);
        }
        final row = await _client
            .from('partner_photos')
            .insert({'partner_id': partnerId, 'kind': kind.name, 'storage_path': path, 'sort': sort})
            .select('id, kind, storage_path, garment_type_id, sort')
            .single();
        if (old.isNotEmpty) {
          // The old file is no longer listed; failing to delete it only
          // leaves an unlisted file.
          await _client.storage
              .from(_photos)
              .remove([old.first['storage_path'] as String])
              .catchError((_) => <FileObject>[]);
        }
        return _photo(row);
      } on Object {
        // No row points at the file: don't leave it behind.
        await _client.storage.from(_photos).remove([path]).catchError((_) => <FileObject>[]);
        rethrow;
      }
    }, timeout: _uploadTimeout);
  }

  @override
  Future<Result<void>> removePhoto(ShopPhoto photo) async {
    switch (await _guard(() => _client.from('partner_photos').delete().eq('id', photo.id).select('id'))) {
      case Ok(value: final rows) when rows.isEmpty:
        // Row-level security skips rows silently.
        return const Err(ForbiddenFailure(debugMessage: 'photo not removed'));
      case Ok():
        // The row is gone, so the file is unlisted; a failed delete only
        // leaves an unlisted file.
        await _client.storage.from(_photos).remove([photo.path]).catchError((_) => <FileObject>[]);
        return const Ok(null);
      case Err(:final failure):
        return Err(failure);
    }
  }

  @override
  Future<Result<void>> arrangeWorkPhotos(List<String> ids) => _guard(() async {
    for (final (i, id) in ids.indexed) {
      await _client.from('partner_photos').update({'sort': i}).eq('id', id);
    }
  });

  @override
  Future<Result<void>> setPhotoGarment(String photoId, int? garmentTypeId) =>
      _guard(() => _client.from('partner_photos').update({'garment_type_id': garmentTypeId}).eq('id', photoId));

  @override
  Future<Result<List<ShopDocument>>> documents(String partnerId) => _guard(() async {
    final rows = await _client
        .from('partner_documents')
        .select('id, kind, status, review_note, created_at')
        .eq('partner_id', partnerId)
        .inFilter('kind', ['id_proof', 'shop_proof'])
        .order('created_at', ascending: false);
    final seen = <String>{};
    return [
      for (final r in rows)
        if (seen.add(r['kind'] as String))
          ShopDocument(
            id: r['id'] as String,
            kind: r['kind'] == 'id_proof' ? DocKind.idProof : DocKind.shopProof,
            status: _docStatus(r['status']),
            note: r['review_note'] as String?,
            uploadedAt: DateTime.parse(r['created_at'] as String),
          ),
    ];
  });

  @override
  Future<Result<void>> addDocument(String partnerId, DocKind kind, Uint8List bytes) async {
    final mime = sniffMime(bytes);
    if (mime == null) return const Err(FileRefused(FileProblem.wrongType));
    if (bytes.length > maxDocumentBytes) return const Err(FileRefused(FileProblem.tooBig));
    final path = '$partnerId/${_randomName()}.${_ext(mime)}';
    return await _guard(() async {
      await _client.storage.from(_docs).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
      try {
        // A pending one of the same kind is replaced (the owner picked the
        // wrong file); approved and rejected ones stay as history.
        final pending = await _client
            .from('partner_documents')
            .delete()
            .eq('partner_id', partnerId)
            .eq('kind', _docDb(kind))
            .eq('status', 'pending')
            .select('storage_path');
        await _client.from('partner_documents').insert({
          'partner_id': partnerId,
          'kind': _docDb(kind),
          'storage_path': path,
        });
        final old = [for (final r in pending) r['storage_path'] as String];
        if (old.isNotEmpty) await _client.storage.from(_docs).remove(old).catchError((_) => <FileObject>[]);
      } on Object {
        await _client.storage.from(_docs).remove([path]).catchError((_) => <FileObject>[]);
        rethrow;
      }
    }, timeout: _uploadTimeout);
  }

  @override
  Future<Result<AgreementState>> agreement(String partnerId) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('my_agreement', params: {'p_partner': partnerId});
    final r = (rows.first as Map).cast<String, dynamic>();
    return AgreementState(
      feePaise: (r['fee_paise'] as num?)?.toInt() ?? 9900,
      needed: r['needed'] as bool,
      acceptedVersion: r['accepted_version'] as String?,
      acceptedAt: r['accepted_at'] == null ? null : DateTime.parse(r['accepted_at'] as String),
    );
  });

  @override
  Future<Result<void>> acceptAgreement(String partnerId, Map<String, Object> deviceInfo) => _guard(
    () => _client.rpc<void>(
      'accept_agreement',
      params: {'p_partner': partnerId, 'p_version': agreementVersion, 'p_device_info': deviceInfo},
    ),
  );

  @override
  Future<Result<void>> submit(String partnerId) =>
      _guard(() => _client.rpc<void>('submit_shop', params: {'p_partner': partnerId}));
}

final shopMediaRepositoryProvider = Provider<ShopMediaRepository>(
  (ref) => SupabaseShopMediaRepository(ref.watch(supabaseClientProvider)),
);
