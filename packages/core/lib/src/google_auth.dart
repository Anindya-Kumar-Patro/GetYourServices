import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Tokens from Google's own sign-in sheet, handed to Supabase Auth.
class GoogleTokens {
  const new({required this.idToken, required this.accessToken});

  final String idToken;
  final String accessToken;

  @override
  String toString() => 'GoogleTokens(…)'; // never print tokens
}

/// Google's native account picker. Returns null when the person closes it.
abstract interface class GoogleAuthClient {
  Future<GoogleTokens?> pickAccount();
  Future<void> signOut();
}

/// Uses the `google_sign_in` plugin (Android Credential Manager). The web
/// client id from Google Cloud is the "server client id": Supabase checks
/// the ID token was issued for it.
class PluginGoogleAuthClient implements GoogleAuthClient {
  new(this.webClientId);

  final String webClientId;
  static const _scopes = ['email', 'profile'];
  Future<void>? _ready;

  Future<void> _init() => _ready ??= GoogleSignIn.instance.initialize(serverClientId: webClientId);

  @override
  Future<GoogleTokens?> pickAccount() async {
    await _init();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate(scopeHint: _scopes);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw StateError('Google returned no ID token');
    final authz =
        await account.authorizationClient.authorizationForScopes(_scopes) ??
        await account.authorizationClient.authorizeScopes(_scopes);
    return GoogleTokens(idToken: idToken, accessToken: authz.accessToken);
  }

  @override
  Future<void> signOut() async {
    try {
      await _init();
      await GoogleSignIn.instance.signOut();
    } on Object {
      // Nothing to clear.
    }
  }
}

/// Google's web OAuth client id, passed as `--dart-define` GOOGLE_WEB_CLIENT_ID
/// (in `.env.dev`). Not a secret. Empty = Google sign-in is hidden.
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Null when this build has no Google client id. Override in tests.
final googleAuthClientProvider = Provider<GoogleAuthClient?>(
  (ref) => googleWebClientId.isEmpty ? null : PluginGoogleAuthClient(googleWebClientId),
);
