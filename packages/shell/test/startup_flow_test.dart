import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryPreference implements LanguagePreference {
  new([this.code]);

  String? code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> write(String c) async => code = c;
}

final Result<AppConfig> _config = AppConfig.fromMap(const {
  'APP_FLAVOR': 'dev',
  'SUPABASE_URL': 'http://127.0.0.1:54321',
  'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_test',
});

const _tabs = [
  ShellTab(icon: AppIcons.home, label: _home, builder: null),
  ShellTab(icon: AppIcons.orders, label: _orders, builder: null),
];
String _home(AppLocalizations l) => l.home;
String _orders(AppLocalizations l) => l.orders;

void main() {
  setUpAll(loadAppFonts);

  Future<_MemoryPreference> pumpApp(
    WidgetTester tester, {
    Result<AppConfig>? config,
    Result<RemoteAppConfig> remote = const Ok(RemoteAppConfig(minVersion: '0.1.0', maintenanceMode: false)),
    String version = '0.1.0',
    String? savedLanguage,
  }) async {
    final pref = _MemoryPreference(savedLanguage);
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigResultProvider.overrideWithValue(config ?? _config),
          supabaseReadyProvider.overrideWith((ref) async {}),
          remoteAppConfigProvider.overrideWith((ref) async => remote),
          appVersionProvider.overrideWith((ref) async => version),
          minimumSplashProvider.overrideWithValue(Duration.zero),
          languagePreferenceProvider.overrideWithValue(pref),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const GysShellApp(title: 'Test', packageName: 'in.getyourservices.customer', tabs: _tabs),
      ),
    );
    await tester.pumpAndSettle();
    return pref;
  }

  testWidgets('first_launch_picks_language_then_home', (tester) async {
    final pref = await pumpApp(tester);
    // Title in all three languages; device is English so English is preselected.
    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('ଭାଷା ବାଛନ୍ତୁ'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    // Tapping Odia switches the button to Odia before confirming.
    await tester.tap(find.bySemanticsLabel(RegExp('Odia')));
    await tester.pumpAndSettle();
    expect(find.text('ଆଗକୁ ବଢନ୍ତୁ'), findsOneWidget);
    await tester.tap(find.text('ଆଗକୁ ବଢନ୍ତୁ'));
    await tester.pumpAndSettle();
    expect(pref.code, 'or');
    expect(find.byType(ShellHome), findsOneWidget);
    expect(find.text('ହୋମ'), findsWidgets);
  });

  testWidgets('saved_language_skips_picker', (tester) async {
    await pumpApp(tester, savedLanguage: 'hi');
    expect(find.byType(LanguagePickerScreen), findsNothing);
    expect(find.text('होम'), findsWidgets);
  });

  testWidgets('maintenance_mode_shows_maintenance_with_retry', (tester) async {
    await pumpApp(tester, remote: const Ok(RemoteAppConfig(minVersion: '0.1.0', maintenanceMode: true)));
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('old_version_forces_update', (tester) async {
    await pumpApp(
      tester,
      remote: const Ok(RemoteAppConfig(minVersion: '0.2.0', maintenanceMode: false)),
    );
    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
  });

  testWidgets('offline_phone_still_gets_in', (tester) async {
    await pumpApp(tester, savedLanguage: 'en', remote: const Err(NetworkFailure()));
    expect(find.byType(ShellHome), findsOneWidget);
  });

  testWidgets('backend_down_while_online_shows_maintenance', (tester) async {
    await pumpApp(tester, savedLanguage: 'en', remote: const Err(ServerFailure()));
    expect(find.byType(MaintenanceScreen), findsOneWidget);
  });

  testWidgets('missing_build_config_explains_how_to_run', (tester) async {
    await pumpApp(
      tester,
      config: const Err(ValidationFailure(field: 'APP_FLAVOR', debugMessage: 'APP_FLAVOR missing')),
    );
    expect(find.byType(ConfigErrorScreen), findsOneWidget);
    expect(find.textContaining('dart-define-from-file'), findsOneWidget);
  });

  test('version_compare', () {
    expect(compareVersions('1.2.10', '1.10.0'), lessThan(0));
    expect(compareVersions('1.0.0+12', '1.0.0'), 0);
    expect(compareVersions('2.0', '1.9.9'), greaterThan(0));
  });
}
