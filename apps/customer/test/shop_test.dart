import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_customer/main.dart';
import 'package:gys_customer/src/reviews_screen.dart';
import 'package:gys_customer/src/shop_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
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

/// Monday 7 Dec 2026, 11:00 IST.
final _monday11 = DateTime.utc(2026, 12, 7, 5, 30);

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late List<Uri> launched;
  late bool launchWorks;

  setUp(() {
    launched = [];
    launchWorks = true;
  });

  /// Pumps the app and opens Maa Tarini's page from the home list.
  Future<void> openShop(
    WidgetTester tester, {
    String lang = 'en',
    FakeShopRepository? shops,
    FakeFavouritesRepository? favourites,
    DateTime? now,
    bool viaHome = true,
  }) async {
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
          bookingRepositoryProvider.overrideWithValue(FakeBookingRepository()),
          notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(FakeAccountRepository(profile: onboardedProfile)),
          discoveryRepositoryProvider.overrideWithValue(FakeDiscoveryRepository()),
          favouritesRepositoryProvider.overrideWithValue(favourites ?? FakeFavouritesRepository()),
          locationServiceProvider.overrideWithValue(FakeLocationService()),
          locationPromptStoreProvider.overrideWithValue(FakeLocationPromptStore(wasAsked: true)),
          shopRepositoryProvider.overrideWithValue(shops ?? FakeShopRepository()),
          nowProvider.overrideWithValue(() => now ?? _monday11),
          externalLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return launchWorks;
          }),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: tabs),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
  }

  // ------------------------------------------------------------------ status
  group('shopStatus', () {
    late AppLocalizations l;
    setUp(() async => l = await AppLocalizations.delegate.load(const Locale('en')));
    final shop = FakeShopRepository.sampleProfile;

    ShopProfile copy({bool accepting = true, List<ShopHoliday>? holidays, List<OpeningHours>? hours}) => ShopProfile(
      id: shop.id,
      name: shop.name,
      areaNames: shop.areaNames,
      cityNames: shop.cityNames,
      address: shop.address,
      lat: shop.lat,
      lng: shop.lng,
      acceptingRequests: accepting,
      holidays: holidays ?? shop.holidays,
      hours: hours ?? shop.hours,
    );

    test('open: says when it closes', () {
      expect(shopStatus(l, shop, _monday11).label, 'Open now · closes 8:30 PM');
    });
    test('before opening: opens today', () {
      expect(shopStatus(l, shop, DateTime.utc(2026, 12, 7, 2)).label, 'Closed · opens at 10:00 AM');
    });
    test('Saturday night: skips the closed Sunday', () {
      expect(shopStatus(l, shop, DateTime.utc(2026, 12, 12, 16)).label, 'Closed · opens Mon, 14 Dec, 10:00 AM');
    });
    test('on leave: until when', () {
      expect(shopStatus(l, shop, DateTime.utc(2026, 12, 24, 6)).label, 'On leave until Sat, 26 Dec');
    });
    test('a holiday tomorrow moves the next opening', () {
      final s = copy(
        holidays: [ShopHoliday(from: DateTime.utc(2026, 12, 8), to: DateTime.utc(2026, 12, 8))],
      );
      expect(shopStatus(l, s, DateTime.utc(2026, 12, 7, 16)).label, 'Closed · opens Wed, 9 Dec, 10:00 AM');
    });
    test('paused beats everything', () {
      expect(shopStatus(l, copy(accepting: false), _monday11).label, 'Not taking requests');
    });
    test('no hours at all', () {
      expect(shopStatus(l, copy(hours: const []), _monday11).label, 'Closed now');
    });
  });

  // ------------------------------------------------------------------ page
  testWidgets('a shop card opens its page: header, price list, hours, address, reviews', (tester) async {
    await openShop(tester);
    expect(find.byType(ShopScreen), findsOneWidget);
    expect(find.textContaining('Maa Tarini Tailors', findRichText: true), findsOneWidget);
    expect(find.text('Patia, Bhubaneswar'), findsOneWidget);
    expect(find.text('Open now · closes 8:30 PM'), findsOneWidget);
    expect(find.text('Replies to 92% · usually within 20 min'), findsOneWidget);
    expect(find.text('Book in the app, save 10%'), findsOneWidget);

    await scrollTo(tester, find.text('Home measurement'));
    expect(find.text('₹100 · within 5 km'), findsOneWidget);
    expect(find.text('+30% for a faster date'), findsOneWidget);
    await scrollTo(tester, find.text('ଓଡ଼ିଆ · हिन्दी · English'));
    expect(find.text('Women · Kids'), findsOneWidget);

    await scrollTo(tester, find.text('Blouse'));
    expect(find.text('from ₹450'), findsOneWidget);
    expect(find.text('4 days · Ready by Fri, 11 Dec · Express available'), findsOneWidget);
    await scrollTo(tester, find.text('On quote'));
    await scrollTo(tester, find.text('₹60 each'));

    await scrollTo(tester, find.text('Sun'));
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('On leave Thu, 24 Dec – Sat, 26 Dec · Family wedding'), findsOneWidget);

    await scrollTo(tester, find.text('See all 126 reviews'));
    expect(find.text('Reply from the shop'), findsOneWidget);
    expect(find.text('Thank you, see you for Raja!'), findsOneWidget);
    // Quick jobs are booked from the bar at the bottom (Section 5).
    expect(find.text('Book now'), findsOneWidget);
  });

  testWidgets('call, WhatsApp and directions open the right apps', (tester) async {
    await openShop(tester);
    await tester.tap(find.text('Call shop'));
    await tester.tap(find.text('WhatsApp shop'));
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(launched.map((u) => u.toString()), [
      'tel:+911234500001',
      'https://wa.me/911234500001',
      'https://www.google.com/maps/search/?api=1&query=20.3515%2C85.8231',
    ]);
  });

  testWidgets('a link nothing can open says so', (tester) async {
    launchWorks = false;
    await openShop(tester);
    await tester.tap(find.text('Directions'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t open that on this phone.'), findsOneWidget);
  });

  testWidgets('a shop without a phone shows directions only', (tester) async {
    final p = FakeShopRepository.sampleProfile;
    final noPhone = ShopProfile(
      id: 's1',
      name: p.name,
      areaNames: p.areaNames,
      cityNames: p.cityNames,
      address: p.address,
      lat: p.lat,
      lng: p.lng,
      acceptingRequests: true,
    );
    await openShop(
      tester,
      shops: FakeShopRepository(profiles: {'s1': noPhone}, allReviews: const []),
    );
    expect(find.text('Call shop'), findsNothing);
    expect(find.text('Directions'), findsOneWidget);
    expect(find.text('New on Dwaartak'), findsOneWidget);
    await scrollTo(tester, find.text('Reviews come from customers after a finished order.'));
  });

  testWidgets('a shop that is no longer live', (tester) async {
    await openShop(tester, shops: FakeShopRepository(profiles: const {}));
    expect(find.text('This shop isn’t available'), findsOneWidget);
  });

  testWidgets('a failed load offers retry', (tester) async {
    final shops = FakeShopRepository()..failure = const NetworkFailure();
    await openShop(tester, shops: shops);
    expect(find.text('Couldn’t load this shop'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Open now · closes 8:30 PM'), findsOneWidget);
  });

  testWidgets('see all reviews pages through every review', (tester) async {
    await openShop(tester);
    await scrollTo(tester, find.text('See all 126 reviews'));
    await tester.tap(find.text('See all 126 reviews'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewsScreen), findsOneWidget);
    final list = find.descendant(of: find.byType(ReviewsScreen), matching: find.byType(Scrollable));
    for (var i = 0; i < 4; i++) {
      await tester.drag(list, const Offset(0, -20000));
      await tester.pumpAndSettle();
    }
    // The oldest of the 25 sample reviews.
    expect(find.text('Thu, 24 Sep'), findsOneWidget);
  });

  // ------------------------------------------------------------------ report
  testWidgets('report: pick a reason, "something else" needs a note, sent once', (tester) async {
    final shops = FakeShopRepository();
    await openShop(tester, shops: shops);
    await scrollTo(tester, find.text('Report this shop'));
    await tester.tap(find.text('Report this shop'));
    await tester.pumpAndSettle();
    expect(find.text('What’s wrong?'), findsOneWidget);
    expect(tester.widget<AppButton>(find.widgetWithText(AppButton, 'Send report')).onPressed, isNull);

    await tester.tap(find.text('Something else'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('Tell us what’s wrong'), findsWidgets);
    expect(shops.reports, isEmpty);

    await tester.enterText(find.byType(TextField), 'Asked for money before the trial');
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('Thanks. Our team will look into it.'), findsOneWidget);
    expect(shops.reports.single.reason, ShopReportReason.other);
    expect(shops.reports.single.note, 'Asked for money before the trial');
    await tester.pump(const Duration(seconds: 5)); // let the toast go
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report this shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wrong prices or details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('You’ve already reported this shop. We’re looking into it.'), findsOneWidget);
    expect(shops.reports, hasLength(1));
  });

  testWidgets('report: offline keeps the sheet and the note', (tester) async {
    final shops = FakeShopRepository();
    await openShop(tester, shops: shops);
    await scrollTo(tester, find.text('Report this shop'));
    await tester.tap(find.text('Report this shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Closed or wrong address'));
    await tester.enterText(find.byType(TextField), 'Shutter down for a week');
    shops.failure = const NetworkFailure();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('What’s wrong?'), findsOneWidget);
    expect(find.text('Shutter down for a week'), findsOneWidget);
  });

  // ------------------------------------------------------------------ goldens
  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('shop page $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openShop(tester, lang: lang);
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_$lang.png'));
        }
        // Every section lays out without overflow.
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -6000));
        await tester.pumpAndSettle();
        if (scale == 1 && lang == 'en') {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_en_bottom.png'));
        }
      });
    }
  }

  testWidgets('report sheet golden', (tester) async {
    await openShop(tester);
    await scrollTo(tester, find.text('Report this shop'));
    await tester.tap(find.text('Report this shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fake shop or someone else’s photos'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/report_en.png'));
  });
}
