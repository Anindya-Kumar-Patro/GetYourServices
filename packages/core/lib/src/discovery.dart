import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A service category (Tailoring, Laundry, …), managed by the admin.
@immutable
class CategoryItem {
  const new({required this.id, required this.slug, required this.names, required this.iconKey});

  final int id;
  final String slug;
  final Map<String, String> names;

  /// `AppIcons.forCategory` key.
  final String iconKey;

  String nameFor(String languageCode) => names[languageCode] ?? names['en']!;
}

/// One shop in the customer's list (`public.discover_shops`).
@immutable
class ShopSummary {
  const new({
    required this.id,
    required this.slug,
    required this.name,
    required this.areaNames,
    required this.distanceMetres,
    required this.categoryIds,
    required this.openNow,
    required this.acceptingRequests,
    this.fromPricePaise,
    this.ratingAvg,
    this.ratingCount = 0,
    this.replyRatePct,
    this.replyMedianMinutes,
    this.onTimePct,
    this.womenTailorsVerified = false,
  });

  factory fromRow(Map<String, dynamic> r) => ShopSummary(
    id: r['id'] as String,
    slug: r['slug'] as String,
    name: r['shop_name'] as String,
    areaNames: (r['area_name'] as Map).map((k, v) => MapEntry(k as String, v as String)),
    distanceMetres: (r['distance_m'] as num?)?.toInt() ?? 0,
    categoryIds: [for (final c in (r['category_ids'] as List? ?? const [])) (c as num).toInt()],
    fromPricePaise: (r['from_price_paise'] as num?)?.toInt(),
    ratingAvg: (r['rating_avg'] as num?)?.toDouble(),
    ratingCount: (r['rating_count'] as num?)?.toInt() ?? 0,
    replyRatePct: (r['reply_rate_pct'] as num?)?.toInt(),
    replyMedianMinutes: (r['reply_p50_minutes'] as num?)?.toInt(),
    onTimePct: (r['on_time_pct'] as num?)?.toInt(),
    womenTailorsVerified: r['women_tailors_verified'] as bool? ?? false,
    openNow: r['open_now'] as bool? ?? false,
    acceptingRequests: r['accepting_requests'] as bool? ?? true,
  );

  final String id;
  final String slug;
  final String name;
  final Map<String, String> areaNames;

  /// From the customer's area centre.
  final int distanceMetres;
  final List<int> categoryIds;

  /// Cheapest active priced service or stock item (paise).
  final int? fromPricePaise;
  final double? ratingAvg;
  final int ratingCount;

  /// Null until the shop has 5+ requests in 30 days.
  final int? replyRatePct;
  final int? replyMedianMinutes;

  /// Null until the shop has 5+ completed orders in 90 days.
  final int? onTimePct;
  final bool womenTailorsVerified;
  final bool openNow;
  final bool acceptingRequests;

  String areaFor(String languageCode) => areaNames[languageCode] ?? areaNames['en']!;
}

abstract interface class DiscoveryRepository {
  Future<Result<List<CategoryItem>>> categories();

  /// Live shops for [areaId], "recommended" order (see the SQL function).
  Future<Result<List<ShopSummary>>> shops({required int areaId, int? categoryId, String? query, int limit = 40});
}

class SupabaseDiscoveryRepository implements DiscoveryRepository {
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
  Future<Result<List<CategoryItem>>> categories() => _guard(() async {
    final rows = await _client
        .from('service_categories')
        .select('id, slug, name, icon')
        .eq('active', true)
        .order('sort');
    return [
      for (final r in rows)
        CategoryItem(
          id: r['id'] as int,
          slug: r['slug'] as String,
          names: (r['name'] as Map).map((k, v) => MapEntry(k as String, v as String)),
          iconKey: r['icon'] as String,
        ),
    ];
  });

  @override
  Future<Result<List<ShopSummary>>> shops({required int areaId, int? categoryId, String? query, int limit = 40}) =>
      _guard(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'discover_shops',
          params: {
            'p_area': areaId,
            'p_category': ?categoryId,
            if (query != null && query.trim().isNotEmpty) 'p_query': query.trim(),
            'p_limit': limit,
          },
        );
        return [for (final r in rows) ShopSummary.fromRow(r as Map<String, dynamic>)];
      });
}

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => SupabaseDiscoveryRepository(ref.watch(supabaseClientProvider)),
);
