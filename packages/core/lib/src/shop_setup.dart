import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/shop_page.dart' show OpeningHours;
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One thing a shop needs before it can be sent for approval, in the order
/// the database lists them (`public.onboarding_checklist`).
enum SetupItem {
  location,
  hours,
  services,
  frontPhoto,
  insidePhoto,
  workPhotos,
  idProof,
  shopProof,
  agreement;

  static SetupItem? tryParse(String value) => switch (value) {
    'location' => location,
    'hours' => hours,
    'services' => services,
    'front_photo' => frontPhoto,
    'inside_photo' => insidePhoto,
    'work_photos' => workPhotos,
    'id_proof' => idProof,
    'shop_proof' => shopProof,
    'agreement' => agreement,
    _ => null,
  };
}

@immutable
class SetupStep {
  const new({required this.item, required this.done, required this.required, this.have = 0, this.need = 1});

  final SetupItem item;
  final bool done;

  /// False = recommended only; does not block sending for approval.
  final bool required;

  /// Progress for counted items ("3 of 5 work photos").
  final int have;
  final int need;
}

extension SetupProgress on List<SetupStep> {
  /// Every required step is done: the owner can send the shop for approval.
  bool get readyToSubmit => every((s) => s.done || !s.required);

  int get requiredDone => where((s) => s.required && s.done).length;
  int get requiredCount => where((s) => s.required).length;
}

/// What the owner types to register a shop. [phone] is E.164 (+91…).
@immutable
class NewShop {
  const new({
    required this.name,
    required this.areaId,
    required this.address,
    required this.categoryIds,
    this.landmark,
    this.lat,
    this.lng,
    this.phone,
    this.shopKind,
    this.serves = const [],
  });

  final String name;
  final int areaId;
  final String address;
  final List<int> categoryIds;
  final String? landmark;

  /// The shop's door, from "I'm at the shop". Public (it's a business
  /// address); null = the area centre until set.
  final double? lat;
  final double? lng;
  final String? phone;

  /// `hair_salon` or `beauty_parlour`; null = a tailor or laundry (hidden
  /// in the app for now).
  final String? shopKind;

  /// `women`, `men` (both = unisex). Required for a salon.
  final List<String> serves;
}

/// How a salon takes bookings: its kind, how many customers at once, and
/// how often a start time comes up.
@immutable
class BookingSettings {
  const new({this.shopKind, this.seats = 1, this.slotStepMin = 30});

  /// `hair_salon` or `beauty_parlour` (null for tailors).
  final String? shopKind;

  /// 1–50.
  final int seats;

  /// 5–240, in 5-minute steps.
  final int slotStepMin;

  @override
  bool operator ==(Object other) =>
      other is BookingSettings &&
      other.shopKind == shopKind &&
      other.seats == seats &&
      other.slotStepMin == slotStepMin;

  @override
  int get hashCode => Object.hash(shopKind, seats, slotStepMin);
}

/// A visit the shop makes: home measurement or pickup & drop. [radiusKm]
/// is required when [enabled]; a null or zero fee means free.
@immutable
class ShopReach {
  const new({this.enabled = false, this.radiusKm, this.feePaise});

  final bool enabled;
  final int? radiusKm;
  final int? feePaise;

  @override
  bool operator ==(Object other) =>
      other is ShopReach && other.enabled == enabled && other.radiusKm == radiusKm && other.feePaise == feePaise;

  @override
  int get hashCode => Object.hash(enabled, radiusKm, feePaise);
}

/// What customers read about the shop besides its prices.
@immutable
class ShopDetails {
  const new({
    this.description,
    this.languages = const [],
    this.serves = const [],
    this.homeMeasurement = const ShopReach(),
    this.pickup = const ShopReach(),
    this.expressEnabled = false,
    this.expressSurchargePct,
    this.appDiscountPct = 0,
  });

  /// "About the shop", up to 1000 characters.
  final String? description;

  /// Language codes the shop speaks (`or`, `hi`, `en`, …).
  final List<String> languages;

  /// `women`, `men`, `kids`.
  final List<String> serves;
  final ShopReach homeMeasurement;
  final ShopReach pickup;
  final bool expressEnabled;

  /// Extra charge for an earlier ready date, 0–200 %. Required when express
  /// is on.
  final int? expressSurchargePct;

  /// Off orders booked in the app, 0–30 %. Only the owner changes it
  /// ([ShopSetupRepository.setAppDiscount]); [ShopSetupRepository.saveDetails]
  /// leaves it alone.
  final int appDiscountPct;
}

/// A closed day or stretch of leave (calendar dates, IST, both included).
@immutable
class ShopLeave {
  const new({required this.id, required this.from, required this.to, this.note});

  final int id;
  final DateTime from;
  final DateTime to;
  final String? note;

  bool overlaps(DateTime otherFrom, DateTime otherTo) => !from.isAfter(otherTo) && !to.isBefore(otherFrom);
}

