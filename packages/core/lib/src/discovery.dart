import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A service category (Tailoring, Laundry, …), managed by the admin.
@immutable
class CategoryItem {
  const new({
    required this.id,
    required this.slug,
    required this.names,
    required this.iconKey,
    this.vertical = 'clothing',
  });

  final int id;
  final String slug;

  /// `clothing` or `beauty`; a shop only offers categories of its own.
  final String vertical;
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
    this.ratingAvg,
    this.ratingCount = 0,
    this.replyRatePct,
    this.replyMedianMinutes,
    this.onTimePct,
    this.womenTailorsVerified = false,
    this.homeMeasurement = false,
    this.pickup = false,
    this.express = false,
  });

  factory fromRow(Map<String, dynamic> r) => ShopSummary(
    id: r['id'] as String,
    slug: r['slug'] as String,
    name: r['shop_name'] as String,
    areaNames: (r['area_name'] as Map).map((k, v) => MapEntry(k as String, v as String)),
    distanceMetres: (r['distance_m'] as num?)?.toInt() ?? 0,
    categoryIds: [for (final c in (r['category_ids'] as List? ?? const [])) (c as num).toInt()],
    ratingAvg: (r['rating_avg'] as num?)?.toDouble(),
    ratingCount: (r['rating_count'] as num?)?.toInt() ?? 0,
    replyRatePct: (r['reply_rate_pct'] as num?)?.toInt(),
    replyMedianMinutes: (r['reply_p50_minutes'] as num?)?.toInt(),
    onTimePct: (r['on_time_pct'] as num?)?.toInt(),
    womenTailorsVerified: r['women_tailors_verified'] as bool? ?? false,
    openNow: r['open_now'] as bool? ?? false,
    acceptingRequests: r['accepting_requests'] as bool? ?? true,
    homeMeasurement: r['home_measurement'] as bool? ?? false,
    pickup: r['pickup'] as bool? ?? false,
    express: r['express'] as bool? ?? false,
  );

  final String id;
  final String slug;
  final String name;
  final Map<String, String> areaNames;

  /// From the customer's area centre.
  final int distanceMetres;
  final List<int> categoryIds;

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
  final bool homeMeasurement;
  final bool pickup;
  final bool express;

  String areaFor(String languageCode) => areaNames[languageCode] ?? areaNames['en']!;
}

/// How a shop list is ordered. [wire] is the `p_sort` value.
enum ShopSort {
  /// Open and accepting first, then distance band, reply rate, rating.
  recommended('recommended'),
  nearest('nearest'),
  rating('rating'),
  onTime('on_time'),
  reply('reply');

  new(this.wire);

  final String wire;
}

/// The filters and sort on the results screen. Category and search text
/// travel separately (they have their own controls).
@immutable
class ShopFilters {
  const new({
    this.sort = ShopSort.recommended,
    this.womenTailors = false,
    this.openNow = false,
    this.homeMeasurement = false,
    this.pickup = false,
    this.express = false,
    this.minRating,
  });

  static const none = ShopFilters();

  final ShopSort sort;
  final bool womenTailors;
  final bool openNow;
  final bool homeMeasurement;
  final bool pickup;
  final bool express;

  /// 3.5, 4.0 or 4.5; null = any.
  final double? minRating;

  /// How many filters are on (the sort does not count).
  int get count =>
      [womenTailors, openNow, homeMeasurement, pickup, express, minRating != null].where((on) => on).length;

  ShopFilters copyWith({
    ShopSort? sort,
    bool? womenTailors,
    bool? openNow,
    bool? homeMeasurement,
    bool? pickup,
    bool? express,
    double? Function()? minRating,
  }) => ShopFilters(
    sort: sort ?? this.sort,
    womenTailors: womenTailors ?? this.womenTailors,
    openNow: openNow ?? this.openNow,
    homeMeasurement: homeMeasurement ?? this.homeMeasurement,
    pickup: pickup ?? this.pickup,
    express: express ?? this.express,
    minRating: minRating == null ? this.minRating : minRating(),
  );

  /// Same filters, default sort.
  ShopFilters get cleared => ShopFilters(sort: sort);

  /// Does [s] pass these filters? (The server applies the same rules; the
  /// fake repository uses this.)
  bool matches(ShopSummary s) =>
      (!womenTailors || s.womenTailorsVerified) &&
      (!openNow || (s.openNow && s.acceptingRequests)) &&
      (!homeMeasurement || s.homeMeasurement) &&
      (!pickup || s.pickup) &&
      (!express || s.express) &&
      (minRating == null || (s.ratingAvg != null && s.ratingAvg! >= minRating!));

  Map<String, Object> toParams() => {
    if (sort != ShopSort.recommended) 'p_sort': sort.wire,
    if (womenTailors) 'p_women_tailors': true,
    if (openNow) 'p_open_now': true,
    if (homeMeasurement) 'p_home_measurement': true,
    if (pickup) 'p_pickup': true,
    if (express) 'p_express': true,
    'p_min_rating': ?minRating,
  };

  @override
  bool operator ==(Object other) =>
      other is ShopFilters &&
      other.sort == sort &&
      other.womenTailors == womenTailors &&
      other.openNow == openNow &&
      other.homeMeasurement == homeMeasurement &&
      other.pickup == pickup &&
      other.express == express &&
      other.minRating == minRating;

  @override
  int get hashCode => Object.hash(sort, womenTailors, openNow, homeMeasurement, pickup, express, minRating);
}

abstract interface class DiscoveryRepository {
  Future<Result<List<CategoryItem>>> categories();

  /// Live shops for [areaId], "recommended" order (see the SQL function).
  Future<Result<List<ShopSummary>>> shops({
    required int areaId,
    int? categoryId,
    String? query,
    ShopFilters filters = ShopFilters.none,
    int limit = 40,
  });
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
        .select('id, slug, name, icon, vertical')
        .eq('active', true)
        .order('sort', ascending: true);
    return [
      for (final r in rows)
        CategoryItem(
          id: r['id'] as int,
          slug: r['slug'] as String,
          names: (r['name'] as Map).map((k, v) => MapEntry(k as String, v as String)),
          iconKey: r['icon'] as String,
          vertical: r['vertical'] as String? ?? 'clothing',
        ),
    ];
  });

  @override
  Future<Result<List<ShopSummary>>> shops({
    required int areaId,
    int? categoryId,
    String? query,
    ShopFilters filters = ShopFilters.none,
    int limit = 40,
  }) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'discover_shops',
      params: {
        'p_area': areaId,
        'p_category': ?categoryId,
        if (query != null && query.trim().isNotEmpty) 'p_query': query.trim(),
        ...filters.toParams(),
        'p_limit': limit,
      },
    );
    return [for (final r in rows) ShopSummary.fromRow(r as Map<String, dynamic>)];
  });
}

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => SupabaseDiscoveryRepository(ref.watch(supabaseClientProvider)),
);
