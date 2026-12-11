import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

class _Saved implements LanguagePreference {
  @override
  Future<String?> read() async => 'en';

  @override
  Future<void> write(String c) async {}
}

final _tabs = [
  ShellTab(icon: AppIcons.home, label: (l) => l.home, builder: null),
  ShellTab(icon: AppIcons.profile, label: (l) => l.profile, builder: (_) => const ProfilePlaceholder()),
];

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  Future<void> pumpApp(
    WidgetTester tester, {
    required FakeAuthRepository auth,
    required FakeAccountRepository account,
    AppRole role = AppRole.customer,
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
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          chatRepositoryProvider.overrideWithValue(chatFake),
          notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(auth),
          accountRepositoryProvider.overrideWithValue(account),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: _tabs, role: role),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enterPhone(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.text('Send code on WhatsApp'));
    await tester.pumpAndSettle();
  }

  testWidgets('signed_out_shows_sign_in', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository(), account: FakeAccountRepository());
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Sign in with your mobile'), findsOneWidget);
    expect(find.textContaining('Terms and Privacy Policy'), findsOneWidget);
  });

  testWidgets('invalid_number_is_refused_before_sending', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await enterPhone(tester, '12345');
    expect(find.text('Enter a 10-digit mobile number starting with 6, 7, 8 or 9.'), findsOneWidget);
    expect(auth.sent, isEmpty);
    await enterPhone(tester, '5876543210');
    expect(auth.sent, isEmpty, reason: 'Indian mobiles start with 6-9');
  });

  testWidgets('pasted_number_with_country_code_is_cleaned', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await enterPhone(tester, '+91 98765 43210');
    expect(auth.sent, ['+919876543210']);
    expect(find.text('Enter the 6-digit code we sent on WhatsApp to 98xxxxxx10'), findsOneWidget);
  });

  testWidgets('wrong_code_shows_error_then_right_code_goes_to_setup', (tester) async {
    final account = FakeAccountRepository();
    await pumpApp(tester, auth: FakeAuthRepository(), account: account);
    await enterPhone(tester, '9876543210');
    await tester.enterText(find.byType(EditableText).first, '000000');
    await tester.pumpAndSettle();
    expect(find.text('That code is wrong or has expired. Check WhatsApp and try again.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();
    expect(find.byType(ProfileSetupScreen), findsOneWidget);
  });

  testWidgets('resend_waits_60_seconds', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await enterPhone(tester, '9876543210');
    expect(find.text('Resend code in 60 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 59));
    expect(find.text('Resend code in 1 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(auth.sent, hasLength(2));
    expect(find.text('New code sent on WhatsApp.'), findsOneWidget);
  });

  testWidgets('change_number_goes_back', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository(), account: FakeAccountRepository());
    await enterPhone(tester, '9876543210');
    await tester.tap(find.byTooltip('Change number'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with your mobile'), findsOneWidget);
  });

  testWidgets('whatsapp_sender_down_is_explained', (tester) async {
    final auth = FakeAuthRepository()..sendFailure = const ServerFailure(debugMessage: 'auth hook');
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await enterPhone(tester, '9876543210');
    expect(find.text('WhatsApp codes aren’t available right now. Please try again later.'), findsOneWidget);
  });

  testWidgets('too_many_tries_is_explained', (tester) async {
    final auth = FakeAuthRepository()..sendFailure = const RateLimitedFailure();
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await enterPhone(tester, '9876543210');
    expect(find.text('Too many tries. Wait a minute and try again.'), findsOneWidget);
  });

  testWidgets('setup_requires_name_and_area_and_records_consents', (tester) async {
    final account = FakeAccountRepository();
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: account,
    );
    expect(find.byType(ProfileSetupScreen), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Choose your area.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '  Asha  ');
    await tester.tap(find.text('Choose your area'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patia').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send me order updates on WhatsApp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(ShellHome), findsOneWidget);
    expect(account.profile.displayName, 'Asha');
    expect(account.profile.areaId, 1);
    expect(account.profile.languageCode, 'en');
    expect(account.consentsRecorded, {'terms': true, 'privacy_policy': true, 'whatsapp_updates': false});
  });

  testWidgets('partner_without_shop_joins_with_invite_code', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: FakeAccountRepository(profile: onboardedProfile),
      role: AppRole.partner,
    );
    expect(find.byType(JoinShopScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'wrongcod');
    await tester.tap(find.text('Join shop'));
    await tester.pumpAndSettle();
    expect(find.text('That code isn’t valid for this number. Ask the owner for a new one.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'abcd2345');
    await tester.tap(find.text('Join shop'));
    await tester.pumpAndSettle();
    expect(find.byType(ShellHome), findsOneWidget);
  });

  testWidgets('customer_never_sees_join_shop', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: FakeAccountRepository(profile: onboardedProfile),
    );
    expect(find.byType(ShellHome), findsOneWidget);
  });

  testWidgets('profile_load_error_offers_retry', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile)..profileFailure = const NetworkFailure();
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: account,
    );
    expect(find.text('Couldn’t load your profile. Check your connection and try again.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ShellHome), findsOneWidget);
  });

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
  }

  testWidgets('log_out_asks_then_returns_to_sign_in', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: FakeAccountRepository(profile: onboardedProfile),
    );
    await openProfile(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    await tester.tap(find.text('Log out').last);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('delete_account_blocked_by_open_orders_says_why', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: FakeAccountRepository(profile: onboardedProfile, block: DeletionBlock.openOrders),
    );
    await openProfile(tester);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(find.text('You have orders in progress. Finish or cancel them first.'), findsOneWidget);
  });

  testWidgets('delete_account_schedules_and_can_be_cancelled', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile);
    await pumpApp(
      tester,
      auth: FakeAuthRepository(signedInAs: 'u1'),
      account: account,
    );
    await openProfile(tester);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(find.text('Your account will be deleted in 24 hours.'), findsOneWidget);
    expect(account.profile.deletionScheduled, isTrue);
    expect(find.text('Keep my account'), findsOneWidget);
    await tester.tap(find.text('Keep my account'));
    await tester.pumpAndSettle();
    expect(account.profile.deletionScheduled, isFalse);
    expect(find.text('Delete account'), findsOneWidget);
  });

  // Every new screen at 200 % text in all three languages: overflow throws.
  for (final lang in ['en', 'or', 'hi']) {
    testWidgets('sign_in_screens_fit_at_200_percent $lang', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final screen in [
        const SignInScreen(),
        const ConfirmPhoneScreen(),
        const ProfileSetupScreen(),
        const JoinShopScreen(),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              chatRepositoryProvider.overrideWithValue(chatFake),
              notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
              shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository(googleAvailable: true)),
              accountRepositoryProvider.overrideWithValue(FakeAccountRepository()),
            ],
            child: MaterialApp(
              locale: Locale(lang),
              supportedLocales: GysLocales.supported,
              localizationsDelegates: GysLocales.delegates,
              theme: AppTheme.light(Locale(lang)),
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType} $lang');
      }
    });
  }

  // ------------------------------------------------------------ Google (customer app, 2026-12-06)

  FakeAccountRepository googleNewcomer() => FakeAccountRepository(profile: const Profile(id: 'g1'));

  testWidgets('google_button_customer_app_only_and_only_when_configured', (tester) async {
    await pumpApp(tester, auth: FakeAuthRepository(googleAvailable: true), account: FakeAccountRepository());
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(GoogleLogo), findsOneWidget);

    await pumpApp(
      tester,
      auth: FakeAuthRepository(googleAvailable: true),
      account: FakeAccountRepository(),
      role: AppRole.partner,
    );
    expect(find.text('Continue with Google'), findsNothing);

    await pumpApp(tester, auth: FakeAuthRepository(), account: FakeAccountRepository());
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('google_closed_sheet_stays_on_sign_in', (tester) async {
    final auth = FakeAuthRepository(googleAvailable: true)..googleAccount = null;
    await pumpApp(tester, auth: auth, account: FakeAccountRepository());
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('google_then_confirm_mobile_then_setup_with_name_prefilled', (tester) async {
    final account = googleNewcomer();
    final auth = FakeAuthRepository(googleAvailable: true, googleName: 'Asha Google')
      ..onPhoneVerified = account.setPhone;
    await pumpApp(tester, auth: auth, account: account);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmPhoneScreen), findsOneWidget);
    expect(find.text('Confirm your mobile'), findsOneWidget);
    await enterPhone(tester, '9876543210');
    expect(auth.calls, contains('sendConfirm +919876543210'));
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();

    expect(auth.confirmedPhone, '+919876543210');
    expect(find.byType(ProfileSetupScreen), findsOneWidget);
    expect(find.text('Asha Google'), findsOneWidget);
  });

  testWidgets('google_mobile_in_use_links_google_to_that_account', (tester) async {
    final account = googleNewcomer();
    final auth = FakeAuthRepository(googleAvailable: true)
      ..takenPhones.add('+919876543210')
      ..onPhoneVerified = account.setPhone;
    await pumpApp(tester, auth: auth, account: account);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await enterPhone(tester, '9876543210');

    expect(find.text('This number already has a Dwaartak account'), findsOneWidget);
    await tester.tap(find.text('Verify and add Google'));
    await tester.pumpAndSettle();

    // Signed out of the empty Google account; straight to the code for the older one.
    expect(auth.calls, contains('switch +919876543210'));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('After this code, Google is added to your account.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pumpAndSettle();

    expect(auth.calls.last, 'link');
    expect(find.text('Google added. Next time, sign in either way.'), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
  });

  testWidgets('google_mobile_in_use_can_pick_another_number', (tester) async {
    final auth = FakeAuthRepository(googleAvailable: true)..takenPhones.add('+919876543210');
    await pumpApp(tester, auth: auth, account: googleNewcomer());
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await enterPhone(tester, '9876543210');
    await tester.tap(find.text('Use a different number'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm your mobile'), findsOneWidget);
    expect(auth.calls.where((c) => c.startsWith('switch')), isEmpty);
  });

  group('shop code sign-in', () {
    FakeAuthRepository staffAuth() =>
        FakeAuthRepository()..staffLogins[('K7M2QX', 'EMP-02', 'stitch-2026')] = 'u-staff';
    final team = FakeAccountRepository(
      profile: onboardedProfile,
      memberships: const [
        ShopMembership(partnerId: 'p1', shopName: 'Olga Tailors', role: 'staff', employeeCode: 'EMP-02'),
      ],
    );

    Future<void> openShopCode(WidgetTester tester, FakeAuthRepository auth) async {
      await pumpApp(tester, auth: auth, account: team, role: AppRole.partner);
      await tester.tap(find.text('Shop phone? Sign in with shop code'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in with shop code'), findsOneWidget);
    }

    Future<void> fill(WidgetTester tester, String code, String emp, String password) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), code);
      await tester.enterText(fields.at(1), emp);
      await tester.enterText(fields.at(2), password);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
    }

    testWidgets('customer sign-in has no shop code option', (tester) async {
      await pumpApp(tester, auth: FakeAuthRepository(), account: team);
      expect(find.text('Shop phone? Sign in with shop code'), findsNothing);
    });

    testWidgets('right code, EMP ID and password open the shop app', (tester) async {
      final auth = staffAuth();
      await openShopCode(tester, auth);
      await fill(tester, 'k7m2qx', 'emp-02', 'stitch-2026');
      expect(auth.calls, contains('signInWithShopCode'));
      expect(find.byType(ShellHome), findsOneWidget);
    });

    testWidgets('every miss gets the same message; the password stays hidden', (tester) async {
      final auth = staffAuth();
      await openShopCode(tester, auth);
      final password = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(password.obscureText, isTrue);
      await fill(tester, 'K7M2QX', 'EMP-02', 'wrong-pass');
      expect(find.text('Shop code, EMP ID or password is wrong.'), findsOneWidget);
      await fill(tester, 'K7M2QX', 'EMP-09', 'stitch-2026');
      expect(find.text('Shop code, EMP ID or password is wrong.'), findsOneWidget);
      expect(find.byType(ShellHome), findsNothing);
    });

    testWidgets('too many tries says to wait or use the mobile', (tester) async {
      final auth = staffAuth()..staffLoginLimited = true;
      await openShopCode(tester, auth);
      await fill(tester, 'K7M2QX', 'EMP-02', 'stitch-2026');
      expect(find.text('Too many tries. Wait 15 minutes, or sign in with your mobile.'), findsOneWidget);
    });
  });
}
