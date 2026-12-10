import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, String> _i18n(Object? v) => (v as Map? ?? const {}).map((k, v) => MapEntry(k as String, v as String));

String _pick(Map<String, String> names, String lang) => names[lang] ?? names['en'] ?? names.values.firstOrNull ?? '';

/// A calendar date (no time, no zone) from `yyyy-mm-dd`.
DateTime? _date(Object? v) {
  if (v is! String) return null;
  final p = v.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// Opening hours for one ISO weekday (1 = Monday).
@immutable
class OpeningHours {
  const new({required this.weekday, required this.opensMinute, required this.closesMinute});

  factory fromJson(Map<String, dynamic> j) => OpeningHours(
    weekday: (j['weekday'] as num).toInt(),
    opensMinute: _min(j['opens'] as String),
    closesMinute: _min(j['closes'] as String),
  );

  static int _min(String hhmmss) {
    final p = hhmmss.split(':').map(int.parse).toList();
    return p[0] * 60 + p[1];
  }

  final int weekday;

  /// Minutes after midnight, IST.
  final int opensMinute;
  final int closesMinute;

  @override
  bool operator ==(Object other) =>
      other is OpeningHours &&
      other.weekday == weekday &&
      other.opensMinute == opensMinute &&
      other.closesMinute == closesMinute;

  @override
  int get hashCode => Object.hash(weekday, opensMinute, closesMinute);
}

@immutable
class ShopHoliday {
  const new({required this.from, required this.to, this.note});

  final DateTime from;
  final DateTime to;
  final String? note;
}

/// How a service is priced (`public.pricing_mode`).
enum PricingMode { fixed, from, perKg, perMetre, perPiece, quoteOnly }

PricingMode _mode(Object? v) => switch (v) {
  'fixed' => PricingMode.fixed,
  'from' => PricingMode.from,
  'per_kg' => PricingMode.perKg,
  'per_metre' => PricingMode.perMetre,
  'per_piece' => PricingMode.perPiece,
  _ => PricingMode.quoteOnly,
};

/// One line of the shop's price list.
@immutable
class ServiceLine {
  const new({
    required this.id,
    required this.categoryId,
    required this.names,
    required this.mode,
    required this.turnaroundDays,
    this.pricePaise,
    this.expressAllowed = false,
    this.earliestReady,
    this.flowType = 'custom_order',
  });

  final String id;
  final int categoryId;

  /// custom_order, quick_job or catalogue: how the service is booked.
  final String flowType;

  /// Booked in the app in this section: drop off or pickup, priced from the list.
  bool get isQuickJob => flowType == 'quick_job';
  final Map<String, String> names;
  final PricingMode mode;

  /// Null only for [PricingMode.quoteOnly].
  final int? pricePaise;
  final int turnaroundDays;
  final bool expressAllowed;

  /// First date with free capacity (the capacity rule); null if none in
  /// the next 180 days.
  final DateTime? earliestReady;

  String nameFor(String lang) => _pick(names, lang);
}

enum StockStatus { inStock, low, out }

/// A stock item (fabric, sarees) sold at the shop.
@immutable
class CatalogueLine {
  const new({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.pricePaise,
    required this.unit,
    required this.stock,
  });

  final String id;
  final int categoryId;
  final String name;
  final int pricePaise;

  /// metre, piece or set.
  final String unit;
  final StockStatus stock;
}

@immutable
class ReviewItem {
  const new({
    required this.id,
    required this.rating,
    required this.reviewerName,
    required this.createdAt,
    this.body,
    this.photoCount = 0,
    this.reply,
  });

  factory fromJson(Map<String, dynamic> j) => ReviewItem(
    id: j['id'] as String,
    rating: (j['rating'] as num).toInt(),
    reviewerName: j['reviewer_name'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
    body: j['body'] as String?,
    photoCount: (j['photo_count'] as num?)?.toInt() ?? (j['photos'] as List?)?.length ?? 0,
    reply: j['partner_reply'] as String?,
  );

  final String id;
  final int rating;
  final String reviewerName;
  final DateTime createdAt;
  final String? body;
  final int photoCount;
  final String? reply;
}

/// Everything the shop page shows (`public.shop_profile`).
@immutable
class ShopProfile {
  const new({
    required this.id,
    required this.name,
    required this.areaNames,
    required this.cityNames,
    required this.address,
    required this.lat,
    required this.lng,
    required this.acceptingRequests,
    this.description,
    this.landmark,
    this.phone,
    this.languages = const [],
    this.serves = const [],
    this.homeMeasurement = false,
    this.homeMeasurementFeePaise,
    this.homeMeasurementRadiusKm,
    this.pickup = false,
    this.pickupFeePaise,
    this.pickupRadiusKm,
    this.express = false,
    this.expressSurchargePct,
    this.womenTailorsVerified = false,
    this.ratingAvg,
    this.ratingCount = 0,
    this.replyRatePct,
    this.replyMedianMinutes,
    this.onTimePct,
    this.appDiscountPct = 0,
    this.categoryIds = const [],
    this.hours = const [],
    this.holidays = const [],
    this.services = const [],
    this.items = const [],
    this.ratingBars = const [0, 0, 0, 0, 0],
    this.reviews = const [],
  });

  factory fromJson(Map<String, dynamic> j) {
    int? i(String k) => (j[k] as num?)?.toInt();
    return ShopProfile(
      id: j['id'] as String,
      name: j['shop_name'] as String,
      description: j['description'] as String?,
      areaNames: _i18n(j['area_name']),
      cityNames: _i18n(j['city_name']),
      address: j['address'] as String,
      landmark: j['landmark'] as String?,
      lat: (j['lat'] as num).toDouble(),
      lng: (j['lng'] as num).toDouble(),
      phone: j['phone'] as String?,
      languages: [for (final x in j['languages'] as List? ?? const []) x as String],
      serves: [for (final x in j['serves'] as List? ?? const []) x as String],
      homeMeasurement: j['home_measurement'] as bool? ?? false,
      homeMeasurementFeePaise: i('home_measurement_fee_paise'),
      homeMeasurementRadiusKm: i('home_measurement_radius_km'),
      pickup: j['pickup'] as bool? ?? false,
      pickupFeePaise: i('pickup_fee_paise'),
      pickupRadiusKm: i('pickup_radius_km'),
      express: j['express'] as bool? ?? false,
      expressSurchargePct: i('express_surcharge_pct'),
      acceptingRequests: j['accepting_requests'] as bool? ?? true,
      womenTailorsVerified: j['women_tailors_verified'] as bool? ?? false,
      ratingAvg: (j['rating_avg'] as num?)?.toDouble(),
      ratingCount: i('rating_count') ?? 0,
      replyRatePct: i('reply_rate_pct'),
      replyMedianMinutes: i('reply_p50_minutes'),
      onTimePct: i('on_time_pct'),
      appDiscountPct: i('app_discount_pct') ?? 0,
      categoryIds: [for (final x in j['category_ids'] as List? ?? const []) (x as num).toInt()],
      hours: [for (final h in j['hours'] as List? ?? const []) OpeningHours.fromJson(h as Map<String, dynamic>)],
      holidays: [
        for (final h in (j['holidays'] as List? ?? const []).cast<Map<String, dynamic>>())
          ShopHoliday(from: _date(h['from'])!, to: _date(h['to'])!, note: h['note'] as String?),
      ],
      services: [
        for (final s in (j['services'] as List? ?? const []).cast<Map<String, dynamic>>())
          ServiceLine(
            id: s['id'] as String,
            categoryId: (s['category_id'] as num).toInt(),
            names: _i18n(s['name']),
            mode: _mode(s['pricing_mode']),
            pricePaise: (s['price_paise'] as num?)?.toInt(),
            turnaroundDays: (s['turnaround_days'] as num).toInt(),
            expressAllowed: s['express_allowed'] as bool? ?? false,
            earliestReady: _date(s['earliest_ready']),
            flowType: s['flow_type'] as String? ?? 'custom_order',
          ),
      ],
      items: [
        for (final s in (j['items'] as List? ?? const []).cast<Map<String, dynamic>>())
          CatalogueLine(
            id: s['id'] as String,
            categoryId: (s['category_id'] as num).toInt(),
            name: s['name'] as String,
            pricePaise: (s['price_paise'] as num).toInt(),
            unit: s['unit'] as String,
            stock: switch (s['stock_status']) {
              'low' => StockStatus.low,
              'out' => StockStatus.out,
              _ => StockStatus.inStock,
            },
          ),
      ],
      ratingBars: [
        for (final x in j['rating_bars'] as List? ?? const [0, 0, 0, 0, 0]) (x as num).toInt(),
      ],
      reviews: [for (final r in j['reviews'] as List? ?? const []) ReviewItem.fromJson(r as Map<String, dynamic>)],
    );
  }

  final String id;
  final String name;
  final String? description;
  final Map<String, String> areaNames;
  final Map<String, String> cityNames;
  final String address;
  final String? landmark;
  final double lat;
  final double lng;

  /// The shop's own public number (E.164), if it gave one.
  final String? phone;
  final List<String> languages;

  /// women, men, kids.
  final List<String> serves;
  final bool homeMeasurement;
  final int? homeMeasurementFeePaise;
  final int? homeMeasurementRadiusKm;
  final bool pickup;
  final int? pickupFeePaise;
  final int? pickupRadiusKm;
  final bool express;
  final int? expressSurchargePct;
  final bool acceptingRequests;
  final bool womenTailorsVerified;
  final double? ratingAvg;
  final int ratingCount;
  final int? replyRatePct;
  final int? replyMedianMinutes;
  final int? onTimePct;

  /// Off orders booked in the app, 0-30 %. The shop's prices include GST.
  final int appDiscountPct;
  final List<int> categoryIds;
  final List<OpeningHours> hours;

  /// On now or starting within 60 days.
  final List<ShopHoliday> holidays;
  final List<ServiceLine> services;
  final List<CatalogueLine> items;

  /// Visible reviews with 5, 4, 3, 2, 1 stars.
  final List<int> ratingBars;

  /// The newest three.
  final List<ReviewItem> reviews;

  /// Services a customer can book in the app now (quick jobs).
  List<ServiceLine> get bookable => [
    for (final s in services)
      if (s.isQuickJob) s,
  ];

  /// Pickup is offered and costs nothing.
  bool get freePickup => pickup && (pickupFeePaise ?? 0) == 0;

  int get visibleReviewCount => ratingBars.fold(0, (a, b) => a + b);

  String areaFor(String lang) => _pick(areaNames, lang);
  String cityFor(String lang) => _pick(cityNames, lang);
}

/// Why a customer reports a shop (user, 2026-12-07).
enum ShopReportReason {
  closedOrMoved('closed_or_moved'),
  wrongDetails('wrong_details'),
  rudeOrUnsafe('rude_or_unsafe'),
  fakeOrStolen('fake_or_stolen'),
  other('other');

  new(this.wire);

  final String wire;
}

abstract interface class ShopRepository {
  /// Null when the shop is not live (or does not exist).
  Future<Result<ShopProfile?>> profile(String shopId);

  /// Visible reviews, newest first; [before] pages back.
  Future<Result<List<ReviewItem>>> reviews(String shopId, {DateTime? before, int limit = 20});

  /// [ConflictFailure] when the customer already has an open report about
  /// this shop.
  Future<Result<void>> report(String shopId, ShopReportReason reason, {String? note});
}

class SupabaseShopRepository implements ShopRepository {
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
  Future<Result<ShopProfile?>> profile(String shopId) => _guard(() async {
    final j = await _client.rpc<Map<String, dynamic>?>('shop_profile', params: {'p_partner': shopId});
    return j == null ? null : ShopProfile.fromJson(j);
  });

  @override
  Future<Result<List<ReviewItem>>> reviews(String shopId, {DateTime? before, int limit = 20}) => _guard(() async {
    var q = _client
        .from('reviews')
        .select('id, rating, body, reviewer_name, photos, created_at, partner_reply')
        .eq('partner_id', shopId)
        .neq('status', 'hidden');
    if (before != null) q = q.lt('created_at', before.toUtc().toIso8601String());
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return [for (final r in rows) ReviewItem.fromJson(r)];
  });

  @override
  Future<Result<void>> report(String shopId, ShopReportReason reason, {String? note}) => _guard(() async {
    final n = note?.trim();
    await _client.from('shop_reports').insert({
      'partner_id': shopId,
      'reason': reason.wire,
      if (n != null && n.isNotEmpty) 'note': n,
    });
  });
}

final shopRepositoryProvider = Provider<ShopRepository>(
  (ref) => SupabaseShopRepository(ref.watch(supabaseClientProvider)),
);