/// A shop's details, weekly hours and upcoming leave, as its owner edits them.
@immutable
class ShopSettings {
  const new({
    required this.details,
    this.hours = const [],
    this.leave = const [],
    this.booking = const BookingSettings(),
  });

  final ShopDetails details;
  final BookingSettings booking;
  final List<OpeningHours> hours;

  /// Leave that hasn't ended yet, soonest first.
  final List<ShopLeave> leave;
}

/// Setting a shop up (partner app). Grows with each onboarding step.
abstract interface class ShopSetupRepository {
  /// Creates a draft shop with the caller as owner (EMP-01); returns its id.
  /// Sending the same registration again soon after returns the same shop.
  Future<Result<String>> createShop(NewShop shop);

  /// What [partnerId] still needs. Readable by anyone in the shop.
  Future<Result<List<SetupStep>>> checklist(String partnerId);

  /// Details, hours and upcoming leave of [partnerId] (owner or manager).
  Future<Result<ShopSettings>> profile(String partnerId);

  Future<Result<void>> saveDetails(String partnerId, ShopDetails details);

  /// The app-booking discount, 0–30 %. Owner only ([ForbiddenFailure] else).
  Future<Result<void>> setAppDiscount(String partnerId, int pct);

  /// Replaces the whole week. Empty = no hours set.
  Future<Result<void>> saveHours(String partnerId, List<OpeningHours> hours);

  /// From today onwards, at most 90 days, not overlapping other leave
  /// ([ConflictFailure] when it does). Returns the new leave's id.
  Future<Result<int>> addLeave(String partnerId, DateTime from, DateTime to, {String? note});

  Future<Result<void>> removeLeave(int leaveId);

  /// The shop's door, from "I'm at the shop" (a public business address).
  Future<Result<void>> saveLocation(String partnerId, double lat, double lng);

  /// A salon's kind, seats and slot interval (owner or manager).
  Future<Result<void>> saveBookingSettings(String partnerId, BookingSettings settings);
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseDate(String v) {
  final p = v.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

String _hhmm(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// Today's date in India (IST, UTC+05:30), as a UTC midnight.
DateTime todayInIndia([DateTime? now]) {
  final ist = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime.utc(ist.year, ist.month, ist.day);
}

class SupabaseShopSetupRepository implements ShopSetupRepository {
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
  Future<Result<String>> createShop(NewShop shop) => _guard(
    () => _client.rpc<String>(
      'create_shop',
      params: {
        'p_shop_name': shop.name,
        'p_area_id': shop.areaId,
        'p_address': shop.address,
        'p_category_ids': shop.categoryIds,
        'p_landmark': shop.landmark,
        'p_lat': shop.lat,
        'p_lng': shop.lng,
        'p_phone_public': shop.phone,
        if (shop.shopKind != null) 'p_shop_kind': shop.shopKind,
        if (shop.serves.isNotEmpty) 'p_serves': shop.serves,
      },
    ),
  );

  @override
  Future<Result<List<SetupStep>>> checklist(String partnerId) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('onboarding_checklist', params: {'p_partner': partnerId});
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        // Items a newer server adds are skipped until the app knows them.
        if (SetupItem.tryParse(r['item'] as String) case final item?)
          SetupStep(
            item: item,
            done: r['done'] as bool,
            required: r['required'] as bool,
            have: r['have'] as int,
            need: r['need'] as int,
          ),
    ];
  });

  static const _detailColumns =
      'description, languages, serves, home_measurement_enabled, home_measurement_radius_km, '
      'home_measurement_fee_paise, pickup_enabled, pickup_radius_km, pickup_fee_paise, express_enabled, '
      'express_surcharge_pct, app_discount_pct, shop_kind, seats, slot_step_min';

  @override
  Future<Result<ShopSettings>> profile(String partnerId) => _guard(() async {
    final row = await _client
        .from('partners')
        .select(
          '$_detailColumns, partner_hours(weekday, opens, closes), partner_holidays(id, from_date, to_date, note)',
        )
        .eq('id', partnerId)
        .gte('partner_holidays.to_date', _isoDate(todayInIndia()))
        .single();
    int? n(Object? v) => (v as num?)?.toInt();
    final hours = [
      for (final h in (row['partner_hours'] as List).cast<Map<String, dynamic>>()) OpeningHours.fromJson(h),
    ]..sort((a, b) => a.weekday != b.weekday ? a.weekday - b.weekday : a.opensMinute - b.opensMinute);
    final leave = [
      for (final h in (row['partner_holidays'] as List).cast<Map<String, dynamic>>())
        ShopLeave(
          id: n(h['id'])!,
          from: _parseDate(h['from_date'] as String),
          to: _parseDate(h['to_date'] as String),
          note: h['note'] as String?,
        ),
    ]..sort((a, b) => a.from.compareTo(b.from));
    return ShopSettings(
      details: ShopDetails(
        description: row['description'] as String?,
        languages: (row['languages'] as List).cast<String>(),
        serves: (row['serves'] as List).cast<String>(),
        homeMeasurement: ShopReach(
          enabled: row['home_measurement_enabled'] as bool,
          radiusKm: n(row['home_measurement_radius_km']),
          feePaise: n(row['home_measurement_fee_paise']),
        ),
        pickup: ShopReach(
          enabled: row['pickup_enabled'] as bool,
          radiusKm: n(row['pickup_radius_km']),
          feePaise: n(row['pickup_fee_paise']),
        ),
        expressEnabled: row['express_enabled'] as bool,
        expressSurchargePct: n(row['express_surcharge_pct']),
        appDiscountPct: n(row['app_discount_pct']) ?? 0,
      ),
      hours: hours,
      leave: leave,
      booking: BookingSettings(
        shopKind: row['shop_kind'] as String?,
        seats: n(row['seats']) ?? 1,
        slotStepMin: n(row['slot_step_min']) ?? 30,
      ),
    );
  });

