import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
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
}

/// Setting a shop up (partner app). Grows with each onboarding step.
abstract interface class ShopSetupRepository {
  /// Creates a draft shop with the caller as owner (EMP-01); returns its id.
  /// Sending the same registration again soon after returns the same shop.
  Future<Result<String>> createShop(NewShop shop);

  /// What [partnerId] still needs. Readable by anyone in the shop.
  Future<Result<List<SetupStep>>> checklist(String partnerId);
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
}

final shopSetupRepositoryProvider = Provider<ShopSetupRepository>(
  (ref) => SupabaseShopSetupRepository(ref.watch(supabaseClientProvider)),
);
