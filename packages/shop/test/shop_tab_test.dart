import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:gys_shop/src/hours.dart';
import 'package:gys_shop/src/leave.dart';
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

ShopMembership _shop({String role = 'owner'}) => ShopMembership(
  partnerId: 'p1',
  shopName: 'Olga Tailors',
  role: role,
  employeeCode: role == 'owner' ? 'EMP-01' : 'EMP-03',
  status: ShopStatus.draft,
);

final DateTime _today = todayInIndia();
DateTime _day(int fromToday) => _today.add(Duration(days: fromToday));

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopSetupRepository setup;
  late FakeShopFeesRepository fees;
  final launched = <Uri>[];
  DateTimeRange? nextRange;

  Future<void> pumpApp(
    WidgetTester tester, {
    String role = 'owner',
    String lang = 'en',
    ShopSettings? shop,
    List<FeeMonth> feeMonths = const [],
  }) async {
    setup = FakeShopSetupRepository();
    fees = FakeShopFeesRepository(feeMonths);
    launched.clear();
    if (shop != null) setup.shop = shop;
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
            FakeAccountRepository(
              profile: onboardedProfile,
              memberships: [_shop(role: role)],
            ),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          pickDateRangeProvider.overrideWithValue((context, first, initial) async => nextRange),
          shopFeesRepositoryProvider.overrideWithValue(fees),
          externalLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(FakePriceListRepository()),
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

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text).last;
    await reveal(tester, find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    await reveal(tester, find.widgetWithText(AppTextField, label));
    final field = find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextField)).last;
    await tester.enterText(field, text);
    await tester.pump();
  }

  group('Monthly fee', () {
    FeeMonth month(int m, FeeStatus status, {String? upi = 'dwaartak@okaxis'}) =>
        FeeMonth(month: DateTime.utc(2026, m), amountPaise: 9900, status: status, upiId: upi);

    testWidgets('owner sees what is due and pays a month by UPI', (tester) async {
      await pumpApp(tester, feeMonths: [month(12, FeeStatus.due), month(11, FeeStatus.due), month(10, FeeStatus.paid)]);
      await openShopTab(tester);
      await reveal(tester, find.text('Monthly fee'));
      expect(find.text('₹198 due'), findsOneWidget);
      await tapText(tester, 'Monthly fee');
      expect(find.textContaining('with no commission on your orders'), findsOneWidget);
      expect(find.text('Due'), findsNWidgets(2));
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Pay ₹99 by UPI'), findsNWidgets(2), reason: 'only due months can be paid');
      await tester.tap(find.text('Pay ₹99 by UPI').first);
      await tester.pumpAndSettle();
      final link = launched.single;
      expect(link.scheme, 'upi');
      expect(link.queryParameters['pa'], 'dwaartak@okaxis');
      expect(link.queryParameters['am'], '99.00');
      expect(link.queryParameters['tn'], contains('Dec 2026'));
      expect(find.textContaining('marks it paid when the money arrives'), findsOneWidget);
    });

    testWidgets('no UPI ID yet: no pay button, Dwaartak will say how', (tester) async {
      await pumpApp(tester, feeMonths: [month(12, FeeStatus.due, upi: null)]);
      await openShopTab(tester);
      await reveal(tester, find.text('Monthly fee'));
      await tapText(tester, 'Monthly fee');
      expect(find.textContaining('Pay ₹99'), findsNothing);
      expect(find.text('Dwaartak will tell you how to pay.'), findsOneWidget);
    });

    testWidgets('before the fee starts and when all is paid', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await reveal(tester, find.text('Monthly fee'));
      expect(find.text('Starts the month after you go live'), findsOneWidget);
      await tapText(tester, 'Monthly fee');
      expect(find.textContaining('Nothing to pay yet'), findsOneWidget);
    });

    testWidgets('all paid or waived says so', (tester) async {
      await pumpApp(tester, feeMonths: [month(12, FeeStatus.waived), month(11, FeeStatus.paid)]);
      await openShopTab(tester);
      await reveal(tester, find.text('Monthly fee'));
      expect(find.text('All paid'), findsOneWidget);
    });

    testWidgets('staff never see the fee', (tester) async {
      await pumpApp(tester, role: 'staff', feeMonths: [month(12, FeeStatus.due)]);
      await openShopTab(tester);
      expect(find.text('Monthly fee'), findsNothing);
    });
  });

  group('Shop tab', () {
    testWidgets('a new shop: details, hours and leave, each not set yet', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      expect(find.text('Shop details'), findsOneWidget);
      expect(find.text('Not filled in yet'), findsOneWidget);
      expect(find.text('Opening hours'), findsOneWidget);
      expect(find.text('Not set'), findsOneWidget);
      expect(find.text('Holidays and leave'), findsOneWidget);
      expect(find.text('No holidays or leave planned'), findsOneWidget);
    });

    testWidgets('staff see a note instead of the editors', (tester) async {
      await pumpApp(tester, role: 'staff');
      await openShopTab(tester);
      expect(find.text('Only the owner or a manager can change the shop’s details.'), findsOneWidget);
      expect(find.text('Shop details'), findsNothing);
      expect(setup.calls.where((c) => c.startsWith('profile')), isEmpty);
    });

    testWidgets('load failure offers a retry', (tester) async {
      await pumpApp(tester);
      setup.failure = const NetworkFailure();
      await openShopTab(tester);
      expect(find.text('Couldn’t load your shop’s details.'), findsOneWidget);
      await tapText(tester, 'Try again');
      expect(find.text('Shop details'), findsOneWidget);
    });
  });

  group('Shop details', () {
    testWidgets('saves languages, who the shop makes for and home measurement', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      await type(tester, 'About your shop', 'Blouses since 1998');
      await tapText(tester, 'ଓଡ଼ିଆ');
      await tapText(tester, 'English');
      await tapText(tester, 'Women');
      await tapText(tester, 'Home measurement');
      // Switched on: radius required.
      await tapText(tester, 'Save');
      expect(find.text('Enter 1 to 50 km.'), findsOneWidget);
      expect(setup.calls.where((c) => c.startsWith('saveDetails')), isEmpty);

      await type(tester, 'How far you go', '5');
      await type(tester, 'Fee for the visit', '100');
      await tapText(tester, 'Save');
      final d = setup.shop.details;
      expect(d.description, 'Blouses since 1998');
      expect(d.languages, ['or', 'en']);
      expect(d.serves, ['women']);
      expect(d.homeMeasurement, const ShopReach(enabled: true, radiusKm: 5, feePaise: 10000));
      expect(d.pickup.enabled, isFalse);
      expect(d.expressEnabled, isFalse);
      // Back on the tab, which read the shop again.
      expect(find.text('Shop details saved'), findsOneWidget);
      expect(find.text('ଓଡ଼ିଆ · English · Women'), findsOneWidget);
    });

    testWidgets('express needs a surcharge of 0 to 200 %', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      await tapText(tester, 'Express');
      await type(tester, 'Extra charge for express', '250');
      await tapText(tester, 'Save');
      expect(find.text('Enter 0 to 200 %.'), findsOneWidget);
      await type(tester, 'Extra charge for express', '50');
      await tapText(tester, 'Save');
      expect(setup.shop.details.expressEnabled, isTrue);
      expect(setup.shop.details.expressSurchargePct, 50);
    });

    testWidgets('the owner sets the app discount, 0 to 30 %', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      await type(tester, 'App booking discount', '31');
      await tapText(tester, 'Save');
      expect(find.text('Enter 0 to 30.'), findsOneWidget);
      expect(setup.calls.where((c) => c.startsWith('setAppDiscount')), isEmpty);
      await type(tester, 'App booking discount', '15');
      await tapText(tester, 'Save');
      expect(setup.calls, contains('setAppDiscount p1 15'));
      expect(setup.shop.details.appDiscountPct, 15);
    });

    testWidgets('a manager does not see the discount', (tester) async {
      await pumpApp(tester, role: 'manager');
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      expect(find.widgetWithText(AppTextField, 'App booking discount'), findsNothing);
      await tapText(tester, 'Women');
      await tapText(tester, 'Save');
      expect(setup.calls.where((c) => c.startsWith('setAppDiscount')), isEmpty);
    });

    testWidgets('leaving with unsaved changes asks first', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      await type(tester, 'About your shop', 'Something');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.text('Something'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Discard');
      expect(find.text('Not filled in yet'), findsOneWidget);
      expect(setup.calls.where((c) => c.startsWith('saveDetails')), isEmpty);
    });

    testWidgets('a failed save keeps the form and says so', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Shop details');
      await tapText(tester, 'Women');
      setup.failure = const NetworkFailure();
      await tapText(tester, 'Save');
      expect(find.text('Couldn’t save. Check your connection and try again.'), findsOneWidget);
      expect(find.text('Who you make for'), findsOneWidget);
    });
  });

  group('Opening hours', () {
    testWidgets('open Monday with a lunch break, copy it to Tuesday, save', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Opening hours');
      expect(find.text('Closed'), findsNWidgets(7));

      await tapText(tester, 'Monday');
      expect(find.text('Hours on Monday'), findsOneWidget);
      await tapText(tester, 'Open on this day');
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('8:00 PM'), findsOneWidget);
      await tapText(tester, 'Add a break');
      expect(find.text('2:30 PM'), findsOneWidget);
      expect(find.text('3:30 PM'), findsOneWidget);
      await tapText(tester, 'Tue');
      await tapText(tester, 'Done');

      expect(find.text('10:00 AM – 2:30 PM, 3:30 PM – 8:00 PM'), findsNWidgets(2));
      expect(find.text('Closed'), findsNWidgets(5));
      await tapText(tester, 'Save');
      expect(setup.calls, contains('saveHours p1 4'));
      expect(setup.shop.hours.first, const OpeningHours(weekday: 1, opensMinute: 600, closesMinute: 870));
      expect(find.text('Open 2 days a week'), findsOneWidget);
    });

    testWidgets('a week with no open day is not saved', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Opening hours');
      await tapText(tester, 'Save');
      expect(find.text('Open the shop on at least one day.'), findsOneWidget);
      expect(setup.calls.where((c) => c.startsWith('saveHours')), isEmpty);
    });

    testWidgets('closing a day that was open', (tester) async {
      await pumpApp(
        tester,
        shop: const ShopSettings(
          details: ShopDetails(),
          hours: [
            OpeningHours(weekday: 1, opensMinute: 600, closesMinute: 1200),
            OpeningHours(weekday: 7, opensMinute: 600, closesMinute: 780),
          ],
        ),
      );
      await openShopTab(tester);
      expect(find.text('Open 2 days a week'), findsOneWidget);
      await tapText(tester, 'Opening hours');
      await tapText(tester, 'Sunday');
      await tapText(tester, 'Open on this day');
      await tapText(tester, 'Done');
      await tapText(tester, 'Save');
      expect(setup.shop.hours, const [OpeningHours(weekday: 1, opensMinute: 600, closesMinute: 1200)]);
    });

    testWidgets('the Home checklist opens the hours editor', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'Opening hours');
      expect(find.text('When customers can visit. Add a break if you close for lunch.'), findsOneWidget);
    });

    test('add a break splits the day around its middle, else adds an evening', () {
      expect(withBreak([(600, 1200)]), [(600, 870), (930, 1200)]);
      expect(withBreak([(600, 720)]), [(600, 720), (780, 960)]);
      expect(withBreak([]), [(600, 1200)]);
    });
  });

  group('Holidays and leave', () {
    testWidgets('add three days with a note, then remove them', (tester) async {
      await pumpApp(tester);
      await openShopTab(tester);
      await tapText(tester, 'Holidays and leave');
      expect(find.text('No holidays or leave planned'), findsOneWidget);

      await tapText(tester, 'Add holiday or leave');
      await tapText(tester, 'Add');
      expect(find.text('Choose the dates'), findsNWidgets(2)); // button + error

      final from = _day(10);
      final to = _day(12);
      nextRange = DateTimeRange(
        start: DateTime(from.year, from.month, from.day),
        end: DateTime(to.year, to.month, to.day),
      );
      await tester.tap(find.widgetWithText(AppButton, 'Choose the dates'));
      await tester.pumpAndSettle();
      await type(tester, 'Note for customers (optional)', 'Raja festival');
      await tapText(tester, 'Add');
      expect(find.text('Leave added'), findsOneWidget);
      expect(find.text('Raja festival'), findsOneWidget);
      expect(setup.shop.leave.single.from, from);
      expect(setup.shop.leave.single.to, to);

      await tester.tap(find.byIcon(AppIcons.delete));
      await tester.pumpAndSettle();
      expect(find.text('Remove this leave?'), findsOneWidget);
      await tapText(tester, 'Remove');
      expect(find.text('Leave removed'), findsOneWidget);
      expect(find.text('No holidays or leave planned'), findsOneWidget);
    });

    testWidgets('overlapping or too long leave is refused before sending', (tester) async {
      await pumpApp(
        tester,
        shop: ShopSettings(
          details: const ShopDetails(),
          leave: [ShopLeave(id: 9, from: _day(5), to: _day(7))],
        ),
      );
      await openShopTab(tester);
      expect(find.text('1 coming up'), findsOneWidget);
      await tapText(tester, 'Holidays and leave');
      await tapText(tester, 'Add holiday or leave');

      DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
      nextRange = DateTimeRange(start: local(_day(6)), end: local(_day(9)));
      await tapText(tester, 'Choose the dates');
      expect(find.text('These days overlap leave you’ve already added.'), findsOneWidget);

      nextRange = DateTimeRange(start: local(_day(10)), end: local(_day(100)));
      await tester.tap(find.descendant(of: find.byType(AddLeaveSheet), matching: find.byType(AppButton)).first);
      await tester.pumpAndSettle();
      expect(find.text('Leave can be at most 90 days.'), findsOneWidget);
      await tapText(tester, 'Add');
      expect(setup.calls.where((c) => c.startsWith('addLeave')), isEmpty);
    });
  });

  for (final lang in ['en', 'or']) {
    testWidgets('shop tab and details form $lang', (tester) async {
      await pumpApp(
        tester,
        lang: lang,
        shop: const ShopSettings(
          details: ShopDetails(
            description: 'Blouses and kurtis since 1998',
            languages: ['or', 'hi'],
            serves: ['women', 'kids'],
            homeMeasurement: ShopReach(enabled: true, radiusKm: 5, feePaise: 10000),
          ),
          hours: [OpeningHours(weekday: 1, opensMinute: 600, closesMinute: 1230)],
        ),
      );
      await openShopTab(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_tab_$lang.png'));
      await tester.tap(find.byType(SettingsTile).at(2));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_details_$lang.png'));
    });
  }

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('hours editor $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(
          tester,
          lang: lang,
          shop: const ShopSettings(
            details: ShopDetails(),
            hours: [
              OpeningHours(weekday: 1, opensMinute: 600, closesMinute: 810),
              OpeningHours(weekday: 1, opensMinute: 960, closesMinute: 1230),
              OpeningHours(weekday: 2, opensMinute: 600, closesMinute: 1230),
            ],
          ),
        );
        await openShopTab(tester);
        await tester.tap(find.byType(SettingsTile).at(3));
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/hours_$lang.png'));
        }
        await tester.tap(find.byType(SettingsTile).first);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/hours_day_$lang.png'));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
