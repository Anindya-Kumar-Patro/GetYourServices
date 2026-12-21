import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/google_auth.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sign-in with a mobile number and a WhatsApp code (decided 2026-12-04).
/// Codes go through Supabase Auth's Send SMS hook to WhatsApp.
///
/// Customer app also: Google (2026-12-06). A Google account must then
/// confirm a mobile once ([sendPhoneConfirmCode] / [confirmPhone]). If that
/// mobile already has an account, the person proves it with a code and
/// Google is linked to that account instead ([switchToExistingAccount] →
/// [verifyCodeAndLinkGoogle]).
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

  /// Staff on a shared shop phone: shop code + EMP ID + their password.
  /// A wrong combination is [ValidationFailure] (field `staff_login`, the
  /// same for every miss); too many tries is [RateLimitedFailure].
  Future<Result<void>> signInWithShopCode(String shopCode, String employeeCode, String password);

  /// Sets or changes the signed-in person's password (for shop-code sign-in).
  /// A password Auth refuses is [ValidationFailure] (field `password`).
  Future<Result<void>> setPassword(String password);

  /// Whether this build can offer Google (a client id was configured).
  bool get googleAvailable;

  /// True when the current session came from shop code + EMP ID + password
  /// (a shared shop phone): the app then stays in shop mode. Read from the
  /// access token's `amr` (sign-in method), which the server sets.
  bool get sharedDeviceSession;

  /// Google's account sheet, then a Supabase session. Ok(false) = the
  /// person closed the sheet.
  Future<Result<bool>> signInWithGoogle();

  /// The signed-in account's name from Google, to prefill setup. Display
  /// only: never used for decisions.
  String? get googleName;

  /// Sends a WhatsApp code to confirm [phone] for the signed-in account.
  /// [PhoneInUseFailure] when another account already has it.
  Future<Result<void>> sendPhoneConfirmCode(String phone);
  Future<Result<void>> confirmPhone(String phone, String code);

  /// The mobile belongs to an older account: remove the new, empty Google
  /// account, sign out, and send a sign-in code to [phone]. The Google
  /// tokens are kept in memory for [verifyCodeAndLinkGoogle].
  Future<Result<void>> switchToExistingAccount(String phone);

  /// Signs in to the older account with [code], then links Google to it.
  /// Ok(false) = signed in, but Google could not be linked.
  Future<Result<bool>> verifyCodeAndLinkGoogle(String phone, String code);
}

class SupabaseAuthRepository implements AuthRepository {
  new(this._client, {this._google});

  final SupabaseClient _client;
  final GoogleAuthClient? _google;

  /// Kept only between [signInWithGoogle] and a possible link; never stored.
  GoogleTokens? _googleTokens;

  static const _timeout = Duration(seconds: 20);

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
  Future<Result<void>> signInWithShopCode(String shopCode, String employeeCode, String password) async {
    try {
      final res = await _client.functions
          .invoke('staff-sign-in', body: {'shop_code': shopCode, 'employee_code': employeeCode, 'password': password})
          .timeout(_timeout);
      final data = (res.data as Map).cast<String, dynamic>();
      await _client.auth.setSession(data['refresh_token'] as String).timeout(_timeout);
      return const Ok(null);
    } on FunctionException catch (e) {
      return Err(switch (e.status) {
        401 => const ValidationFailure(field: 'staff_login'),
        429 => const RateLimitedFailure(),
        _ => ServerFailure(debugMessage: 'staff sign-in ${e.status}'),
      });
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> setPassword(String password) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password)).timeout(_timeout);
      return const Ok(null);
    } on AuthException catch (e) {
      if (e.code == 'weak_password' || e.code == 'same_password' || e.statusCode == '422') {
        return const Err(ValidationFailure(field: 'password'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<void> signOut() async {
    _googleTokens = null;
    await _google?.signOut();
    try {
      await _client.auth.signOut();
    } on Object {
      // Offline: the local session is cleared anyway.
    }
  }

  @override
  bool get googleAvailable => _google != null;

  @override
  bool get sharedDeviceSession {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) return false;
    try {
      final part = token.split('.')[1];
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(part)))) as Map<String, dynamic>;
      final amr = (claims['amr'] as List?) ?? const [];
      return amr.any((m) => m is Map && m['method'] == 'password');
    } on Object {
      return false;
    }
  }

  @override
  Future<Result<bool>> signInWithGoogle() async {
    final google = _google;
    if (google == null) return const Err(ServerFailure(debugMessage: 'google not configured'));
    try {
      final tokens = await google.pickAccount();
      if (tokens == null) return const Ok(false);
      await _client.auth
          .signInWithIdToken(provider: OAuthProvider.google, idToken: tokens.idToken, accessToken: tokens.accessToken)
          .timeout(_timeout);
      _googleTokens = tokens;
      return const Ok(true);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  String? get googleName {
    final meta = _client.auth.currentUser?.userMetadata;
    final name = (meta?['full_name'] ?? meta?['name']) as String?;
    return (name == null || name.trim().isEmpty) ? null : name.trim();
  }

  @override
  Future<Result<void>> sendPhoneConfirmCode(String phone) async {
    try {
      await _client.auth.updateUser(UserAttributes(phone: phone)).timeout(_timeout);
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> confirmPhone(String phone, String code) async {
    try {
      await _client.auth.verifyOTP(phone: phone, token: code, type: OtpType.phoneChange).timeout(_timeout);
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> switchToExistingAccount(String phone) async {
    if (_googleTokens == null) return const Err(ServerFailure(debugMessage: 'no google tokens'));
    try {
      // The new account is empty (no verified mobile, no activity); the
      // server refuses anything else.
      await _client.rpc<void>('delete_unverified_account').timeout(_timeout);
      await _client.auth.signOut(); // local scope (default): the account is already gone
      await _client.auth.signInWithOtp(phone: phone).timeout(_timeout);
      return const Ok(null);
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<bool>> verifyCodeAndLinkGoogle(String phone, String code) async {
    final signedIn = await verifyCode(phone, code);
    if (signedIn case Err(:final failure)) return Err(failure);
    final tokens = _googleTokens;
    _googleTokens = null;
    if (tokens == null) return const Ok(false);
    try {
      await _client.auth
          .linkIdentityWithIdToken(
            provider: OAuthProvider.google,
            idToken: tokens.idToken,
            accessToken: tokens.accessToken,
          )
          .timeout(_timeout);
      return const Ok(true);
    } on Object {
      return const Ok(false);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider), google: ref.watch(googleAuthClientProvider)),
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
