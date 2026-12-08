import 'dart:async';
import 'dart:io' show SocketException;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, PostgrestException;

class _FakeConnectivity implements Connectivity {
  new(this.initial);

  final List<ConnectivityResult> initial;
  final controller = StreamController<List<ConnectivityResult>>();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => initial;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => controller.stream;
}

void main() {
  group('AppConfig', () {
    const good = {
      'APP_FLAVOR': 'staging',
      'SUPABASE_URL': 'https://abc.supabase.co',
      'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_x',
    };

    test('config_valid', () {
      final r = AppConfig.fromMap(good);
      expect(r.isOk, isTrue);
      expect(r.valueOrNull!.flavor, Flavor.staging);
    });

    test('config_rejects_bad_values_and_names_the_key', () {
      String? field(Map<String, String> env) =>
          AppConfig.fromMap(env).fold(ok: (_) => null, err: (f) => (f as ValidationFailure).field);
      expect(field({...good, 'APP_FLAVOR': 'qa'}), 'APP_FLAVOR');
      expect(field({...good, 'SUPABASE_URL': 'http://abc.supabase.co'}), 'SUPABASE_URL');
      expect(field({...good, 'SUPABASE_PUBLISHABLE_KEY': ''}), 'SUPABASE_PUBLISHABLE_KEY');
      expect(field(const {}), 'APP_FLAVOR');
    });

    test('config_plain_http_only_for_local_dev', () {
      final local = {...good, 'APP_FLAVOR': 'dev', 'SUPABASE_URL': 'http://10.0.2.2:54321'};
      expect(AppConfig.fromMap(local).isOk, isTrue);
      expect(AppConfig.fromMap({...local, 'APP_FLAVOR': 'prod'}).isOk, isFalse);
    });

    test('config_to_string_hides_key', () {
      expect(AppConfig.fromMap(good).valueOrNull.toString(), isNot(contains('sb_publishable')));
    });
  });

  group('Log', () {
    late List<LogRecord> records;
    setUp(() {
      records = [];
      Log.sink = records.add;
      Log.minLevel = LogLevel.debug;
    });

    test('log_redacts_phone_email_otp', () {
      Log.info('otp 482913 sent to +91 98765 43210 and priya.d@example.com');
      expect(records.single.message, 'otp [number] sent to [number] and [email]');
      expect(Log.redact('call 9876543210 now'), 'call [number] now');
      expect(Log.redact('order 42 at 10:20'), 'order 42 at 10:20');
    });

    test('log_drops_fields_not_allowlisted', () {
      Log.info('saved', {'orderId': 'o_1', 'phone': '9876543210', 'bust': 864, 'name': 'Priya'});
      expect(records.single.fields, {'orderId': 'o_1'});
    });

    test('log_errors_by_type_only', () {
      Log.error('save failed', error: const FormatException('bad value 9876543210'));
      expect(records.single.error, 'FormatException');
      expect(records.single.toString(), isNot(contains('9876543210')));
    });

    test('log_min_level', () {
      Log.minLevel = LogLevel.warn;
      Log.info('hidden');
      Log.warn('shown');
      expect(records.map((r) => r.message), ['shown']);
    });
  });

  group('Result and AppFailure', () {
    test('result_map_fold', () {
      const Result<int> ok = Ok(2);
      expect(ok.map((v) => v * 2), const Ok(4));
      const Result<int> err = Err(NetworkFailure());
      expect(err.map((v) => v * 2), const Err<int>(NetworkFailure()));
      expect(err.fold(ok: (_) => 'ok', err: (f) => f.toString()), 'NetworkFailure');
    });

    test('failure_mapping', () {
      expect(AppFailure.from(const SocketException('x')), isA<NetworkFailure>());
      expect(AppFailure.from(TimeoutException('x')), isA<NetworkFailure>());
      // The web app's network errors.
      expect(AppFailure.from(ClientException('Failed to fetch')), isA<NetworkFailure>());
      expect(AppFailure.from(const AuthException('x', statusCode: '401')), isA<UnauthorizedFailure>());
      expect(AppFailure.from(const PostgrestException(message: 'x', code: '42501')), isA<ForbiddenFailure>());
      expect(AppFailure.from(const PostgrestException(message: 'x', code: 'PGRST116')), isA<NotFoundFailure>());
      expect(AppFailure.from(const PostgrestException(message: 'x', code: '23505')), isA<ConflictFailure>());
      expect(AppFailure.from(const PostgrestException(message: 'x', code: '23514')), isA<ValidationFailure>());
      expect(AppFailure.from(StateError('x')), isA<UnknownFailure>());
      // Server text never reaches the failure.
      expect(
        AppFailure.from(const PostgrestException(message: 'phone 9876543210', code: 'XX000')).toString(),
        isNot(contains('9876')),
      );
    });
  });

  group('connectivity', () {
    test('online_starts_from_current_state_and_follows_changes', () async {
      final fake = _FakeConnectivity([ConnectivityResult.none]);
      final container = ProviderContainer(overrides: [connectivityPluginProvider.overrideWithValue(fake)]);
      addTearDown(container.dispose);
      final seen = <bool>[];
      container.listen(isOnlineProvider, (_, next) {
        if (next.hasValue) seen.add(next.value!);
      }, fireImmediately: true);
      await pumpEventQueue();
      fake.controller.add([ConnectivityResult.mobile]);
      await pumpEventQueue();
      fake.controller.add([ConnectivityResult.mobile, ConnectivityResult.wifi]);
      await pumpEventQueue();
      fake.controller.add([ConnectivityResult.none]);
      await pumpEventQueue();
      expect(seen, [false, true, false]);
    });

    test('app_config_provider_must_be_overridden', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(() => container.read(appConfigProvider), throwsA(anything));
    });
  });
}
