import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A month of the shop's ₹99 fee: due until Dwaartak marks it paid (or
/// waives it). The month a shop goes live is free, so it never appears.
enum FeeStatus { due, paid, waived }

@immutable
class FeeMonth {
  const new({
    required this.month,
    required this.amountPaise,
    required this.status,
    this.recordedAt,
    this.upiId,
    this.payeeName = 'Dwaartak',
  });

  /// First day of the month (IST calendar date, stored as UTC midnight).
  final DateTime month;
  final int amountPaise;
  final FeeStatus status;
  final DateTime? recordedAt;

  /// Where shops pay Dwaartak; null until Dwaartak sets it.
  final String? upiId;
  final String payeeName;

  /// NPCI UPI link for this month's fee; null when paid, waived, or there's
  /// nowhere to pay yet. [note] says which shop and month it's for.
  Uri? upiLink(String note) {
    final id = upiId;
    if (id == null || status != FeeStatus.due || amountPaise <= 0) return null;
    return Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': id,
        'pn': payeeName,
        'am': (amountPaise / 100).toStringAsFixed(2),
        'cu': 'INR',
        'tn': note,
      },
    );
  }
}

/// The owner's fee months (newest first, up to 24).
abstract interface class ShopFeesRepository {
  Future<Result<List<FeeMonth>>> months(String partnerId);
}

class SupabaseShopFeesRepository implements ShopFeesRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);

  @override
  Future<Result<List<FeeMonth>>> months(String partnerId) async {
    try {
      final rows = await _client.rpc<List<dynamic>>('my_shop_fees', params: {'p_partner': partnerId}).timeout(_timeout);
      return Ok([
        for (final raw in rows)
          if ((raw as Map).cast<String, dynamic>() case final r)
            FeeMonth(
              month: DateTime.parse('${r['month']}T00:00:00Z'),
              amountPaise: (r['amount_paise'] as num).toInt(),
              status: FeeStatus.values.byName(r['status'] as String),
              recordedAt: r['recorded_at'] == null ? null : DateTime.parse(r['recorded_at'] as String),
              upiId: r['upi_id'] as String?,
              payeeName: (r['payee_name'] as String?) ?? 'Dwaartak',
            ),
      ]);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }
}

final shopFeesRepositoryProvider = Provider<ShopFeesRepository>(
  (ref) => SupabaseShopFeesRepository(ref.watch(supabaseClientProvider)),
);
