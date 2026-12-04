import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sign-in with a mobile number and a WhatsApp code (decided 2026-12-04).
/// Codes go through Supabase Auth's Send SMS hook to WhatsApp.
abstract interface class AuthRepository {
  /// Signed-in user id, or null.
  String? get currentUserId;

  /// Emits the signed-in user id (or null) now and on every change,
  /// including a session that expired and could not refresh.
  Stream<String?> userIdChanges();

  /// [phone] in E.164, e.g. "+919876543210".
  Future<Result<void>> sendCode(String phone);
  Future<Result<void>> verifyCode(String phone, String code);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  const new(this._client);

  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Stream<String?> userIdChanges() async* {
    yield currentUserId;
    yield* _client.auth.onAuthStateChange.map((s) => s.session?.user.id).distinct();
  }

  @override
  Future<Result<void>> sendCode(String phone) async {
    try {
      await _client.auth.signInWithOtp(phone: phone).timeout(const Duration(seconds: 20));
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> verifyCode(String phone, String code) async {
    try {
      await _client.auth.verifyOTP(phone: phone, token: code, type: OtpType.sms).timeout(const Duration(seconds: 20));
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // Offline: the local session is cleared anyway.
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)),
);

/// The signed-in user id; null when signed out.
final currentUserIdProvider = StreamProvider<String?>((ref) => ref.watch(authRepositoryProvider).userIdChanges());

/// Indian mobile numbers only for now: 10 digits starting 6-9.
/// Returns the E.164 form, or null if it is not a valid number.
String? indianMobileToE164(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
  if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
  return RegExp(r'^[6-9]\d{9}$').hasMatch(digits) ? '+91$digits' : null;
}

/// "+919876543210" → "98xxxxxx10", for showing which number a code went to
/// without printing the whole number.
String maskPhone(String e164) {
  final d = e164.replaceAll(RegExp(r'\D'), '');
  final local = d.length > 10 ? d.substring(d.length - 10) : d;
  if (local.length < 4) return local;
  return '${local.substring(0, 2)}${'x' * (local.length - 4)}${local.substring(local.length - 2)}';
}
