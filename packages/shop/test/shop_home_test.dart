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

const _draft = ShopMembership(
  partnerId: 'p1',
  shopName: 'Olga Tailors',
  role: 'owner',
  employeeCode: 'EMP-01',
  status: ShopStatus.draft,
);

ShopMembership _with(ShopStatus status, {String role = 'owner', String? reason}) => ShopMembership(
  partnerId: 'p1',
  shopName: 'Olga Tailors',
  role: role,
  employeeCode: role == 'owner' ? 'EMP-01' : 'EMP-03',
  status: status,
  statusReason: reason,
);

/// Half the checklist done: hours, price list, front photo, 3 of 5 work photos.
List<SetupStep> _halfDone() => [
  for (final s in emptyChecklist())
    switch (s.item) {
      SetupItem.hours ||
      SetupItem.services ||
      SetupItem.frontPhoto => SetupStep(item: s.item, done: true, required: true),
      SetupItem.workPhotos => const SetupStep(
        item: SetupItem.workPhotos,
        done: false,
        required: true,
        have: 3,
        need: 5,
      ),
      _ => s,
    },
];

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopSetupRepository setup;

  Future<void> pumpApp(
    WidgetTester tester, {
    List<ShopMembership> shops = const [_draft],
    List<SetupStep>? steps,
    String lang = 'en',
  }) async {
    setup = FakeShopSetupRepository(steps: steps);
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
            FakeAccountRepository(profile: onboardedProfile, memberships: List.of(shops)),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(FakePriceListRepository()),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.pro', tabs: shopTabs, role: AppRole.partner),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> checklistTitles(WidgetTester tester) =>
      tester.widgetList<ChecklistTile>(find.byType(ChecklistTile)).map((t) => t.title).toList();

  testWidgets('a draft shop: the owner sees the setup checklist in order', (tester) async {
    await pumpApp(tester);
    expect(find.text('Finish setting up your shop'), findsOneWidget);
    expect(find.text('Setting up'), findsOneWidget);
    expect(find.text('0 of 8 done'), findsOneWidget);
    expect(checklistTitles(tester), [
      'Shop location',
      'Opening hours',
      'Price list',
      'Photo of the shop front',
      'Photo inside the shop',
      'Photos of your work',
      'Your ID proof',
      'Shop proof',
      'Partner agreement',
    ]);
    expect(setup.calls, ['checklist p1']);
  });

  testWidgets('checklist shows progress, counts and the optional location', (tester) async {
    await pumpApp(tester, steps: _halfDone());
    expect(find.text('3 of 8 done'), findsOneWidget);
    expect(find.text('3 of 5'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
    final hours = tester.widget<ChecklistTile>(find.widgetWithText(ChecklistTile, 'Opening hours'));
    expect(hours.done, isTrue);
  });

  testWidgets('checklist rows tell TalkBack whether each is done', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, steps: _halfDone());
    expect(tester.getSemantics(find.widgetWithText(ChecklistTile, 'Opening hours')).label, 'Opening hours, Done');
    expect(
      tester.getSemantics(find.widgetWithText(ChecklistTile, 'Photos of your work')).label,
      'Photos of your work, To do, 3 of 5',
    );
    semantics.dispose();
  });

  testWidgets('sent back: the admin reason shows above the checklist', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.rejected, reason: 'Shop front photo is blurred')]);
    expect(find.text('Some changes are needed'), findsOneWidget);
    expect(find.text('Changes needed'), findsOneWidget);
    expect(find.text('Reason from Dwaartak: Shop front photo is blurred'), findsOneWidget);
    expect(find.byType(ChecklistTile), findsNWidgets(9));
  });

  testWidgets('sent for approval: a calm note, no checklist', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.submitted)]);
    expect(find.text('We’re checking your shop'), findsOneWidget);
    expect(find.text('Sent for approval'), findsOneWidget);
    expect(find.byType(ChecklistTile), findsNothing);
    expect(setup.calls, isEmpty);
  });

  testWidgets('paused by admin: says so, with the reason', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.suspended, reason: 'Many late orders')]);
    expect(find.text('Your shop is paused'), findsOneWidget);
    expect(find.text('Reason from Dwaartak: Many late orders'), findsOneWidget);
  });

  testWidgets('live: the requests home, no checklist', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.live)]);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.byType(ChecklistTile), findsNothing);
  });

  testWidgets('staff of a shop being set up see a note, not the checklist', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.draft, role: 'staff')]);
    expect(find.text('The owner is setting up the shop. Requests show up here once it’s live.'), findsOneWidget);
    expect(find.byType(ChecklistTile), findsNothing);
    expect(setup.calls, isEmpty);
  });

  testWidgets('checklist failing to load offers a retry', (tester) async {
    setup = FakeShopSetupRepository();
    await pumpApp(tester);
    // Fail the next load, then pull to refresh.
    setup.failure = const NetworkFailure();
    await tester.fling(find.text('Olga Tailors'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load your checklist. Check your connection and try again.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(ChecklistTile), findsNWidgets(9));
  });

  testWidgets('two shops: pick one first, switch from Profile', (tester) async {
    await pumpApp(
      tester,
      shops: [
        _draft,
        const ShopMembership(partnerId: 'p2', shopName: 'Sparkle Laundry', role: 'staff', employeeCode: 'EMP-04'),
      ],
    );
    expect(find.text('Choose a shop'), findsOneWidget);
    expect(find.text('Owner · EMP-01'), findsOneWidget);
    expect(find.text('Staff · EMP-04'), findsOneWidget);
    await tester.tap(find.text('Sparkle Laundry'));
    await tester.pumpAndSettle();
    expect(find.byType(ShellHome), findsOneWidget);
    expect(find.text('No requests yet'), findsOneWidget);

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.text('Staff · EMP-04'), findsOneWidget);
    await tester.tap(find.text('Switch shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olga Tailors'));
    await tester.pumpAndSettle();
    expect(find.text('Finish setting up your shop'), findsOneWidget);
  });

  testWidgets('one shop: no picker and no Switch shop row', (tester) async {
    await pumpApp(tester, shops: [_with(ShopStatus.live)]);
    expect(find.text('Choose a shop'), findsNothing);
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.text('Owner · EMP-01'), findsOneWidget);
    expect(find.text('Switch shop'), findsNothing);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('shop setup home $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang, steps: _halfDone());
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_setup_$lang.png'));
        } else {
          // Every row reachable without overflow at 200 %.
          await tester.scrollUntilVisible(find.byType(ChecklistTile).last, 200);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
