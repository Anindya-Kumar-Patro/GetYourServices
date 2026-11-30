import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';

enum Flavor { dev, staging, prod }

/// Build-time configuration, passed with
/// `flutter run --dart-define-from-file=.env.dev` (see `.env.example`).
/// Nothing secret lives in code; the publishable key is public by design
/// and protected by row-level security. Never ship a secret/service key.
class AppConfig {
  const new({required this.flavor, required this.supabaseUrl, required this.supabasePublishableKey});

  final Flavor flavor;
  final Uri supabaseUrl;
  final String supabasePublishableKey;

  bool get isProd => flavor == Flavor.prod;

  /// Reads the `--dart-define` values compiled into this build.
  static Result<AppConfig> fromEnvironment() => fromMap(const {
    'APP_FLAVOR': String.fromEnvironment('APP_FLAVOR'),
    'SUPABASE_URL': String.fromEnvironment('SUPABASE_URL'),
    'SUPABASE_PUBLISHABLE_KEY': String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  });

  /// Validates raw values. Errors name the key, never echo its value.
  static Result<AppConfig> fromMap(Map<String, String> env) {
    final flavor = Flavor.values.where((f) => f.name == env['APP_FLAVOR']).firstOrNull;
    if (flavor == null) {
      return const Err(ValidationFailure(field: 'APP_FLAVOR', debugMessage: 'APP_FLAVOR must be dev, staging or prod'));
    }
    final url = Uri.tryParse(env['SUPABASE_URL'] ?? '');
    final local = url != null && const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(url.host);
    final secure = url != null && url.scheme == 'https' && url.host.isNotEmpty;
    if (!(secure || (local && flavor == Flavor.dev && url.scheme == 'http'))) {
      return const Err(
        ValidationFailure(
          field: 'SUPABASE_URL',
          debugMessage: 'SUPABASE_URL must be https (plain http only for a local dev stack)',
        ),
      );
    }
    final key = env['SUPABASE_PUBLISHABLE_KEY'] ?? '';
    if (key.isEmpty) {
      return const Err(
        ValidationFailure(field: 'SUPABASE_PUBLISHABLE_KEY', debugMessage: 'SUPABASE_PUBLISHABLE_KEY is empty'),
      );
    }
    return Ok(AppConfig(flavor: flavor, supabaseUrl: url, supabasePublishableKey: key));
  }

  @override
  String toString() => 'AppConfig(${flavor.name}, ${supabaseUrl.host})';
}

/// Overridden in each app's `main()` with the validated config.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('appConfigProvider must be overridden in main()'),
);
