import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily, ProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/session.dart';

/// Firebase client values, passed with `--dart-define-from-file` (public by
/// design, like the Supabase publishable key). Empty = push switched off
/// for this build (CI builds without the values still work).
abstract final class PushConfig {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const androidApiKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const vapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');
  static const androidCustomerAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID_CUSTOMER');

  /// Null when this build has no Firebase values for this platform.
  static FirebaseOptions? options(AppRole role) {
    if (projectId.isEmpty || senderId.isEmpty) return null;
    if (kIsWeb) {
      if (apiKey.isEmpty || webAppId.isEmpty || vapidKey.isEmpty) return null;
      return const FirebaseOptions(
        apiKey: apiKey,
        appId: webAppId,
        messagingSenderId: senderId,
        projectId: projectId,
        authDomain: authDomain,
      );
    }
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    // One Android app (in.dwaartak.app) for customers and shops.
    if (androidApiKey.isEmpty || androidCustomerAppId.isEmpty) return null;
    return const FirebaseOptions(
      apiKey: androidApiKey,
      appId: androidCustomerAppId,
      messagingSenderId: senderId,
      projectId: projectId,
    );
  }

  /// The web service worker, with the config in its URL (it can't read
  /// dart-defines). Relative, so it works under /app/ and /pro/.
  static String get webWorker => Uri(
    path: 'firebase-messaging-sw.js',
    queryParameters: {'apiKey': apiKey, 'projectId': projectId, 'messagingSenderId': senderId, 'appId': webAppId},
  ).toString();
}

/// This device's push channel. [token] asks for permission first.
abstract interface class PushService {
  String get platform;

  /// Null when push is off, unsupported or not allowed.
  Future<String?> token();

  Stream<String> get tokenRefreshes;

  /// The data of a push the person tapped (order_id, kind, …).
  Stream<Map<String, String>> get opened;

  /// The push that opened the app from closed, if any.
  Future<Map<String, String>?> initialOpen();
}

class _NoPush implements PushService {
  const new();

  @override
  String get platform => kIsWeb ? 'web' : 'android';

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<Map<String, String>> get opened => const Stream.empty();

  @override
  Future<Map<String, String>?> initialOpen() async => null;
}

class FirebasePushService implements PushService {
  new(this._options);

  final FirebaseOptions _options;
  Future<FirebaseMessaging>? _ready;

  Future<FirebaseMessaging> _init() => _ready ??= () async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options);
    return FirebaseMessaging.instance;
  }();

  @override
  String get platform => kIsWeb ? 'web' : 'android';

  @override
  Future<String?> token() async {
    try {
      final m = await _init();
      final s = await m.requestPermission();
      if (s.authorizationStatus == AuthorizationStatus.denied) return null;
      // getToken is the device token FCM's HTTP v1 API sends to (DECISIONS.md).
      // ignore: deprecated_member_use
      return await m.getToken(
        vapidKey: kIsWeb ? PushConfig.vapidKey : null,
        serviceWorkerScriptPath: kIsWeb ? PushConfig.webWorker : null,
      );
    } on Object catch (e) {
      Log.warn('push token unavailable', {'error': e.runtimeType.toString()});
      return null;
    }
  }

  @override
  Stream<String> get tokenRefreshes async* {
    await _init();
    // Pairs with getToken above: FCM HTTP v1 sends to these tokens.
    // ignore: deprecated_member_use
    yield* FirebaseMessaging.instance.onTokenRefresh;
  }

  @override
  Stream<Map<String, String>> get opened async* {
    await _init();
    yield* FirebaseMessaging.onMessageOpenedApp.map((m) => m.data.map((k, v) => MapEntry(k, '$v')));
  }

  @override
  Future<Map<String, String>?> initialOpen() async {
    try {
      final m = await (await _init()).getInitialMessage();
      return m?.data.map((k, v) => MapEntry(k, '$v'));
    } on Object {
      return null;
    }
  }
}

/// Keyed by app (the role lives in the shell's scope, read by widgets).
final ProviderFamily<PushService, AppRole> pushServiceProvider = Provider.family<PushService, AppRole>((ref, role) {
  final options = PushConfig.options(role);
  return options == null ? const _NoPush() : FirebasePushService(options);
});

/// Keeps this device's token registered for the signed-in person and this
/// app, and forgets it on sign-out ([signOutAndForgetDevice]).
/// Keyed by the server's app name: 'customer', 'partner', or 'both' (the one
/// Dwaartak app, which gets pushes for both modes): [pushAppOf].
final NotifierProviderFamily<PushRegistration, String?, String> pushRegistrationProvider =
    NotifierProvider.family<PushRegistration, String?, String>(PushRegistration.new);

/// Which Firebase app this build is (the one app uses the customer app's
/// id: it is the same Android package, in.dwaartak.app).
AppRole pushRoleOf(WidgetRef ref) => ref.read(dualModeProvider) ? AppRole.customer : ref.read(appRoleProvider);

/// How this device registers with the server (see [pushRegistrationProvider]).
String pushAppOf(WidgetRef ref) => ref.read(dualModeProvider)
    ? 'both'
    : ref.read(appRoleProvider) == AppRole.partner
    ? 'partner'
    : 'customer';

class PushRegistration extends Notifier<String?> {
  new(this._app);

  final String _app;

  AppRole get role => _app == 'partner' ? AppRole.partner : AppRole.customer;
  StreamSubscription<String>? _refresh;

  @override
  String? build() {
    ref.onDispose(() => unawaited(_refresh?.cancel()));
    final uid = ref.watch(currentUserIdProvider).value;
    if (uid != null) unawaited(_register());
    return null;
  }

  Future<void> _register() async {
    final push = ref.read(pushServiceProvider(role));
    final token = await push.token();
    if (token == null || !ref.mounted) return;
    await _send(token);
    unawaited(_refresh?.cancel());
    _refresh = push.tokenRefreshes.listen((t) => unawaited(_send(t)));
  }

  Future<void> _send(String token) async {
    final r = await ref
        .read(notificationsRepositoryProvider)
        .registerPushToken(token, app: _app, platform: ref.read(pushServiceProvider(role)).platform);
    if (r is Ok && ref.mounted) state = token;
  }

  /// Stops pushes to this device for the person signing out.
  Future<void> forget() async {
    final token = state;
    if (token == null) return;
    await ref.read(notificationsRepositoryProvider).unregisterPushToken(token);
    if (ref.mounted) state = null;
  }

  @visibleForTesting
  Future<void> registerNow() => _register();
}

/// Sign out, after telling the server this device no longer gets this
/// person's pushes (a shared phone must not show someone else's orders).
Future<void> signOutAndForgetDevice(WidgetRef ref) async {
  await ref.read(pushRegistrationProvider(pushAppOf(ref)).notifier).forget();
  await ref.read(authRepositoryProvider).signOut();
}
