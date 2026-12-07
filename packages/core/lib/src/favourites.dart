import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/discovery.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in customer's saved shops (`public.favourite_shops`). Private:
/// RLS shows a customer only their own saves (user, 2026-12-08).
abstract interface class FavouritesRepository {
  /// Ids of every shop the customer saved, live or not.
  Future<Result<Set<String>>> savedIds();

  /// Saved shops that are live now, newest save first, measured from
  /// [areaId]'s centre (`public.saved_shops`).
  Future<Result<List<ShopSummary>>> savedShops({required int areaId});

  /// Saving twice is not an error.
  Future<Result<void>> save(String shopId);

  /// Removing a shop that is not saved is not an error.
  Future<Result<void>> remove(String shopId);
}

class SupabaseFavouritesRepository implements FavouritesRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<Set<String>>> savedIds() => _guard(() async {
    final rows = await _client.from('favourite_shops').select('partner_id');
    return {for (final r in rows) r['partner_id'] as String};
  });

  @override
  Future<Result<List<ShopSummary>>> savedShops({required int areaId}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('saved_shops', params: {'p_area': areaId});
    return [for (final r in rows) ShopSummary.fromRow(r as Map<String, dynamic>)];
  });

  @override
  Future<Result<void>> save(String shopId) async {
    // customer_id defaults to auth.uid(). Already saved (23505) counts as done.
    final result = await _guard<void>(() async {
      await _client.from('favourite_shops').insert({'partner_id': shopId});
    });
    return result is Err<void> && result.failure is ConflictFailure ? const Ok(null) : result;
  }

  @override
  Future<Result<void>> remove(String shopId) => _guard(() async {
    await _client.from('favourite_shops').delete().eq('partner_id', shopId);
  });
}

final favouritesRepositoryProvider = Provider<FavouritesRepository>(
  (ref) => SupabaseFavouritesRepository(ref.watch(supabaseClientProvider)),
);
