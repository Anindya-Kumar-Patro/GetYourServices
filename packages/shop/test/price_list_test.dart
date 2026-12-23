import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:gys_shop/src/service_form.dart';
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

ShopMembership _shop({String role = 'owner', bool prices = false}) => ShopMembership(
  partnerId: 'p1',
  shopName: 'Olga Tailors',
  role: role,
  employeeCode: role == 'owner' ? 'EMP-01' : 'EMP-02',
  status: ShopStatus.draft,
  canEditPrices: prices,
);

final DateTime _today = todayInIndia();

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopSetupRepository setup;
  late FakePriceListRepository prices;
  DateTime? nextDay;

  Future<void> pumpApp(
    WidgetTester tester, {
    String role = 'owner',
    bool mayEditPrices = false,
    String lang = 'en',
    PriceList? list,
  }) async {
    setup = FakeShopSetupRepository();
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
            FakeAccountRepository(
              profile: onboardedProfile,
              memberships: [_shop(role: role, prices: mayEditPrices)],
            ),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(prices),
          pickDayProvider.overrideWithValue((context, first) async => nextDay),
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
    // Let any toast from the last step go away so it can't cover the target.
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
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

  Future<void> openPriceList(WidgetTester tester) async {
    await openShopTab(tester);
    await tapText(tester, 'Price list');
  }

  ShopService blouse({bool active = true, int days = 5}) => ShopService(
    id: 's9',
    active: active,
    version: 1,
    garmentNames: sampleGarments.first.names,
    draft: ServiceDraft(
      categoryId: 1,
      garmentTypeId: 1,
      mode: PricingMode.from,
      pricePaise: 45000,
      turnaroundDays: days,
      dailyCapacity: 4,
    ),
  );

  testWidgets('empty: the tab says nothing added; add a blouse from ₹450', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    expect(find.text('Nothing added yet'), findsOneWidget);
    await tapText(tester, 'Price list');
    expect(find.text('Nothing on your price list yet'), findsOneWidget);

    await tapText(tester, 'Add a service');
    await tapText(tester, 'Blouse');
    await tapText(tester, 'Starting price');
    await type(tester, 'Price', '450');
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Add one').first);
      await tester.pump();
    }
    await type(tester, 'How many you take a day', '4');
    await tapText(tester, 'Save');

    final s = prices.list.services.single;
    expect(s.draft.garmentTypeId, 1);
    expect(s.draft.mode, PricingMode.from);
    expect(s.draft.pricePaise, 45000);
    expect(s.draft.turnaroundDays, 5);
    expect(s.draft.dailyCapacity, 4);
    expect(find.text('Added to your price list'), findsOneWidget);
    expect(find.text('from ₹450 · 5 days · 4 a day'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('1 item'), findsOneWidget);
  });

  testWidgets('own name and quote-only: no price asked', (tester) async {
    await pumpApp(tester);
    await openPriceList(tester);
    await tapText(tester, 'Add a service');
    await tapText(tester, 'Something else');
    await tapText(tester, 'Save');
    expect(find.text('Choose one above or type a name.'), findsOneWidget);
    expect(find.text('Enter the price in rupees.'), findsOneWidget);

    await type(tester, 'Name customers see', 'Bridal lehenga');
    await tapText(tester, 'After seeing the work');
    expect(find.widgetWithText(AppTextField, 'Price'), findsNothing);
    await tapText(tester, 'Save');
    final s = prices.list.services.single;
    expect(s.draft.customName, 'Bridal lehenga');
    expect(s.draft.garmentTypeId, isNull);
    expect(s.draft.mode, PricingMode.quoteOnly);
    expect(s.draft.pricePaise, isNull);
    expect(find.text('On quote · 3 days · 5 a day'), findsOneWidget);
  });

  testWidgets('edit the price, then hide the service', (tester) async {
    await pumpApp(
      tester,
      list: PriceList(categories: const [tailoringCategory], garments: sampleGarments, services: [blouse()]),
    );
    await openPriceList(tester);
    await tapText(tester, 'Blouse');
    expect(find.text('Edit service'), findsOneWidget);
    expect(find.text('A new price applies to new orders. Orders already placed keep their price.'), findsOneWidget);
    await type(tester, 'Price', '500');
    await tapText(tester, 'Save');
    expect(prices.calls, contains('updateService s9'));
    expect(prices.list.services.single.version, 2);
    expect(find.text('from ₹500 · 5 days · 4 a day'), findsOneWidget);

    await tapText(tester, 'Blouse');
    await tapText(tester, 'Hide from customers');
    expect(find.text('Hidden from customers · from ₹500 · 5 days · 4 a day'), findsOneWidget);
    await tapText(tester, 'Blouse');
    await reveal(tester, find.text('Show to customers again'));
    expect(find.text('Show to customers again'), findsOneWidget);
  });

  testWidgets('express needs the shop setting first', (tester) async {
    await pumpApp(tester);
    await openPriceList(tester);
    await tapText(tester, 'Add a service');
    await reveal(tester, find.text('Turn on express in Shop details first.'));
    expect(find.text('Turn on express in Shop details first.'), findsOneWidget);
  });

  testWidgets('one day with no blouses (festival), then remove it', (tester) async {
    await pumpApp(
      tester,
      list: PriceList(categories: const [tailoringCategory], garments: sampleGarments, services: [blouse()]),
    );
    await openPriceList(tester);
    await tapText(tester, 'Blouse');
    final day = _today.add(const Duration(days: 4));
    nextDay = DateTime(day.year, day.month, day.day);
    await tapText(tester, 'Change one day');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Remove one').last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(prices.calls, contains('setCapacityDay s9 0'));
    expect(find.text('Not taking any'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.delete));
    await tester.pumpAndSettle();
    expect(find.text('Not taking any'), findsNothing);
  });

  testWidgets('a manager without the price switch reads only', (tester) async {
    await pumpApp(
      tester,
      role: 'manager',
      list: PriceList(categories: const [tailoringCategory], garments: sampleGarments, services: [blouse()]),
    );
    await openPriceList(tester);
    expect(find.text('The owner hasn’t allowed you to change prices.'), findsOneWidget);
    expect(find.text('Add a service'), findsNothing);
    await tapText(tester, 'Blouse');
    expect(find.text('Edit service'), findsNothing);
  });

  testWidgets('a manager with the price switch can add', (tester) async {
    await pumpApp(tester, role: 'manager', mayEditPrices: true);
    await openPriceList(tester);
    expect(find.text('Add a service'), findsOneWidget);
  });

  testWidgets('fabric shop: add a saree sold by piece', (tester) async {
    await pumpApp(
      tester,
      list: const PriceList(categories: [tailoringCategory, fabricCategory], garments: sampleGarments),
    );
    await openPriceList(tester);
    await tapText(tester, 'Add stock item');
    await type(tester, 'Item name', 'Sambalpuri cotton saree');
    await tapText(tester, 'Piece');
    await type(tester, 'Price', '2400');
    await tapText(tester, 'Low stock');
    await tapText(tester, 'Save');
    final i = prices.list.stock.single.draft;
    expect(i.name, 'Sambalpuri cotton saree');
    expect(i.unit, 'piece');
    expect(i.pricePaise, 240000);
    expect(i.stock, StockStatus.low);
    expect(find.text('₹2,400 each · Low stock'), findsOneWidget);
  });

  testWidgets('a failed save keeps the form', (tester) async {
    await pumpApp(tester);
    await openPriceList(tester);
    await tapText(tester, 'Add a service');
    await tapText(tester, 'Kurti');
    await type(tester, 'Price', '550');
    prices.failure = const NetworkFailure();
    await tapText(tester, 'Save');
    expect(find.text('Couldn’t save. Check your connection and try again.'), findsOneWidget);
    expect(find.byType(ServiceFormScreen), findsOneWidget);
    expect(prices.list.services, isEmpty);
  });

  testWidgets('the Home checklist opens the price list', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Price list');
    expect(find.text('What you do and what it costs. Customers see this on your shop page.'), findsOneWidget);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('price list and service form $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(
          tester,
          lang: lang,
          list: PriceList(
            categories: const [tailoringCategory, fabricCategory],
            garments: sampleGarments,
            services: [blouse(), blouse(active: false, days: 0).withId('s10')],
            stock: const [
              StockLine(
                id: 'i1',
                active: true,
                draft: StockDraft(categoryId: 6, name: 'Sambalpuri cotton saree', pricePaise: 240000, unit: 'piece'),
              ),
            ],
          ),
        );
        await openShopTab(tester);
        await tester.tap(find.byType(SettingsTile).first);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/price_list_$lang.png'));
        }
        await tester.tap(find.byType(AppButton).last);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/service_form_$lang.png'));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}

extension on ShopService {
  ShopService withId(String id) =>
      ShopService(id: id, draft: draft, active: active, version: version, garmentNames: garmentNames);
}
