import 'dart:math' show Random;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/shop_media.dart' show maxDocumentBytes, sniffMime;
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// `public.member_status`.
enum MemberStatus { active, paused, removed }

MemberStatus _status(Object? v) => switch (v) {
  'paused' => MemberStatus.paused,
  'removed' => MemberStatus.removed,
  _ => MemberStatus.active,
};

/// The owner's switches for one person.
@immutable
class StaffPermissions {
  const new({this.editPrices = false, this.sendQuotes = false, this.seeCustomerPhone = false});

  /// Managers only.
  final bool editPrices;
  final bool sendQuotes;
  final bool seeCustomerPhone;
}

/// One person on the owner's staff list. No phone numbers.
@immutable
class StaffMember {
  const new({
    required this.memberId,
    required this.employeeCode,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.name,
    this.permissions = const StaffPermissions(),
    this.hasPassword = false,
    this.idLast4,
    this.idUploadedAt,
  });

  final String memberId;
  final String? name;
  final String employeeCode;

  /// owner, manager, staff or runner.
  final String role;
  final MemberStatus status;
  final StaffPermissions permissions;
  final DateTime joinedAt;

  /// Can sign in with shop code + EMP ID + password.
  final bool hasPassword;

  /// Last 4 digits of the masked Aadhaar on file, if any.
  final String? idLast4;
  final DateTime? idUploadedAt;
}

/// An invite not yet used.
@immutable
class StaffInvite {
  const new({required this.id, required this.role, required this.phoneLast4, required this.expiresAt, this.name});

  final String id;
  final String? name;
  final String role;
  final String phoneLast4;
  final DateTime expiresAt;
}

/// The signed-in employee's own ID record.
@immutable
class MyEmployeeId {
  const new({required this.last4, required this.uploadedAt});

  final String last4;
  final DateTime uploadedAt;
}

/// Staff management (owner) and an employee's own ID.
abstract interface class StaffRepository {
  Future<Result<List<StaffMember>>> staff(String partnerId);
  Future<Result<List<StaffInvite>>> invites(String partnerId);

  /// Returns the one-time invite code to give the person. [phone] is E.164.
  /// [ConflictFailure] when the number already works at the shop.
  Future<Result<String>> invite(
    String partnerId, {
    required String name,
    required String phone,
    required String role,
    required StaffPermissions permissions,
  });
  Future<Result<void>> revokeInvite(String inviteId);

  /// Role, status (pause, resume, remove) and switches.
  Future<Result<void>> updateMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
  });
  Future<Result<void>> rename(String memberId, String name);

  /// Uploads a masked Aadhaar (photo or PDF) for [memberId] with its last 4
  /// digits. The employee agreed to share it ([consent] must be true).
  Future<Result<void>> saveEmployeeId(
    String partnerId,
    String memberId,
    Uint8List bytes, {
    required String last4,
    required bool consent,
  });
  Future<Result<void>> removeEmployeeId(String memberId);

  /// The signed-in employee's own record, or null.
  Future<Result<MyEmployeeId?>> myEmployeeId(String memberId);
}

String _randomName() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

