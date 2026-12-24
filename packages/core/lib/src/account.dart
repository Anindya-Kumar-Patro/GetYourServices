import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Which app is running: decides the consent source and whether the person
/// must belong to a shop.
enum AppRole { customer, partner }

/// The signed-in person's own profile (`public.profiles` + deletion state).
@immutable
class Profile {
  const new({
    required this.id,
    this.displayName,
    this.phone,
    this.languageCode,
    this.areaId,
    this.onboarded = false,
    this.deletionScheduled = false,
  });

  final String id;
  final String? displayName;

  /// Verified mobile in E.164. PII: never log it.
  final String? phone;
  final String? languageCode;
  final int? areaId;

  /// Finished first-time setup (name + area).
  final bool onboarded;

  /// Asked to delete the account; it goes after a 24-hour grace period.
  final bool deletionScheduled;
}

/// A locality, with its name in every language we have.
@immutable
class AreaItem {
  const new({required this.id, required this.slug, required this.names, this.lat, this.lng, this.cityNames = const {}});

  final int id;
  final String slug;

  /// Approximate centre point (for "use my location" and distances).
  final double? lat;
  final double? lng;

  /// The city's name in every language, e.g. {"en": "Bhubaneswar", ...}.
  final Map<String, String> cityNames;

  String? cityFor(String languageCode) => cityNames[languageCode] ?? cityNames['en'];

  /// {"en": "Patia", "or": "ପଟିଆ", ...}. English is always present.
  final Map<String, String> names;

  /// The name in [languageCode], falling back to English.
  String nameFor(String languageCode) => names[languageCode] ?? names['en']!;
}

/// Where a shop is in its life: set up (draft), with admin (submitted /
/// under review), live, sent back (rejected), paused by admin (suspended).
enum ShopStatus {
  draft,
  submitted,
  underReview,
  live,
  rejected,
  suspended;

  static ShopStatus parse(String value) => switch (value) {
    'draft' => draft,
    'submitted' => submitted,
    'under_review' => underReview,
    'live' => live,
    'rejected' => rejected,
    'suspended' => suspended,
    _ => throw FormatException('unknown shop status', value),
  };

  /// Admin is looking at it; the shop waits.
  bool get inReview => this == submitted || this == underReview;

  /// The owner can still change what they send for review.
  bool get settingUp => this == draft || this == rejected;
}

/// A shop the person works at (partner app).
@immutable
class ShopMembership {
  const new({
    required this.partnerId,
    required this.shopName,
    required this.role,
    required this.employeeCode,
    this.status = ShopStatus.live,
    this.statusReason,
    this.canEditPrices = false,
    this.memberId,
    this.shopCode,
    this.vertical = 'clothing',
    this.shopKind,
  });

  final String partnerId;
  final String shopName;

  /// owner, manager, staff or runner.
  final String role;
  final String employeeCode;
  final ShopStatus status;

  /// Admin's reason for the last status change (rejected, suspended).
  final String? statusReason;

  /// The owner's switch for a manager ("may change prices").
  final bool canEditPrices;

  /// This person's row in the shop (their ID upload goes under it).
  final String? memberId;

  /// The shop's 6-character code, for password sign-in.
  final String? shopCode;

  /// `clothing` (tailors, laundries) or `beauty` (salons, parlours).
  final String vertical;

  /// Beauty shops: `hair_salon` or `beauty_parlour`.
  final String? shopKind;

  /// Booked by time slot (seats, durations) instead of requests.
  bool get isSalon => vertical == 'beauty';

  bool get isOwner => role == 'owner';

  /// Same rule as the database (`has_shop_permission`, edit_prices).
  bool get mayEditPrices => role == 'owner' || (role == 'manager' && canEditPrices);

  /// Hours, leave and one-day capacity (edit_hours).
  bool get mayEditHours => role == 'owner' || role == 'manager';
}

/// Account data for the signed-in person. Every method returns a [Result];
/// none throws.
abstract interface class AccountRepository {
  Future<Result<Profile>> fetchProfile();

  /// Active areas of the launch city, in the city's sort order.
  Future<Result<List<AreaItem>>> areas();

  /// First-time setup: records the consents (terms, privacy, WhatsApp
  /// updates), then saves name, area and language.
  Future<Result<void>> completeSetup({
    required String name,
    required int areaId,
    required String languageCode,
    required bool whatsappUpdates,
    required AppRole role,
  });

  /// The customer's chosen area (home location line).
  Future<Result<void>> saveArea(int areaId);
  Future<Result<void>> saveLanguage(String languageCode);

  /// Returns when deletion will happen, or a [DeletionBlockedFailure].
  Future<Result<DateTime>> requestDeletion();
  Future<Result<void>> cancelDeletion();

  Future<Result<List<ShopMembership>>> memberships();

