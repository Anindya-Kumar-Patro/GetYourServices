import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Home, Office, or a name of the customer's own.
enum AddressKind {
  home('home'),
  office('office'),
  other('other');

  new(this.wire);

  final String wire;

  static AddressKind parse(Object? v) => values.firstWhere((k) => k.wire == v, orElse: () => other);
}

/// A place the customer saved for pickups. PII: only the customer reads it.
@immutable
class SavedAddress {
  const new({required this.id, required this.kind, required this.address, this.name, this.lat, this.lng});

  factory fromJson(Map<String, dynamic> j) => SavedAddress(
    id: j['id'] as String,
    kind: AddressKind.parse(j['kind']),
    name: j['name'] as String?,
    address: j['address'] as String,
    lat: (j['lat'] as num?)?.toDouble(),
    lng: (j['lng'] as num?)?.toDouble(),
  );

  final String id;
  final AddressKind kind;

  /// The customer's own name for an [AddressKind.other] place.
  final String? name;
  final String address;

  /// The exact spot from "Use my current location" (PII: never logged).
  final double? lat;
  final double? lng;

  bool get hasSpot => lat != null && lng != null;
}

/// At most this many saved addresses (the database refuses more).
const maxSavedAddresses = 10;

abstract interface class AddressRepository {
  /// Oldest first.
  Future<Result<List<SavedAddress>>> list();

  /// [ConflictFailure] when the customer already has [maxSavedAddresses].
  /// [lat] / [lng]: the exact spot, both or neither.
  Future<Result<SavedAddress>> add({
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  });

  Future<Result<void>> update(
    String id, {
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  });

  Future<Result<void>> delete(String id);
}

class SupabaseAddressRepository implements AddressRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);
  static const _columns = 'id, kind, name, address, lat, lng';

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on PostgrestException catch (e) {
      if (e.code == 'P0001' && e.message.contains('up to 10')) {
        return const Err(ConflictFailure(debugMessage: 'address limit'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  static Map<String, Object?> _row(AddressKind kind, String address, String? name, double? lat, double? lng) {
    final n = name?.trim();
    final spot = lat != null && lng != null;
    return {
      'kind': kind.wire,
      'name': kind == AddressKind.other && n != null && n.isNotEmpty ? n : null,
      'address': address.trim(),
      'lat': spot ? lat : null,
      'lng': spot ? lng : null,
    };
  }

  @override
  Future<Result<List<SavedAddress>>> list() => _guard(() async {
    final rows = await _client.from('customer_addresses').select(_columns).order('created_at', ascending: true);
    return [for (final r in rows) SavedAddress.fromJson(r)];
  });

  @override
  Future<Result<SavedAddress>> add({
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  }) => _guard(
    () async => SavedAddress.fromJson(
      await _client.from('customer_addresses').insert(_row(kind, address, name, lat, lng)).select(_columns).single(),
    ),
  );

  @override
  Future<Result<void>> update(
    String id, {
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  }) async {
    final r = await _guard(
      () => _client.from('customer_addresses').update(_row(kind, address, name, lat, lng)).eq('id', id).select('id'),
    );
    return switch (r) {
      Ok(value: final rows) when rows.isEmpty => const Err(NotFoundFailure()),
      Ok() => const Ok(null),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> delete(String id) => _guard(() => _client.from('customer_addresses').delete().eq('id', id));
}

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(ref.watch(supabaseClientProvider)),
);
