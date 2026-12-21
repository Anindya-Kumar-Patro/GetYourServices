import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_customer/main.dart';
import 'package:gys_customer/src/favourites.dart';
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

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeFavouritesRepository favourites;

  Future<void> pumpApp(WidgetTester tester, {String lang = 'en', Iterable<String> saved = const []}) async {
    favourites = FakeFavouritesRepository(saved: saved);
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
          locationServiceProvider.overrideWithValue(FakeLocationService()),
          locationPromptStoreProvider.overrideWithValue(FakeLocationPromptStore(wasAsked: true)),
          shopRepositoryProvider.overrideWithValue(FakeShopRepository()),
          favouritesRepositoryProvider.overrideWithValue(favourites),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: tabs),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The heart on [shop]'s card.
  Finder heartOn(String shop) => find.descendant(
    of: find.ancestor(of: find.text(shop), matching: find.byType(PartnerCard)),
    matching: find.byType(SaveToggle),
  );

  bool isSaved(WidgetTester tester, Finder heart) => tester.widget<SaveToggle>(heart).saved;

  Future<void> openSaved(WidgetTester tester) async {
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SavedShopsGroup));
    await tester.pumpAndSettle();
  }

  testWidgets('saves already made show as filled hearts on the cards', (tester) async {
    await pumpApp(tester, saved: ['s2']);
    expect(isSaved(tester, heartOn('Sparkle Laundry & Dry Clean')), isTrue);
    expect(isSaved(tester, heartOn('Maa Tarini Tailors')), isFalse);
  });

  testWidgets('the heart is a 48 dp toggle announced with its state', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, saved: ['s2']);
    expect(tester.getSize(heartOn('Maa Tarini Tailors')), const Size(48, 48));
    final node = tester.getSemantics(heartOn('Sparkle Laundry & Dry Clean'));
    expect(node.label, 'Saved');
    expect(node.flagsCollection.isToggled, Tristate.isTrue);
    expect(tester.getSemantics(heartOn('Maa Tarini Tailors')).label, 'Save shop');
    semantics.dispose();
  });

  testWidgets('tapping the heart on a card saves at once, before the server answers', (tester) async {
    await pumpApp(tester);
    favourites.gate = Completer<void>();
    await tester.tap(heartOn('Maa Tarini Tailors'));
    await tester.pump();
    expect(isSaved(tester, heartOn('Maa Tarini Tailors')), isTrue);
    expect(favourites.saved, isEmpty);
    favourites.gate!.complete();
    await tester.pumpAndSettle();
    expect(favourites.saved, ['s1']);
    // Tapping the card itself still opens the shop.
    await tester.tap(find.text('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    expect(find.text('Patia, Bhubaneswar'), findsOneWidget);
  });

  testWidgets('the shop page heart and the card heart stay in step', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    final pageHeart = find.descendant(of: find.byType(AppBar), matching: find.byType(SaveToggle));
    expect(isSaved(tester, pageHeart), isFalse);
    await tester.tap(pageHeart);
    await tester.pumpAndSettle();
    expect(isSaved(tester, pageHeart), isTrue);
    expect(favourites.calls, ['save s1']);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(isSaved(tester, heartOn('Maa Tarini Tailors')), isTrue);
  });

  testWidgets('a failed save turns the heart back off and says so', (tester) async {
    await pumpApp(tester);
    favourites.failure = const NetworkFailure();
    await tester.tap(heartOn('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    expect(isSaved(tester, heartOn('Maa Tarini Tailors')), isFalse);
    expect(find.text('Couldn’t save the shop. Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('a failed remove keeps the shop saved and says so', (tester) async {
    await pumpApp(tester, saved: ['s1']);
    favourites.failure = const NetworkFailure();
    await tester.tap(heartOn('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    expect(isSaved(tester, heartOn('Maa Tarini Tailors')), isTrue);
    expect(find.text('Couldn’t remove the shop. Try again.'), findsOneWidget);
  });

  testWidgets('Profile → Saved shops lists them newest save first', (tester) async {
    await pumpApp(tester, saved: ['s3', 's1']);
    await openSaved(tester);
    expect(find.widgetWithText(AppBar, 'Saved shops'), findsOneWidget);
    final cards = tester.widgetList<PartnerCard>(find.byType(PartnerCard)).map((c) => c.name);
    expect(cards, ['Sambalpuri Saree Ghar', 'Maa Tarini Tailors']);
  });

  testWidgets('removing a shop in the list hides it, and Undo brings it back in its place', (tester) async {
    await pumpApp(tester, saved: ['s3', 's1', 's2']);
    await openSaved(tester);
    await tester.tap(heartOn('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    expect(find.text('Maa Tarini Tailors'), findsNothing);
    expect(favourites.saved, ['s3', 's2']);
    expect(find.text('Removed from saved shops'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final cards = tester.widgetList<PartnerCard>(find.byType(PartnerCard)).map((c) => c.name);
    expect(cards, ['Sambalpuri Saree Ghar', 'Maa Tarini Tailors', 'Sparkle Laundry & Dry Clean']);
    expect(favourites.saved, contains('s1'));
  });

  testWidgets('no saved shops: an empty state that says how to save one', (tester) async {
    await pumpApp(tester);
    await openSaved(tester);
    expect(find.text('No saved shops yet'), findsOneWidget);
    expect(find.text('Tap the heart on a shop to keep it here for next time.'), findsOneWidget);
  });

  testWidgets('saved shops failing to load offers a retry', (tester) async {
    await pumpApp(tester, saved: ['s1']);
    favourites.failure = const NetworkFailure();
    await openSaved(tester);
    expect(find.text('Couldn’t load shops'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  testWidgets('save toggle: no settle-in motion when animations are off', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(const Locale('en')),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SaveToggle(saved: true, onChanged: (_) {}, saveLabel: 'Save shop', savedLabel: 'Saved'),
          ),
        ),
      ),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('saved shops $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang, saved: ['s1', 's3']);
        await openSaved(tester);
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/saved_shops_$lang.png'));
        }
      });
    }
  }
}
