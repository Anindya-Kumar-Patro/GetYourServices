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

/// Section 6 step 2: a salon's price list (templates, length, who for),
/// booking settings (kind, seats, start-time gap) and shop details without
/// the tailor-only rows.
class _Saved implements LanguagePreference {
  new(this.code);

  final String code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> write(String c) async {}
}

const _salon = ShopMembership(
  partnerId: 'p1',
  shopName: 'Glow Salon',
  role: 'owner',
  employeeCode: 'EMP-01',
  status: ShopStatus.draft,
  vertical: 'beauty',
  shopKind: 'hair_salon',
);

const _salonList = PriceList(categories: [hairCategory, spaCategory], garments: salonTemplates);

/// Mon–Sat, 9 AM to 8 PM.
final List<OpeningHours> _week = [
  for (var d = 1; d <= 6; d++) OpeningHours(weekday: d, opensMinute: 9 * 60, closesMinute: 20 * 60),
];

FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopSetupRepository setup;
  late FakePriceListRepository prices;

  Future<void> pumpApp(WidgetTester tester, {String lang = 'en', PriceList list = _salonList}) async {
    setup = FakeShopSetupRepository()
      ..shop = ShopSettings(
        details: const ShopDetails(serves: ['men', 'women']),
        hours: _week,
        booking: const BookingSettings(shopKind: 'hair_salon'),
      );
    prices = FakePriceListRepository(list: list);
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
            (ref) async => const Ok(RemoteAppConfig(minVersion: '0.1.0', maintenanceMode: false)),
          ),
          appVersionProvider.overrideWith((ref) async => '0.1.0'),
          minimumSplashProvider.overrideWithValue(Duration.zero),
          languagePreferenceProvider.overrideWithValue(_Saved(lang)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          chatRepositoryProvider.overrideWithValue(chatFake),
          notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(profile: onboardedProfile, memberships: [_salon]),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(prices),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.pro', tabs: shopTabs, role: AppRole.partner),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openShopTab(WidgetTester tester) async {
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
  }

  /// Builds [f] if it's further down a lazy list, then scrolls it into view.
  Future<void> reveal(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(f, 200, scrollable: list, maxScrolls: 40);
    }
    await tester.ensureVisible(f.last);
    await tester.pumpAndSettle();
  }

  Future<void> tapFinder(WidgetTester tester, Finder f) async {
    // Let any toast from the last step go away so it can't cover the target.
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    await reveal(tester, f);
    await tester.tap(f.last);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) => tapFinder(tester, find.text(text));
  Future<void> tapChip(WidgetTester tester, String text) => tapFinder(tester, find.widgetWithText(AppChip, text));

  Future<void> type(WidgetTester tester, String label, String text) async {
    await reveal(tester, find.widgetWithText(AppTextField, label));
    final field = find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextField)).last;
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> openServiceForm(WidgetTester tester) async {
    await openShopTab(tester);
    await tapText(tester, 'Price list');
    await tapText(tester, 'Add a service');
  }

  testWidgets('a template fills name, length and who it is for; the salon sets the price', (tester) async {
    await pumpApp(tester);
    await openServiceForm(tester);
    expect(find.text('Days to finish'), findsNothing, reason: 'salons book by time, not ready days');
    expect(find.text('How many you take a day'), findsNothing);
    expect(find.widgetWithText(AppChip, 'Per kg'), findsNothing, reason: 'fixed or "from" only');

    await tapChip(tester, 'Female haircut');
    expect(find.descendant(of: find.byType(TextField), matching: find.text('Female haircut')), findsOneWidget);
    await reveal(tester, find.text('45 min'));
    expect(find.text('45 min'), findsOneWidget);
    await tester.tap(find.byTooltip('15 minutes more'));
    await tester.pumpAndSettle();
    expect(find.text('1 hour'), findsOneWidget);

    await type(tester, 'What’s included', 'Wash, cut and blow-dry.');
    await type(tester, 'Price', '500');
    await tapText(tester, 'Save');

    final s = prices.list.services.single;
    expect(s.draft.categoryId, 101);
    expect(s.draft.garmentTypeId, 201);
    expect(s.draft.customName, 'Female haircut');
    expect(s.draft.description, 'Wash, cut and blow-dry.');
    expect(s.draft.mode, PricingMode.fixed);
    expect(s.draft.pricePaise, 50000);
    expect(s.draft.durationMin, 60);
    expect(s.draft.audience, 'women');
    expect(find.text('₹500 · 1 hour · Women'), findsOneWidget);
  });

  testWidgets('own service: name, price and who it is for are asked for', (tester) async {
    await pumpApp(tester);
    await openServiceForm(tester);
    await tapText(tester, 'Save');
    expect(find.text('Choose one above or type a name.'), findsOneWidget);
    await reveal(tester, find.text('Choose who you serve.'));
    expect(find.text('Choose who you serve.'), findsOneWidget);
    expect(prices.list.services, isEmpty);

    await type(tester, 'Name customers see', 'Bridal hair styling');
    await tapChip(tester, 'Starting price');
    await type(tester, 'Price', '2500');
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('15 minutes more'));
      await tester.pump();
    }
    await tapChip(tester, 'Unisex');
    await tapText(tester, 'Save');
    final s = prices.list.services.single;
    expect(
      (s.draft.garmentTypeId, s.draft.mode, s.draft.durationMin, s.draft.audience),
      (null, PricingMode.from, 105, 'unisex'),
    );
    expect(find.text('from ₹2,500 · 1 h 45 min · Unisex'), findsOneWidget);
  });

  testWidgets('booking settings: seats, start-time gap with a preview, kind', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    expect(find.text('1 seat · every 30 min'), findsOneWidget);
    await tapText(tester, 'Booking settings');
    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.text('9:30 AM'), findsOneWidget);

    await tester.tap(find.byTooltip('One seat more'));
    await tester.pumpAndSettle();
    await tapChip(tester, '15 min');
    expect(find.text('9:15 AM'), findsOneWidget);
    await tapChip(tester, 'Other');
    await tester.tap(find.byTooltip('5 minutes more').last);
    await tester.pumpAndSettle();
    expect(find.text('20 min'), findsWidgets);
    await tapChip(tester, 'Beauty parlour');
    await tapText(tester, 'Save');

    expect(setup.calls, contains('saveBookingSettings p1 beauty_parlour 2 20'));
    expect(find.text('2 seats · every 20 min'), findsOneWidget);
  });

  testWidgets('shop details for a salon leave out home measurement, pickup and express', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    await tapText(tester, 'Shop details');
    await reveal(tester, find.text('Save'));
    expect(find.text('Home measurement'), findsNothing);
    expect(find.text('Express'), findsNothing);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('salon service form $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang);
        await openShopTab(tester);
        await tester.tap(find.byType(SettingsTile).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppButton).last);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppChip).at(2));
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/salon_service_form_$lang.png'));
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('booking settings $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang);
        await openShopTab(tester);
        final settings = find.byIcon(AppIcons.seats);
        await reveal(tester, settings);
        await tester.tap(settings);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/booking_settings_$lang.png'));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
