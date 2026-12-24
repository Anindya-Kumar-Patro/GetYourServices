import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:gys_test_support/gys_test_support.dart' show goldenScale;
import 'package:material_ui/material_ui.dart';

class _Saved implements LanguagePreference {
  new(this.code);

  final String code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> write(String c) async {}
}

/// Patia's door (the fixture area centre is 20.3545, 85.8195).
const _atPatia = LocationFound(20.3551, 85.8199);

/// Nayapalli, about 7 km from Patia's centre.
const _atNayapalli = LocationFound(20.2961, 85.8106);

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopSetupRepository setup;
  late FakeAccountRepository account;
  late FakeLocationService location;

  /// [verticals]: what `app_config` shows. Tailoring is hidden in the app
  /// for now; the tailor tests switch it back on.
  Future<void> pumpApp(
    WidgetTester tester, {
    String lang = 'en',
    LocationResult spot = _atPatia,
    List<String> verticals = const ['beauty', 'clothing'],
  }) async {
    account = FakeAccountRepository(profile: onboardedProfile);
    setup = FakeShopSetupRepository()
      ..onCreated = (id, shop) => account.addMembership(
        ShopMembership(
          partnerId: id,
          shopName: shop.name,
          role: 'owner',
          employeeCode: 'EMP-01',
          status: ShopStatus.draft,
        ),
      );
    location = FakeLocationService()..precise = spot;
    tester.view
      ..physicalSize = const Size(390 * 2, 844 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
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
            (ref) async =>
                Ok(RemoteAppConfig(minVersion: '0.1.0', maintenanceMode: false, visibleVerticals: verticals)),
          ),
          appVersionProvider.overrideWith((ref) async => '0.1.0'),
          minimumSplashProvider.overrideWithValue(Duration.zero),
          languagePreferenceProvider.overrideWithValue(_Saved(lang)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          chatRepositoryProvider.overrideWithValue(chatFake),
          notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(account),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          discoveryRepositoryProvider.overrideWithValue(
            FakeDiscoveryRepository(
              categories: [...FakeDiscoveryRepository.categoryList, ...FakeDiscoveryRepository.beautyCategoryList],
            ),
          ),
          locationServiceProvider.overrideWithValue(location),
        ],
        child: GysShellApp(
          title: 'Test',
          packageName: 'in.dwaartak.pro',
          tabs: shopTabs,
          role: AppRole.partner,
          registerShop: (_) => const RegisterShopScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The form's own list (a lazy ListView: rows far off screen aren't built).
  Finder form() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

  /// Scrolls the form until [f] is built and on screen ([up] for rows above).
  Future<void> reveal(WidgetTester tester, Finder f, {bool up = false}) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(f, up ? -200 : 200, scrollable: form(), maxScrolls: 40);
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder f, {bool up = false}) async {
    await reveal(tester, f, up: up);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    final field = find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextField));
    await reveal(tester, field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> openRegister(WidgetTester tester) async {
    await tester.tap(find.text('I own a shop'));
    await tester.pumpAndSettle();
  }

  Future<void> fillRequired(WidgetTester tester) async {
    await type(tester, 'Shop name', 'Maa Tarini Tailors');
    await tapVisible(tester, find.widgetWithText(AppChip, 'Tailor or laundry'));
    await tapVisible(tester, find.widgetWithText(AppChip, 'Tailoring'));
    await tapVisible(tester, find.text('Choose the shop’s area'));
    await tester.tap(find.text('Patia').last);
    await tester.pumpAndSettle();
    await type(tester, 'Shop address', 'Shop 4, Patia Square');
  }

  Future<void> create(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(AppButton, 'Create shop'));
    await tester.pumpAndSettle();
  }

  testWidgets('no shop yet: register or join', (tester) async {
    await pumpApp(tester);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('I own a shop'), findsOneWidget);
    await tester.tap(find.text('I work at a shop'));
    await tester.pumpAndSettle();
    expect(find.text('Join your shop'), findsOneWidget);
    // Register is offered, so the "coming soon" note is gone.
    expect(find.textContaining('next update'), findsNothing);
    await tester.tap(find.byType(FormBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('registering a shop at the shop: saves everything and opens its Home', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await fillRequired(tester);
    await tapVisible(tester, find.widgetWithText(AppChip, 'Alterations'), up: true);
    await type(tester, 'Landmark (optional)', 'Opposite the bus stand');
    await tapVisible(tester, find.text('I’m at the shop: use this spot'));
    expect(find.text('Location set'), findsOneWidget);
    expect(find.textContaining('km from'), findsNothing);
    await type(tester, 'Shop phone (optional)', '06742555123');
    await create(tester);

    final shop = setup.created.single;
    expect(shop.name, 'Maa Tarini Tailors');
    expect(shop.areaId, 1);
    expect(shop.address, 'Shop 4, Patia Square');
    expect(shop.categoryIds, [1, 2]);
    expect(shop.landmark, 'Opposite the bus stand');
    expect((shop.lat, shop.lng), (_atPatia.lat, _atPatia.lng));
    expect(shop.phone, '+916742555123', reason: 'the landline 0 is dropped');
    expect(shop.shopKind, isNull, reason: 'a tailor has no salon kind');
    expect(shop.serves, isEmpty);
    expect(location.askedPrecise, 1);
    // Straight to the new shop's checklist.
    expect(find.byType(ShellHome), findsOneWidget);
    expect(find.text('Finish setting up your shop'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  testWidgets('not at the shop: registers without a location (area centre for now)', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await fillRequired(tester);
    await create(tester);
    final shop = setup.created.single;
    expect((shop.lat, shop.lng, shop.landmark, shop.phone), (null, null, null, null));
    expect(location.askedPrecise, 0);
  });

  testWidgets('missing details are pointed out and nothing is sent', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await create(tester);
    expect(find.text('Enter your shop’s name.'), findsOneWidget);
    expect(find.text('Choose what kind of shop it is.'), findsOneWidget);
    expect(find.text('Choose your area.'), findsOneWidget);
    expect(find.text('Enter the shop’s address.'), findsOneWidget);
    expect(setup.created, isEmpty);
  });

  testWidgets('a salon: kind, who it serves, beauty categories only', (tester) async {
    await pumpApp(tester, verticals: const ['beauty']);
    await openRegister(tester);
    expect(find.widgetWithText(AppChip, 'Tailor or laundry'), findsNothing, reason: 'tailoring is hidden');
    await type(tester, 'Shop name', 'Glow Salon');
    await tapVisible(tester, find.widgetWithText(AppChip, 'Hair salon'));
    expect(find.widgetWithText(AppChip, 'Tailoring'), findsNothing, reason: 'a salon only sees beauty categories');
    await tapVisible(tester, find.widgetWithText(AppChip, 'Hair'));
    await tapVisible(tester, find.text('Choose the shop’s area'));
    await tester.tap(find.text('Patia').last);
    await tester.pumpAndSettle();
    await type(tester, 'Shop address', 'Plot 4, Patia');
    await create(tester);
    await reveal(tester, find.text('Choose who you serve.'), up: true);
    expect(find.text('Choose who you serve.'), findsOneWidget);
    expect(setup.created, isEmpty);
    await tapVisible(tester, find.widgetWithText(AppChip, 'Unisex'), up: true);
    await create(tester);
    final shop = setup.created.single;
    expect(shop.shopKind, 'hair_salon');
    expect(shop.serves, ['men', 'women']);
    expect(shop.categoryIds, [101]);
  });

  testWidgets('switching from salon to tailor drops the salon categories', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await tapVisible(tester, find.widgetWithText(AppChip, 'Beauty parlour'));
    await tapVisible(tester, find.widgetWithText(AppChip, 'Skin'));
    await tapVisible(tester, find.widgetWithText(AppChip, 'Tailor or laundry'), up: true);
    expect(find.widgetWithText(AppChip, 'Skin'), findsNothing);
    expect(find.text('Who do you serve?'), findsNothing);
  });

  testWidgets('a short shop phone is refused', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await fillRequired(tester);
    await type(tester, 'Shop phone (optional)', '98765');
    await create(tester);
    expect(find.text('Enter a 10-digit phone number.'), findsOneWidget);
    expect(setup.created, isEmpty);
  });

  testWidgets('a spot far from the chosen area asks "are you at the shop?"', (tester) async {
    await pumpApp(tester, spot: _atNayapalli);
    await openRegister(tester);
    await fillRequired(tester);
    await tapVisible(tester, find.text('I’m at the shop: use this spot'));
    expect(find.textContaining('km from Patia. Are you at the shop?'), findsOneWidget);
    // A warning, not a block.
    await create(tester);
    expect(setup.created, hasLength(1));
  });

  testWidgets('approximate location only: explains Precise location and opens Settings', (tester) async {
    await pumpApp(tester, spot: const LocationMissing(LocationProblem.imprecise));
    await openRegister(tester);
    await tapVisible(tester, find.text('I’m at the shop: use this spot'));
    expect(find.textContaining('Turn on Precise location'), findsOneWidget);
    await tapVisible(tester, find.text('Open settings'));
    expect(location.openedSettingsFor, LocationProblem.imprecise);
  });

  testWidgets('creating fails: says so and keeps everything typed', (tester) async {
    await pumpApp(tester);
    await openRegister(tester);
    await fillRequired(tester);
    setup.failure = const NetworkFailure();
    await create(tester);
    expect(find.text('Couldn’t create the shop. Check your connection and try again.'), findsOneWidget);
    await reveal(tester, find.text('Maa Tarini Tailors'), up: true);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
    await create(tester);
    expect(setup.created, hasLength(1));
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('register shop $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang, verticals: const ['beauty']);
        await tester.tap(find.byType(SettingsTile).first);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/register_shop_$lang.png'));
        } else {
          // The last field (shop phone), in any language.
          final phone = find.byWidgetPredicate((w) => w is AppTextField && w.keyboardType == TextInputType.phone);
          await tester.scrollUntilVisible(phone, 300, scrollable: form());
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