  @override
  Future<Result<void>> saveDetails(String partnerId, ShopDetails d) async {
    final saved = await _guard(() {
      final about = d.description?.trim();
      return _client
          .from('partners')
          .update({
            'description': about == null || about.isEmpty ? null : about,
            'languages': d.languages,
            'serves': d.serves,
            'home_measurement_enabled': d.homeMeasurement.enabled,
            'home_measurement_radius_km': d.homeMeasurement.radiusKm,
            'home_measurement_fee_paise': d.homeMeasurement.feePaise,
            'pickup_enabled': d.pickup.enabled,
            'pickup_radius_km': d.pickup.radiusKm,
            'pickup_fee_paise': d.pickup.feePaise,
            'express_enabled': d.expressEnabled,
            'express_surcharge_pct': d.expressSurchargePct,
          })
          .eq('id', partnerId)
          .select('id');
      // Row-level security skips rows silently: nothing updated = not allowed.
    });
    // Row-level security skips rows silently: nothing updated = not allowed.
    return switch (saved) {
      Ok(value: final rows) when rows.isEmpty => const Err(ForbiddenFailure(debugMessage: 'details not updated')),
      Ok() => const Ok(null),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> setAppDiscount(String partnerId, int pct) =>
      _guard(() => _client.rpc<void>('set_app_discount', params: {'p_partner': partnerId, 'p_pct': pct}));

  @override
  Future<Result<void>> saveHours(String partnerId, List<OpeningHours> hours) => _guard(
    () => _client.rpc<int>(
      'set_shop_hours',
      params: {
        'p_partner': partnerId,
        'p_hours': [
          for (final h in hours) {'weekday': h.weekday, 'opens': _hhmm(h.opensMinute), 'closes': _hhmm(h.closesMinute)},
        ],
      },
    ),
  );

  @override
  Future<Result<int>> addLeave(String partnerId, DateTime from, DateTime to, {String? note}) async {
    try {
      return Ok(
        await _client
            .rpc<int>(
              'add_shop_holiday',
              params: {'p_partner': partnerId, 'p_from': _isoDate(from), 'p_to': _isoDate(to), 'p_note': note},
            )
            .timeout(_timeout),
      );
    } on PostgrestException catch (e) {
      // Raised by add_shop_holiday; the text is ours, not user input.
      if (e.code == 'P0001' && e.message.contains('overlap')) {
        return const Err(ConflictFailure(debugMessage: 'leave overlaps'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> saveLocation(String partnerId, double lat, double lng) async {
    final saved = await _guard(
      () => _client
          .from('partners')
          .update({'lat': double.parse(lat.toStringAsFixed(6)), 'lng': double.parse(lng.toStringAsFixed(6))})
          .eq('id', partnerId)
          .select('id'),
    );
    return switch (saved) {
      Ok(value: final rows) when rows.isEmpty => const Err(ForbiddenFailure(debugMessage: 'location not updated')),
      Ok() => const Ok(null),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> saveBookingSettings(String partnerId, BookingSettings s) async {
    final saved = await _guard(
      () => _client.rpc<void>(
        'set_booking_settings',
        params: {'p_partner': partnerId, 'p_seats': s.seats, 'p_slot_step_min': s.slotStepMin},
      ),
    );
    final kind = s.shopKind;
    if (saved is Err || kind == null) return saved;
    final rows = await _guard(
      () => _client.from('partners').update({'shop_kind': kind}).eq('id', partnerId).select('id'),
    );
    // Row-level security skips rows silently: nothing updated = not allowed.
    return switch (rows) {
      Ok(value: final r) when r.isEmpty => const Err(ForbiddenFailure(debugMessage: 'kind not updated')),
      Ok() => const Ok(null),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> removeLeave(int leaveId) => _guard(() async {
    await _client.from('partner_holidays').delete().eq('id', leaveId);
  });
}

final shopSetupRepositoryProvider = Provider<ShopSetupRepository>(
  (ref) => SupabaseShopSetupRepository(ref.watch(supabaseClientProvider)),
);
