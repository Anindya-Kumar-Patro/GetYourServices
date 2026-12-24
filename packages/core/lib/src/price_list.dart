import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/shop_page.dart' show PricingMode, StockStatus;
import 'package:gys_core/src/shop_setup.dart' show todayInIndia;
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, String> _i18n(Object? v) => (v as Map? ?? const {}).map((k, v) => MapEntry(k as String, v as String));

String _pick(Map<String, String> names, String lang) => names[lang] ?? names['en'] ?? names.values.firstOrNull ?? '';

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseDate(String v) {
  final p = v.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// `public.pricing_mode` values.
extension PricingModeDb on PricingMode {
  String get db => switch (this) {
    PricingMode.fixed => 'fixed',
    PricingMode.from => 'from',
    PricingMode.perKg => 'per_kg',
    PricingMode.perMetre => 'per_metre',
    PricingMode.perPiece => 'per_piece',
    PricingMode.quoteOnly => 'quote_only',
  };

  static PricingMode parse(String v) =>
      PricingMode.values.firstWhere((m) => m.db == v, orElse: () => PricingMode.quoteOnly);
}

String _stockDb(StockStatus s) => switch (s) {
  StockStatus.inStock => 'in_stock',
  StockStatus.low => 'low',
  StockStatus.out => 'out',
};

StockStatus _stock(Object? v) => switch (v) {
  'low' => StockStatus.low,
  'out' => StockStatus.out,
  _ => StockStatus.inStock,
};

/// A category the shop offers, with how its work is booked.
@immutable
class ShopCategory {
  const new({required this.id, required this.names, required this.iconKey, required this.flowTypes});

  final int id;
  final Map<String, String> names;
  final String iconKey;

  /// custom_order, quick_job, catalogue, appointment.
  final List<String> flowTypes;

  /// Salon services: booked by time slot, with a length and an audience.
  bool get isAppointment => serviceFlow == 'appointment';

  bool get sellsStock => flowTypes.contains('catalogue');
  bool get hasServices => flowTypes.any((f) => f != 'catalogue');

  /// The flow new services in this category use: the category's first
  /// non-stock flow (alterations: quick job, drop off and collect).
  String get serviceFlow => flowTypes.firstWhere((f) => f != 'catalogue', orElse: () => 'custom_order');

  String nameFor(String lang) => _pick(names, lang);
}

/// A garment or job from the admin list (Blouse, Kurta, Wash & iron…), or
/// a salon menu template (Female haircut, 45 min, women).
@immutable
class GarmentOption {
  const new({
    required this.id,
    required this.categoryId,
    required this.names,
    this.defaultDurationMin,
    this.defaultAudience,
  });

  final int id;
  final int categoryId;
  final Map<String, String> names;

  /// Salon templates: the suggested length and audience.
  final int? defaultDurationMin;
  final String? defaultAudience;

  String nameFor(String lang) => _pick(names, lang);
}

/// What the owner types for a service.
@immutable
class ServiceDraft {
  const new({
    required this.categoryId,
    required this.mode,
    required this.turnaroundDays,
    required this.dailyCapacity,
    this.garmentTypeId,
    this.customName,
    this.pricePaise,
    this.expressAllowed = false,
    this.description,
    this.durationMin,
    this.audience,
  });

  final int categoryId;

  /// From the admin list; null = only [customName].
  final int? garmentTypeId;

  /// The shop's own wording; shown instead of the garment name when set.
  final String? customName;
  final PricingMode mode;

  /// Null only for [PricingMode.quoteOnly].
  final int? pricePaise;

  /// 0 = ready the same day.
  final int turnaroundDays;

  /// How many of these the shop takes a day.
  final int dailyCapacity;
  final bool expressAllowed;

  /// What's included, up to 500 characters (salon services).
  final String? description;

  /// Salon services: how long it takes, in minutes.
  final int? durationMin;

  /// Salon services: `women`, `men` or `unisex`.
  final String? audience;
}

/// One line of the shop's own price list (hidden ones included).
@immutable
class ShopService {
  const new({
    required this.id,
    required this.draft,
    required this.active,
    required this.version,
    this.garmentNames = const {},
  });

  final String id;
  final ServiceDraft draft;
  final Map<String, String> garmentNames;

  /// False = hidden from customers (services are never deleted).
  final bool active;

  /// Goes up with each price change; orders keep the version they used.
  final int version;

  String nameFor(String lang) => draft.customName ?? _pick(garmentNames, lang);
}

/// A stock item (fabric, sarees) sold at the shop.
@immutable
class StockDraft {
  const new({
    required this.categoryId,
    required this.name,
    required this.pricePaise,
    required this.unit,
    this.stock = StockStatus.inStock,
  });

  final int categoryId;
  final String name;
  final int pricePaise;

  /// metre, piece or set.
  final String unit;
  final StockStatus stock;
}

@immutable
class StockLine {
  const new({required this.id, required this.draft, required this.active});

  final String id;
  final StockDraft draft;
  final bool active;
}

/// One day with a different capacity for a service (festival rush, leave).
@immutable
class CapacityDay {
  const new({required this.id, required this.day, required this.capacity});

  final int id;
  final DateTime day;

  /// 0 = not taking this service that day.
  final int capacity;
}

@immutable
class PriceList {
  const new({
    this.categories = const [],
    this.garments = const [],
    this.services = const [],
    this.stock = const [],
    this.expressEnabled = false,
  });

  final List<ShopCategory> categories;
  final List<GarmentOption> garments;
  final List<ShopService> services;
  final List<StockLine> stock;

  /// The shop's express setting (Shop details): services may allow express
  /// only when it's on.
  final bool expressEnabled;
}

/// The shop's price list, as its owner or a manager edits it.
abstract interface class PriceListRepository {
  Future<Result<PriceList>> load(String partnerId);

  /// Returns the new service's id.
  Future<Result<String>> addService(String partnerId, ServiceDraft draft);

  /// A price change makes a new version; orders keep their price.
  Future<Result<void>> updateService(String serviceId, ServiceDraft draft);

  Future<Result<void>> setServiceActive(String serviceId, {required bool active});

  Future<Result<String>> addStock(String partnerId, StockDraft draft);
  Future<Result<void>> updateStock(String itemId, StockDraft draft);
  Future<Result<void>> setStockActive(String itemId, {required bool active});

  /// Upcoming one-day capacities of a service, soonest first.
  Future<Result<List<CapacityDay>>> capacityDays(String serviceId);

  /// Sets (or replaces) [day]'s capacity for the service.
  Future<Result<void>> setCapacityDay(String partnerId, String serviceId, DateTime day, int capacity);
  Future<Result<void>> removeCapacityDay(int id);
}

class SupabasePriceListRepository implements PriceListRepository {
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

  /// Row-level security skips rows silently: nothing changed = not allowed.
  Future<Result<void>> _changed(Future<List<Map<String, dynamic>>> Function() run) async => switch (await _guard(run)) {
    Ok(value: final rows) when rows.isEmpty => const Err(ForbiddenFailure(debugMessage: 'no row changed')),
    Ok() => const Ok(null),
    Err(:final failure) => Err(failure),
  };

  static Map<String, dynamic> _serviceRow(ServiceDraft d) {
    final name = d.customName?.trim();
    final about = d.description?.trim();
    return {
      'description': about == null || about.isEmpty ? null : about,
      'duration_min': d.durationMin,
      'audience': d.audience,
      'garment_type_id': d.garmentTypeId,
      'custom_name': name == null || name.isEmpty ? null : name,
      'pricing_mode': d.mode.db,
      'price_paise': d.mode == PricingMode.quoteOnly ? null : d.pricePaise,
      'turnaround_days': d.turnaroundDays,
      'daily_capacity': d.dailyCapacity,
      'express_allowed': d.expressAllowed,
    };
  }

  static Map<String, dynamic> _stockRow(StockDraft d) => {
    'name': d.name.trim(),
    'price_paise': d.pricePaise,
    'unit': d.unit,
    'stock_status': _stockDb(d.stock),
  };

  @override
  Future<Result<PriceList>> load(String partnerId) => _guard(() async {
    final shop = await _client
        .from('partners')
        .select('express_enabled, partner_categories(service_categories(id, name, flow_types, icon, sort, active))')
        .eq('id', partnerId)
        .single();
    final cats = [
      for (final pc in (shop['partner_categories'] as List).cast<Map<String, dynamic>>())
        if (pc['service_categories'] case final Map<String, dynamic> c when c['active'] == true) c,
    ]..sort((a, b) => (a['sort'] as num).compareTo(b['sort'] as num));
    final categories = [
      for (final c in cats)
        ShopCategory(
          id: (c['id'] as num).toInt(),
          names: _i18n(c['name']),
          iconKey: c['icon'] as String,
          flowTypes: (c['flow_types'] as List).cast<String>(),
        ),
    ];
    final ids = [for (final c in categories) c.id];
    final results = await Future.wait([
      if (ids.isEmpty)
        Future.value(<Map<String, dynamic>>[])
      else
        _client
            .from('garment_types')
            .select('id, category_id, name, default_duration_min, default_audience')
            .inFilter('category_id', ids)
            .eq('active', true)
            .order('sort', ascending: true),
      _client
          .from('services')
          .select(
            'id, category_id, garment_type_id, custom_name, pricing_mode, price_paise, turnaround_days, '
            'daily_capacity, express_allowed, active, version, description, duration_min, audience, garment_types(name)',
          )
          .eq('partner_id', partnerId)
          .order('created_at', ascending: true),
      _client
          .from('catalogue_items')
          .select('id, category_id, name, price_paise, unit, stock_status, active')
          .eq('partner_id', partnerId)
          .order('created_at', ascending: true),
    ]);
    int n(Object? v) => (v! as num).toInt();
    return PriceList(
      expressEnabled: shop['express_enabled'] as bool,
      categories: categories,
      garments: [
        for (final g in results[0])
          GarmentOption(
            id: n(g['id']),
            categoryId: n(g['category_id']),
            names: _i18n(g['name']),
            defaultDurationMin: (g['default_duration_min'] as num?)?.toInt(),
            defaultAudience: g['default_audience'] as String?,
          ),
      ],
      services: [
        for (final s in results[1])
          ShopService(
            id: s['id'] as String,
            active: s['active'] as bool,
            version: n(s['version']),
            garmentNames: _i18n((s['garment_types'] as Map?)?['name']),
            draft: ServiceDraft(
              categoryId: n(s['category_id']),
              garmentTypeId: (s['garment_type_id'] as num?)?.toInt(),
              customName: s['custom_name'] as String?,
              mode: PricingModeDb.parse(s['pricing_mode'] as String),
              pricePaise: (s['price_paise'] as num?)?.toInt(),
              turnaroundDays: n(s['turnaround_days']),
              dailyCapacity: n(s['daily_capacity']),
              expressAllowed: s['express_allowed'] as bool,
              description: s['description'] as String?,
              durationMin: (s['duration_min'] as num?)?.toInt(),
              audience: s['audience'] as String?,
            ),
          ),
      ],
      stock: [
        for (final i in results[2])
          StockLine(
            id: i['id'] as String,
            active: i['active'] as bool,
            draft: StockDraft(
              categoryId: n(i['category_id']),
              name: i['name'] as String,
              pricePaise: n(i['price_paise']),
              unit: i['unit'] as String,
              stock: _stock(i['stock_status']),
            ),
          ),
      ],
    );
  });

  @override
  Future<Result<String>> addService(String partnerId, ServiceDraft draft) => _guard(() async {
    final flow = await _client.from('service_categories').select('flow_types').eq('id', draft.categoryId).single();
    final category = ShopCategory(
      id: draft.categoryId,
      names: const {},
      iconKey: '',
      flowTypes: (flow['flow_types'] as List).cast<String>(),
    );
    final row = await _client
        .from('services')
        .insert({
          'partner_id': partnerId,
          'category_id': draft.categoryId,
          'flow_type': category.serviceFlow,
          ..._serviceRow(draft),
        })
        .select('id')
        .single();
    return row['id'] as String;
  });

  @override
  Future<Result<void>> updateService(String serviceId, ServiceDraft draft) =>
      _changed(() => _client.from('services').update(_serviceRow(draft)).eq('id', serviceId).select('id'));

  @override
  Future<Result<void>> setServiceActive(String serviceId, {required bool active}) =>
      _changed(() => _client.from('services').update({'active': active}).eq('id', serviceId).select('id'));

  @override
  Future<Result<String>> addStock(String partnerId, StockDraft draft) => _guard(() async {
    final row = await _client
        .from('catalogue_items')
        .insert({'partner_id': partnerId, 'category_id': draft.categoryId, ..._stockRow(draft)})
        .select('id')
        .single();
    return row['id'] as String;
  });

  @override
  Future<Result<void>> updateStock(String itemId, StockDraft draft) =>
      _changed(() => _client.from('catalogue_items').update(_stockRow(draft)).eq('id', itemId).select('id'));

  @override
  Future<Result<void>> setStockActive(String itemId, {required bool active}) =>
      _changed(() => _client.from('catalogue_items').update({'active': active}).eq('id', itemId).select('id'));

  @override
  Future<Result<List<CapacityDay>>> capacityDays(String serviceId) => _guard(() async {
    final rows = await _client
        .from('capacity_overrides')
        .select('id, day, capacity')
        .eq('service_id', serviceId)
        .gte('day', _isoDate(todayInIndia()))
        .order('day', ascending: true);
    return [
      for (final r in rows)
        CapacityDay(
          id: (r['id'] as num).toInt(),
          day: _parseDate(r['day'] as String),
          capacity: (r['capacity'] as num).toInt(),
        ),
    ];
  });

  @override
  Future<Result<void>> setCapacityDay(String partnerId, String serviceId, DateTime day, int capacity) => _guard(
    () => _client.from('capacity_overrides').upsert({
      'partner_id': partnerId,
      'service_id': serviceId,
      'day': _isoDate(day),
      'capacity': capacity,
    }, onConflict: 'partner_id,day,service_id'),
  );

  @override
  Future<Result<void>> removeCapacityDay(int id) =>
      _guard(() => _client.from('capacity_overrides').delete().eq('id', id));
}

final priceListRepositoryProvider = Provider<PriceListRepository>(
  (ref) => SupabasePriceListRepository(ref.watch(supabaseClientProvider)),
);
