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

/// Setting a shop up (partner app). Grows with each onboarding step.
abstract interface class ShopSetupRepository {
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
