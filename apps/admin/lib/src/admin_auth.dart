import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where an admin is in signing in.
enum AdminStage {
  /// Email + password.
  signedOut,

  /// Password accepted; no authenticator yet: show the QR code.
  needsEnrol,

  /// Password accepted; type the authenticator's 6-digit code.
  needsCode,

  /// Fully signed in, but the account isn't an admin.
  notAdmin,

  /// Admin, authenticator-verified (aal2): the database answers.
  ready,
}

/// A new authenticator to add: scan [qrSvg] or type [secret].
@immutable
class TotpSetup {
  const new({required this.factorId, required this.qrSvg, required this.secret});

  final String factorId;

  /// SVG markup of the QR code.
  final String qrSvg;
  final String secret;
}

/// Admin sign-in: email + password, then an authenticator app (TOTP).
abstract interface class AdminAuth {
  /// Fires when the session changes (sign in, sign out, token refresh).
  Stream<void> changes();
  Future<AdminStage> stage();

  /// Wrong email or password → [ValidationFailure].
  Future<Result<void>> signIn(String email, String password);

  /// Starts adding an authenticator (removes any half-added one first).
  Future<Result<TotpSetup>> startEnrol();

  /// Checks a 6-digit code: for [factorId] while adding, else the existing
  /// authenticator. Wrong code → [ValidationFailure].
  Future<Result<void>> verify(String code, {String? factorId});
  Future<void> signOut();
}

class SupabaseAdminAuth implements AdminAuth {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 20);

  @override
  Stream<void> changes() => _client.auth.onAuthStateChange.map((_) {});

  @override
  Future<AdminStage> stage() async {
    if (_client.auth.currentSession == null) return AdminStage.signedOut;
    try {
      final level = _client.auth.mfa.getAuthenticatorAssuranceLevel();
      if (level.currentLevel == AuthenticatorAssuranceLevels.aal2) {
        final row = await _client
            .from('platform_admins')
            .select('role')
            .eq('user_id', _client.auth.currentUser!.id)
            .maybeSingle()
            .timeout(_timeout);
        return row == null ? AdminStage.notAdmin : AdminStage.ready;
      }
      final factors = await _client.auth.mfa.listFactors().timeout(_timeout);
      return factors.totp.any((f) => f.status == FactorStatus.verified) ? AdminStage.needsCode : AdminStage.needsEnrol;
    } on Object {
      return AdminStage.signedOut;
    }
  }

  @override
  Future<Result<void>> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email.trim(), password: password).timeout(_timeout);
      return const Ok(null);
    } on AuthException catch (e) {
      if (e.statusCode == '400' || e.code == 'invalid_credentials') return const Err(ValidationFailure(field: 'login'));
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<TotpSetup>> startEnrol() async {
    try {
      final factors = await _client.auth.mfa.listFactors().timeout(_timeout);
      for (final f in factors.totp.where((f) => f.status != FactorStatus.verified)) {
        await _client.auth.mfa.unenroll(f.id).timeout(_timeout);
      }
      final res = await _client.auth.mfa
          .enroll(issuer: 'Dwaartak Admin', friendlyName: 'Dwaartak admin')
          .timeout(_timeout);
      final totp = res.totp!;
      return Ok(TotpSetup(factorId: res.id, qrSvg: totp.qrCode, secret: totp.secret));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<void>> verify(String code, {String? factorId}) async {
    try {
      var id = factorId;
      if (id == null) {
        final factors = await _client.auth.mfa.listFactors().timeout(_timeout);
        id = factors.totp.firstWhere((f) => f.status == FactorStatus.verified).id;
      }
      await _client.auth.mfa.challengeAndVerify(factorId: id, code: code.trim()).timeout(_timeout);
      return const Ok(null);
    } on AuthException catch (e) {
      if (e.statusCode == '400' || e.statusCode == '422' || e.code == 'mfa_verification_failed') {
        return const Err(ValidationFailure(field: 'code'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Object {
      // The local session is cleared anyway.
    }
  }
}

final adminAuthProvider = Provider<AdminAuth>((ref) => SupabaseAdminAuth(ref.watch(supabaseClientProvider)));