class SupabaseStaffRepository implements StaffRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);
  static const _docs = 'partner-docs';

  Future<Result<T>> _guard<T>(Future<T> Function() run, {Duration timeout = _timeout}) async {
    try {
      return Ok(await run().timeout(timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<List<StaffMember>>> staff(String partnerId) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('shop_staff', params: {'p_partner': partnerId});
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        StaffMember(
          memberId: r['member_id'] as String,
          name: r['display_name'] as String?,
          employeeCode: r['employee_code'] as String,
          role: r['role'] as String,
          status: _status(r['status']),
          joinedAt: DateTime.parse(r['joined_at'] as String),
          permissions: StaffPermissions(
            editPrices: r['can_edit_prices'] as bool,
            sendQuotes: r['can_send_quotes'] as bool,
            seeCustomerPhone: r['can_see_customer_phone'] as bool,
          ),
          hasPassword: r['has_password'] as bool,
          idLast4: r['id_last4'] as String?,
          idUploadedAt: r['id_uploaded_at'] == null ? null : DateTime.parse(r['id_uploaded_at'] as String),
        ),
    ];
  });

  @override
  Future<Result<List<StaffInvite>>> invites(String partnerId) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('shop_invites', params: {'p_partner': partnerId});
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        StaffInvite(
          id: r['invite_id'] as String,
          name: r['display_name'] as String?,
          role: r['role'] as String,
          phoneLast4: r['phone_last4'] as String,
          expiresAt: DateTime.parse(r['expires_at'] as String),
        ),
    ];
  });

  @override
  Future<Result<String>> invite(
    String partnerId, {
    required String name,
    required String phone,
    required String role,
    required StaffPermissions permissions,
  }) async {
    try {
      return Ok(
        await _client
            .rpc<String>(
              'create_invite',
              params: {
                'p_partner': partnerId,
                'p_phone': phone,
                'p_role': role,
                'p_can_edit_prices': permissions.editPrices && role == 'manager',
                'p_can_send_quotes': permissions.sendQuotes,
                'p_can_see_customer_phone': permissions.seeCustomerPhone,
                'p_name': name.trim(),
              },
            )
            .timeout(_timeout),
      );
    } on PostgrestException catch (e) {
      // Raised by create_invite; the text is ours.
      if (e.code == 'P0001' && e.message.contains('already works')) {
        return const Err(ConflictFailure(debugMessage: 'already a member'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> revokeInvite(String inviteId) =>
      _guard(() => _client.rpc<void>('revoke_invite', params: {'p_invite': inviteId}));

  @override
  Future<Result<void>> updateMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
  }) => _guard(
    () => _client.rpc<void>(
      'update_member',
      params: {
        'p_member': memberId,
        'p_role': role,
        'p_status': status.name,
        'p_can_edit_prices': permissions.editPrices && role == 'manager',
        'p_can_send_quotes': permissions.sendQuotes,
        'p_can_see_customer_phone': permissions.seeCustomerPhone,
      },
    ),
  );

  @override
  Future<Result<void>> rename(String memberId, String name) =>
      _guard(() => _client.rpc<void>('set_member_name', params: {'p_member': memberId, 'p_name': name.trim()}));

  @override
  Future<Result<void>> saveEmployeeId(
    String partnerId,
    String memberId,
    Uint8List bytes, {
    required String last4,
    required bool consent,
  }) async {
    final mime = sniffMime(bytes);
    if (mime == null) return const Err(FileRefused(FileProblem.wrongType));
    if (bytes.length > maxDocumentBytes) return const Err(FileRefused(FileProblem.tooBig));
    final ext = switch (mime) {
      'application/pdf' => 'pdf',
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final path = '$partnerId/staff/$memberId/${_randomName()}.$ext';
    return await _guard(() async {
      await _client.storage.from(_docs).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
      String? old;
      try {
        old = await _client.rpc<String?>(
          'save_employee_id',
          params: {'p_member': memberId, 'p_path': path, 'p_last4': last4, 'p_consent': consent},
        );
      } on Object {
        await _client.storage.from(_docs).remove([path]).catchError((_) => <FileObject>[]);
        rethrow;
      }
      if (old != null) await _client.storage.from(_docs).remove([old]).catchError((_) => <FileObject>[]);
    }, timeout: const Duration(seconds: 90));
  }

  @override
  Future<Result<void>> removeEmployeeId(String memberId) => _guard(() async {
    final old = await _client.rpc<String?>('remove_employee_id', params: {'p_member': memberId});
    if (old != null) await _client.storage.from(_docs).remove([old]).catchError((_) => <FileObject>[]);
  });

  @override
  Future<Result<MyEmployeeId?>> myEmployeeId(String memberId) => _guard(() async {
    final row = await _client.from('employee_ids').select('last4, created_at').eq('member_id', memberId).maybeSingle();
    return row == null
        ? null
        : MyEmployeeId(last4: row['last4'] as String, uploadedAt: DateTime.parse(row['created_at'] as String));
  });
}

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => SupabaseStaffRepository(ref.watch(supabaseClientProvider)),
);
