import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

class _Saved implements LanguagePreference {
  @override
  Future<String?> read() async => 'en';

  @override
  Future<void> write(String c) async {}
}

/// The device's remembered mode, in memory.
class _Mode implements ModePreference {
  new([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String mode) async => value = mode;
}

// Marker texts stand in for each mode's real Home (test-only strings).
final _customerTabs = [
  ShellTab(
    icon: AppIcons.home,
    label: (l) => l.home,
    builder: (_) => const Center(child: Text('customer home')),
  ),
  ShellTab(icon: AppIcons.profile, label: (l) => l.profile, builder: (_) => const ProfilePlaceholder()),
];
final _shopTabs = [
  ShellTab(
    icon: AppIcons.home,
    label: (l) => l.home,
    builder: (_) => const Center(child: Text('shop home')),
  ),
  ShellTab(icon: AppIcons.profile, label: (l) => l.profile, builder: (_) => const ProfilePlaceholder()),
];

late FakeNotificationsRepository notifications;
late _Push _push;
NotificationOpener? shopOpener;

/// A device's push service: records how it registered, and lets a test tap
/// a push.
class _Push implements PushService {
  final taps = StreamController<Map<String, String>>.broadcast();

  @override
  String get platform => 'android';

  @override
  Future<String?> token() async => 'device-token-0000000000001';

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<Map<String, String>> get opened => taps.stream;

