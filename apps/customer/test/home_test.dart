import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_customer/main.dart';
import 'package:gys_customer/src/results_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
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

// Near Ram Mandir, Saheed Nagar.
const _saheedNagarFix = LocationFound(20.2880, 85.8430);

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  Future<void> pumpHome(
    WidgetTester tester, {
    String lang = 'en',
    bool online = true,
    FakeAccountRepository? account,
    FakeDiscoveryRepository? discovery,
    FakeLocationService? location,
    FakeLocationPromptStore? prompt,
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
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
          chatRepositoryProvider.overrideWithValue(chatFake),
          bookingRepositoryProvider.overrideWithValue(FakeBookingRepository()),
          notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
          shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(account ?? FakeAccountRepository(profile: onboardedProfile)),
          discoveryRepositoryProvider.overrideWithValue(discovery ?? FakeDiscoveryRepository()),
          favouritesRepositoryProvider.overrideWithValue(FakeFavouritesRepository()),
          locationServiceProvider.overrideWithValue(location ?? FakeLocationService()),
          // Default: asked before and not granted, so nothing pops up.
          locationPromptStoreProvider.overrideWithValue(prompt ?? FakeLocationPromptStore(wasAsked: true)),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: tabs),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('customer home $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, lang: lang, online: lang != 'hi');
        expect(find.byType(ShellHome), findsOneWidget);
        // Every tab renders without overflow; end on Home.
        for (var i = tabs.length - 1; i >= 0; i--) {
          await tester.tap(find.byType(NavigationDestination).at(i));
          await tester.pumpAndSettle();
        }
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_$lang.png'));
        }
      });
    }
  }

  testWidgets('home: three tabs, location line, search bar, four shortcuts, shops near you', (tester) async {
    await pumpHome(tester);
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('Search'), findsNothing);
    expect(find.text('Patia'), findsWidgets);
    expect(find.text('Bhubaneswar'), findsOneWidget);
    expect(find.text('Search tailors, laundry, shoe care…'), findsOneWidget);
    for (final label in ['Tailoring', 'Laundry', 'Shoe laundry', 'More']) {
      expect(find.widgetWithText(CategoryShortcut, label), findsOneWidget, reason: label);
    }
    expect(find.text('Shops near you'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
    expect(find.text('Patia · 300 m'), findsOneWidget);
    expect(find.text('Replies to 92% · usually within 20 min'), findsOneWidget);
    // A shop with no history yet, and one that is closed.
    await tester.scrollUntilVisible(find.text('Sambalpuri Saree Ghar'), 200);
    expect(find.text('New on Dwaartak'), findsOneWidget);
    expect(find.text('Closed now'), findsOneWidget);
  });

  testWidgets('first launch asks for location once and snaps to the nearest area', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile);
    final discovery = FakeDiscoveryRepository();
    final location = FakeLocationService(_saheedNagarFix);
    final prompt = FakeLocationPromptStore();
    await pumpHome(tester, account: account, discovery: discovery, location: location, prompt: prompt);

    expect(location.asked, 1);
    expect(prompt.wasAsked, isTrue);
    expect(account.savedAreas, [2]);
    expect(find.text('Showing shops near Saheed Nagar'), findsOneWidget);
    expect(discovery.queries.last.areaId, 2);
  });

  testWidgets('later launches re-detect quietly only when permission is granted', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile);
    final location = FakeLocationService(_saheedNagarFix);
    await pumpHome(tester, account: account, location: location);
    expect(location.asked, 1);
    expect(account.savedAreas, [2]);
  });

  testWidgets('later launches never prompt when permission was refused', (tester) async {
    final location = FakeLocationService();
    await pumpHome(tester, location: location);
    expect(location.asked, 0);
  });

  testWidgets('"don\'t ask again" shows why, with Open settings', (tester) async {
    final location = FakeLocationService(const LocationMissing(LocationProblem.deniedForever));
    await pumpHome(tester, location: location, prompt: FakeLocationPromptStore());
    expect(find.text('Location is off for Dwaartak. Pick your area, or allow it in Settings.'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    expect(location.openedSettingsFor, LocationProblem.deniedForever);
  });

  testWidgets('outside the city: says so and keeps the chosen area', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile);
    // Cuttack.
    await pumpHome(
      tester,
      account: account,
      location: FakeLocationService(const LocationFound(20.4625, 85.8830)),
      prompt: FakeLocationPromptStore(),
    );
    expect(find.text('You seem to be outside Bhubaneswar. Pick an area to browse shops.'), findsOneWidget);
    expect(account.savedAreas, isEmpty);
  });

  testWidgets('the area sheet changes the area; "use my location" detects it', (tester) async {
    final account = FakeAccountRepository(profile: onboardedProfile);
    final location = FakeLocationService(); // not granted: no re-detect on launch
    await pumpHome(tester, account: account, location: location);
    Finder inSheet(String text) => find.descendant(of: find.byType(AreaPickerSheet), matching: find.text(text));

    await tester.tap(find.text('Bhubaneswar'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Saheed Nagar'));
    await tester.pumpAndSettle();
    expect(account.savedAreas, [2]);

    location.result = const LocationFound(20.3530, 85.8180); // KIIT Square, Patia
    await tester.tap(find.text('Bhubaneswar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(location.asked, 1);
    expect(account.savedAreas, [2, 1]);
    expect(find.text('Showing shops near Patia'), findsOneWidget);
  });

  testWidgets('More lists every service; a service opens its results', (tester) async {
    final discovery = FakeDiscoveryRepository();
    await pumpHome(tester, discovery: discovery);
    await tester.tap(find.widgetWithText(CategoryShortcut, 'More'));
    await tester.pumpAndSettle();
    expect(find.text('All services'), findsOneWidget);
    await tester.tap(find.widgetWithText(CategoryShortcut, 'Fabric & handloom'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(discovery.queries.last.categoryId, 6);
    expect(find.text('Sambalpuri Saree Ghar'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsNothing);
  });

  testWidgets('search: matches, and a friendly empty result', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Search tailors, laundry, shoe care…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'sparkle');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Sparkle Laundry & Dry Clean'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No shops match “zzz”'), findsOneWidget);
  });

  testWidgets('a failed load offers retry', (tester) async {
    final discovery = FakeDiscoveryRepository()..failure = const NetworkFailure();
    await pumpHome(tester, discovery: discovery);
    expect(find.text('Couldn’t load shops'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  Future<void> openResults(WidgetTester tester) async {
    await tester.tap(find.text('Search tailors, laundry, shoe care…'));
    await tester.pumpAndSettle();
  }

  testWidgets('shop cards show no "from ₹" price', (tester) async {
    await pumpHome(tester);
    expect(find.textContaining('₹'), findsNothing);
  });

  testWidgets('sort: the sheet changes the order and the chip says so', (tester) async {
    final discovery = FakeDiscoveryRepository();
    await pumpHome(tester, discovery: discovery);
    await openResults(tester);
    expect(find.text('Sort: Recommended'), findsOneWidget);

    await tester.tap(find.text('Sort: Recommended'));
    await tester.pumpAndSettle();
    expect(find.text('Sort by'), findsOneWidget);
    await tester.tap(find.text('Most on time'));
    await tester.pumpAndSettle();
    expect(find.text('Sort: Most on time'), findsOneWidget);
    expect(discovery.queries.last.filters.sort, ShopSort.onTime);
    // Sparkle (98%) now comes before Maa Tarini (96%).
    expect(
      tester.getTopLeft(find.text('Sparkle Laundry & Dry Clean')).dy,
      lessThan(tester.getTopLeft(find.text('Maa Tarini Tailors')).dy),
    );
  });

  testWidgets('filters: apply, count on the chip, clear', (tester) async {
    final discovery = FakeDiscoveryRepository();
    await pumpHome(tester, discovery: discovery);
    await openResults(tester);

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pickup & drop'));
    await tester.tap(find.text('4.0+'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show shops'));
    await tester.pumpAndSettle();

    expect(find.text('Filters · 2'), findsOneWidget);
    expect(discovery.queries.last.filters, const ShopFilters(pickup: true, minRating: 4));
    expect(find.text('Sparkle Laundry & Dry Clean'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsNothing);

    await tester.tap(find.text('Filters · 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show shops'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  testWidgets('filters: closing the sheet changes nothing', (tester) async {
    final discovery = FakeDiscoveryRepository();
    await pumpHome(tester, discovery: discovery);
    await openResults(tester);
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open now'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    expect(discovery.queries.last.filters, ShopFilters.none);
  });

  testWidgets('filters with no match say so', (tester) async {
    await pumpHome(tester);
    await openResults(tester);
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home measurement'));
    await tester.tap(find.text('Express'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show shops'));
    await tester.pumpAndSettle();
    expect(find.text('No shops match these filters'), findsOneWidget);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('filters sheet $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, lang: lang);
        await tester.tap(find.byIcon(AppIcons.search).first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byIcon(AppIcons.tune));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(AppIcons.tune));
        await tester.pumpAndSettle();
        expect(
          find.text(lang == 'en' ? 'Show shops' : (lang == 'or' ? 'ଦୋକାନ ଦେଖନ୍ତୁ' : 'दुकानें दिखाएँ')),
          findsOneWidget,
        );
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/filters_$lang.png'));
        }
      });
    }
  }
}