  /// Joins a shop with an invite code; returns the shop id.
  Future<Result<String>> acceptInvite(String code);
}

/// Version of the terms / privacy text the person agreed to.
const policyVersion = '2026-12';

class SupabaseAccountRepository implements AccountRepository {
  const new(this._client, {this.timeout = const Duration(seconds: 10)});

  final SupabaseClient _client;
  final Duration timeout;

  String get _uid => _client.auth.currentUser!.id;

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body().timeout(timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<Profile>> fetchProfile() => _guard(() async {
    final row = await _client
        .from('profiles')
        .select('id, display_name, phone, language, area_id, onboarded_at')
        .eq('id', _uid)
        .single();
    final pending = await _client.from('account_deletions').select('user_id').eq('user_id', _uid).maybeSingle();
    return Profile(
      id: row['id'] as String,
      displayName: row['display_name'] as String?,
      phone: row['phone'] as String?,
      languageCode: row['language'] as String?,
      areaId: row['area_id'] as int?,
      onboarded: row['onboarded_at'] != null,
      deletionScheduled: pending != null,
    );
  });

  @override
  Future<Result<List<AreaItem>>> areas() => _guard(() async {
    final rows = await _client
        .from('areas')
        .select('id, slug, name, sort, lat, lng, cities(name)')
        .eq('active', true)
        .order('sort', ascending: true);
    return [
      for (final r in rows)
        AreaItem(
          id: r['id'] as int,
          slug: r['slug'] as String,
          names: (r['name'] as Map).map((k, v) => MapEntry(k as String, v as String)),
          lat: (r['lat'] as num?)?.toDouble(),
          lng: (r['lng'] as num?)?.toDouble(),
          cityNames: ((r['cities'] as Map?)?['name'] as Map? ?? const {}).map(
            (k, v) => MapEntry(k as String, v as String),
          ),
        ),
    ];
  });

  @override
  Future<Result<void>> completeSetup({
    required String name,
    required int areaId,
    required String languageCode,
    required bool whatsappUpdates,
    required AppRole role,
  }) => _guard(() async {
    final source = role == AppRole.customer ? 'customer_app' : 'partner_app';
    Map<String, Object> consent(String purpose, bool granted) => {
      'user_id': _uid,
      'purpose': purpose,
      'granted': granted,
      'policy_version': policyVersion,
      'source': source,
    };
    await _client.from('consents').insert([
      consent('terms', true),
      consent('privacy_policy', true),
      consent('whatsapp_updates', whatsappUpdates),
    ]);
    await _client
        .from('profiles')
        .update({
          'display_name': name.trim(),
          'area_id': areaId,
          'language': languageCode,
          'onboarded_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', _uid);
  });

  @override
  Future<Result<void>> saveArea(int areaId) =>
      _guard(() => _client.from('profiles').update({'area_id': areaId}).eq('id', _uid));

  @override
  Future<Result<void>> saveLanguage(String languageCode) =>
      _guard(() => _client.from('profiles').update({'language': languageCode}).eq('id', _uid));

  @override
  Future<Result<DateTime>> requestDeletion() async {
    try {
      final when = await _client.rpc<String>('request_account_deletion').timeout(timeout);
      return Ok(DateTime.parse(when));
    } on PostgrestException catch (e) {
      if (e.code == 'P0001') {
        final block = e.message.contains('orders in progress')
            ? DeletionBlock.openOrders
            : e.message.contains('own a shop')
            ? DeletionBlock.ownsShop
            : DeletionBlock.other;
        return Err(DeletionBlockedFailure(block));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> cancelDeletion() => _guard(() => _client.rpc<void>('cancel_account_deletion'));

  @override
  Future<Result<List<ShopMembership>>> memberships() => _guard(() async {
    // Oldest membership first; closed shops and paused people are left out.
    final rows = await _client.rpc<List<dynamic>>('my_shops');
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        ShopMembership(
          partnerId: r['partner_id'] as String,
          shopName: r['shop_name'] as String,
          role: r['role'] as String,
          employeeCode: r['employee_code'] as String,
          status: ShopStatus.parse(r['status'] as String),
          statusReason: r['status_reason'] as String?,
          canEditPrices: r['can_edit_prices'] as bool? ?? false,
          memberId: r['member_id'] as String?,
          shopCode: r['shop_code'] as String?,
          vertical: r['vertical'] as String? ?? 'clothing',
          shopKind: r['shop_kind'] as String?,
        ),
    ];
  });

  @override
  Future<Result<String>> acceptInvite(String code) async {
    try {
      return Ok(await _client.rpc<String>('accept_invite', params: {'p_code': code.trim()}).timeout(timeout));
    } on PostgrestException catch (e) {
      if (e.code == 'P0001') return const Err(ValidationFailure(field: 'invite_code'));
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => SupabaseAccountRepository(ref.watch(supabaseClientProvider)),
);