  @override
  Future<Map<String, String>?> initialOpen() async => null;
}

const _shop = ShopMembership(partnerId: 'p1', shopName: 'Maa Tarini Tailors', role: 'owner', employeeCode: 'EMP 1');

void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    notifications = FakeNotificationsRepository();
    _push = _Push();
    resetPushOpenState();
    shopOpener = null;
  });
  tearDown(() => AppModeController.linkMode = null);

  Future<void> pumpApp(
    WidgetTester tester, {
    FakeAuthRepository? auth,
    List<ShopMembership> shops = const [],
    _Mode? mode,
    bool dual = true,
  }) async {
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigResultProvider.overrideWithValue(
            AppConfig.fromMap(const {
              'APP_FLAVOR': 'dev',
              'SUPABASE_URL': 'http://127.0.0.1:54321',
              'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_test',
            }),
          ),
          supabaseReadyProvider.overrideWith((ref) async {}),
          remoteAppConfigProvider.overrideWith(
            (ref) async => const Ok(RemoteAppConfig(minVersion: '0.1.0', maintenanceMode: false)),
          ),
          appVersionProvider.overrideWith((ref) async => '0.1.0'),
          minimumSplashProvider.overrideWithValue(Duration.zero),
          languagePreferenceProvider.overrideWithValue(_Saved()),
          modePreferenceProvider.overrideWithValue(mode ?? _Mode()),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
          notificationsRepositoryProvider.overrideWithValue(notifications),
          pushServiceProvider.overrideWith((ref, role) => _push),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(profile: onboardedProfile, memberships: shops),
          ),
        ],
        child: GysShellApp(
          title: 'Test',
          packageName: 'in.dwaartak.app',
          tabs: _customerTabs,
          shopTabs: dual ? _shopTabs : null,
          registerShop: (_) => const Scaffold(body: Text('register')),
          openShopNotification: (context, n) => shopOpener?.call(context, n),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
  }

  testWidgets('before_supabase_starts_the_one_app_never_touches_the_session', (tester) async {
    // Regression (2026-12-23): the mode check read the session before the
    // Supabase client existed, so the first frame crashed (grey screen).
    final never = Completer<void>();
    tester.platformDispatcher.localeTestValue = const Locale('en');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigResultProvider.overrideWithValue(
            AppConfig.fromMap(const {
              'APP_FLAVOR': 'dev',
              'SUPABASE_URL': 'http://127.0.0.1:54321',
              'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_test',
            }),
          ),
          supabaseReadyProvider.overrideWith((ref) => never.future),
          minimumSplashProvider.overrideWithValue(Duration.zero),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          languagePreferenceProvider.overrideWithValue(_Saved()),
          modePreferenceProvider.overrideWithValue(_Mode()),
          authRepositoryProvider.overrideWith((ref) => throw StateError('Supabase client not ready')),
          accountRepositoryProvider.overrideWith((ref) => throw StateError('Supabase client not ready')),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: _customerTabs, shopTabs: _shopTabs),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('customer_without_shop_registers_from_profile_and_can_go_back', (tester) async {
    final mode = _Mode();
    await pumpApp(tester, mode: mode);
    expect(find.text('customer home'), findsOneWidget);
    await openProfile(tester);
    expect(find.text('Switch to shop mode'), findsNothing);
    await tester.tap(find.text('Register your shop'));
    await tester.pumpAndSettle();
    expect(find.byType(PartnerStartScreen), findsOneWidget);
    expect(mode.value, 'u1|shop');

    await tester.ensureVisible(find.text('Back to customer mode'));
    await tester.tap(find.text('Back to customer mode'));
    await tester.pumpAndSettle();
    expect(find.text('customer home'), findsOneWidget);
    expect(mode.value, 'u1|customer');
  });

  testWidgets('shop_owner_switches_both_ways_and_it_is_remembered', (tester) async {
    final mode = _Mode('u1|customer');
    await pumpApp(tester, shops: [_shop], mode: mode);
    expect(find.text('customer home'), findsOneWidget, reason: 'a stored choice wins over having a shop');
    await openProfile(tester);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
    await tester.tap(find.text('Switch to shop mode'));
    await tester.pumpAndSettle();
    expect(find.text('shop home'), findsOneWidget);
    expect(find.text('Shop mode'), findsOneWidget, reason: 'the switch is confirmed in words');
    expect(mode.value, 'u1|shop');

    await openProfile(tester);
    await tester.tap(find.text('Switch to customer mode'));
    await tester.pumpAndSettle();
    expect(find.text('customer home'), findsOneWidget);
    expect(mode.value, 'u1|customer');
  });

  testWidgets('several_shops_show_a_count_then_the_picker', (tester) async {
    await pumpApp(
      tester,
      mode: _Mode('u1|customer'),
      shops: [
        _shop,
        const ShopMembership(partnerId: 'p2', shopName: 'Second', role: 'staff', employeeCode: 'EMP 4'),
      ],
    );
    await openProfile(tester);
    expect(find.text('2 shops'), findsOneWidget);
    await tester.tap(find.text('Switch to shop mode'));
    await tester.pumpAndSettle();
    expect(find.byType(ShopPickerScreen), findsOneWidget);
    expect(find.text('Back to customer mode'), findsOneWidget);
  });

  testWidgets('switch_tile_counts_unread_in_the_other_mode', (tester) async {
    final at = DateTime.utc(2026, 12, 21);
    notifications = FakeNotificationsRepository(
      items: [
        (NotificationAudience.shop, AppNotification(id: 'n1', kind: 'new_request', createdAt: at)),
        (NotificationAudience.shop, AppNotification(id: 'n2', kind: 'new_request', createdAt: at)),
        (NotificationAudience.customer, AppNotification(id: 'n3', kind: 'request_accepted', createdAt: at)),
      ],
    );
    await pumpApp(tester, shops: [_shop], mode: _Mode('u1|customer'));
    await openProfile(tester);
    expect(find.text('2 new'), findsOneWidget, reason: 'two shop notifications wait in shop mode');
  });

  testWidgets('one_app_registers_its_device_for_both_modes', (tester) async {
    await pumpApp(tester, shops: [_shop], mode: _Mode('u1|customer'));
    expect(notifications.tokens['device-token-0000000000001']?.app, 'both');
  });

  testWidgets('tapping_a_shop_push_in_customer_mode_opens_shop_mode', (tester) async {
    final opened = <String>[];
    shopOpener = (context, n) => opened.add(n.orderId ?? '');
    final mode = _Mode('u1|customer');
    await pumpApp(tester, shops: [_shop], mode: mode);
    _push.taps.add({'notification_id': 'n1', 'kind': 'new_request', 'audience': 'shop', 'order_id': 'o1'});
    await tester.pumpAndSettle();
    expect(find.text('shop home'), findsOneWidget);
    expect(mode.value, 'u1|shop');
    expect(opened, ['o1'], reason: 'then the request opens, once');
  });

  testWidgets('a_different_account_starts_where_it_belongs_not_where_the_last_one_left', (tester) async {
    final mode = _Mode('someone-else|customer');
    await pumpApp(tester, shops: [_shop], mode: mode);
    expect(find.text('shop home'), findsOneWidget, reason: 'the owner opens the shop, whatever the last person chose');
    expect(mode.value, 'u1|shop');
  });

  testWidgets('signing_in_as_a_shop_owner_opens_shop_mode', (tester) async {
    final mode = _Mode('user-+919000000001|customer'); // a customer used this phone before
    await pumpApp(tester, auth: FakeAuthRepository(), shops: [_shop], mode: mode);
    await tester.enterText(find.byType(TextField), '9000000002');
    await tester.tap(find.text('Send code on WhatsApp'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();
    expect(find.text('shop home'), findsOneWidget);
    expect(find.text('customer home'), findsNothing);
    await openProfile(tester);
    expect(find.text('Switch to customer mode'), findsOneWidget);
  });

  testWidgets('signing_in_as_a_customer_opens_customer_mode', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository(), mode: _Mode('user-+919000000002|shop'));
    await tester.enterText(find.byType(TextField), '9000000001');
    await tester.tap(find.text('Send code on WhatsApp'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();
    expect(find.text('customer home'), findsOneWidget);
  });

  testWidgets('first_launch_opens_shop_mode_for_someone_who_works_at_a_shop', (tester) async {
    final mode = _Mode();
    await pumpApp(tester, shops: [_shop], mode: mode);
    expect(find.text('shop home'), findsOneWidget);
    expect(mode.value, 'u1|shop');
  });

  testWidgets('first_launch_without_a_shop_is_customer_mode', (tester) async {
    final mode = _Mode();
    await pumpApp(tester, mode: mode);
    expect(find.text('customer home'), findsOneWidget);
    expect(mode.value, 'u1|customer', reason: 'decided for this account and remembered');
  });

  testWidgets('shared_shop_phone_session_stays_in_shop_mode', (tester) async {
    final auth = FakeAuthRepository(signedInAs: 'u1')..sharedDeviceSession = true;
    await pumpApp(tester, auth: auth, shops: [_shop], mode: _Mode('u1|customer'));
    expect(find.text('shop home'), findsOneWidget, reason: 'shop code + password sessions never open customer mode');
    await openProfile(tester);
    expect(find.text('Switch to customer mode'), findsNothing);
  });

  testWidgets('link_mode_shop_opens_shop_mode', (tester) async {
    AppModeController.linkMode = AppRole.partner;
    final mode = _Mode('u1|customer');
    await pumpApp(tester, shops: [_shop], mode: mode);
    expect(find.text('shop home'), findsOneWidget);
    expect(mode.value, 'u1|shop');
  });

  testWidgets('sign_in_offers_shop_code_in_the_one_app', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository());
    expect(find.text('Shop phone? Sign in with shop code'), findsOneWidget);
  });

  testWidgets('single_role_app_has_no_switch', (tester) async {
    await pumpApp(tester, shops: [_shop], dual: false);
    await openProfile(tester);
    expect(find.text('Switch to shop mode'), findsNothing);
    expect(find.text('Register your shop'), findsNothing);
  });

  testWidgets('mode_switch_survives_200_percent_text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, shops: [_shop], mode: _Mode('u1|customer'));
    await openProfile(tester);
    expect(find.text('Switch to shop mode'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
