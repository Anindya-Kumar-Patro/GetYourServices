import 'dart:typed_data' show Uint8List;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_customer/main.dart';
import 'package:gys_customer/src/booking_screen.dart';
import 'package:gys_customer/src/orders_screen.dart';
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

ShopProfile _shop({
  int discount = 10,
  bool pickup = true,
  int? pickupFee = 3000,
  bool accepting = true,
  bool quick = true,
}) {
  final p = FakeShopRepository.sampleProfile;
  return ShopProfile(
    id: p.id,
    name: p.name,
    areaNames: p.areaNames,
    cityNames: p.cityNames,
    address: p.address,
    lat: p.lat,
    lng: p.lng,
    acceptingRequests: accepting,
    hours: p.hours,
    holidays: p.holidays,
    categoryIds: p.categoryIds,
    pickup: pickup,
    pickupFeePaise: pickupFee,
    pickupRadiusKm: 4,
    express: true,
    expressSurchargePct: 50,
    appDiscountPct: discount,
    services: [
      for (final s in p.services)
        if (quick || !s.isQuickJob) s,
    ],
  );
}

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeBookingRepository bookings;
  late FakeAddressRepository addresses;
  late List<Uri> launched;
  late FakeLocationService location;
  setUp(() {
    launched = [];
    location = FakeLocationService();
    bookings = FakeBookingRepository()..now = () => _monday11;
    addresses = FakeAddressRepository();
  });

  Future<void> pumpApp(WidgetTester tester, {String lang = 'en', ShopProfile? shop}) async {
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
          accountRepositoryProvider.overrideWithValue(FakeAccountRepository(profile: onboardedProfile)),
          discoveryRepositoryProvider.overrideWithValue(FakeDiscoveryRepository()),
          favouritesRepositoryProvider.overrideWithValue(FakeFavouritesRepository()),
          locationServiceProvider.overrideWithValue(location),
          locationPromptStoreProvider.overrideWithValue(FakeLocationPromptStore(wasAsked: true)),
          shopRepositoryProvider.overrideWithValue(FakeShopRepository(profiles: {'s1': shop ?? _shop()})),
          bookingRepositoryProvider.overrideWithValue(bookings),
          externalLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
          addressRepositoryProvider.overrideWithValue(addresses),
          chatPhotoPickerProvider.overrideWithValue(
            ({required camera}) async => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0]),
          ),
          nowProvider.overrideWithValue(() => _monday11),
        ],
        child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.app', tabs: tabs),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openShop(WidgetTester tester, {String lang = 'en', ShopProfile? shop}) async {
    await pumpApp(tester, lang: lang, shop: shop);
    await tester.ensureVisible(find.text('Maa Tarini Tailors').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maa Tarini Tailors').first);
    await tester.pumpAndSettle();
  }

  Future<void> openBooking(
    WidgetTester tester, {
    String lang = 'en',
    ShopProfile? shop,
    String book = 'Book now',
  }) async {
    await openShop(tester, lang: lang, shop: shop);
    await tester.tap(find.text(book));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  // ------------------------------------------------------------------ shop page
  group('shop page', () {
    testWidgets('discount banner and Book now', (tester) async {
      await openShop(tester);
      expect(find.text('Book in the app, save 10%'), findsOneWidget);
      expect(find.text('Prices include GST. You pay the shop directly.'), findsOneWidget);
      expect(find.text('Book now'), findsOneWidget);
    });

    testWidgets('no discount but free pickup: that is the banner', (tester) async {
      await openShop(tester, shop: _shop(discount: 0, pickupFee: 0));
      expect(find.text('Free pickup when you book in the app'), findsOneWidget);
    });

    testWidgets('no discount and paid pickup: no banner', (tester) async {
      await openShop(tester, shop: _shop(discount: 0));
      expect(find.byType(AppOfferBanner), findsNothing);
      expect(find.text('Book now'), findsOneWidget);
    });

    testWidgets('a paused shop has no Book now', (tester) async {
      await openShop(tester, shop: _shop(accepting: false));
      expect(find.text('Book now'), findsNothing);
    });

    testWidgets('a shop without quick jobs has no Book now and no banner', (tester) async {
      await openShop(tester, shop: _shop(quick: false));
      expect(find.text('Book now'), findsNothing);
      expect(find.byType(AppOfferBanner), findsNothing);
    });
  });

  // ------------------------------------------------------------------ booking
  testWidgets('drop-off: pick items and a time, see the date and estimate, send', (tester) async {
    await openBooking(tester);
    expect(find.byType(BookingScreen), findsOneWidget);
    expect(find.text('One request is for one kind of work. Book other kinds separately.'), findsOneWidget);
    expect(find.text('Fall & pico'), findsOneWidget);
    expect(find.text('Wash & iron'), findsNothing);

    // Nothing picked: sending shows what is missing and sends nothing.
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('Add at least one item.'), findsOneWidget);
    expect(bookings.requests, isEmpty);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Add one'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Add at least one item.'), findsNothing);
    await tester.scrollUntilVisible(find.text('Choose a time.'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Choose a time.'), findsOneWidget);

    // Today from 12:00 (the shop has its reply hour first).
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('11:00 AM – 12:00 PM'), findsNothing);
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // 1-day turnaround from today.
    expect(find.text('Ready tomorrow'), findsOneWidget);
    expect(find.text('The earliest this shop can do it. You can choose a later date.'), findsOneWidget);

    // 2 x Rs 60 = 120, less 10 % = 108.
    await tester.scrollUntilVisible(find.text('App discount (10%)'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('₹120'), findsOneWidget);
    expect(find.text('− ₹12'), findsOneWidget);
    expect(find.text('₹108'), findsNWidgets(2)); // bill and the bar
    expect(find.text('Pickup'), findsNothing);

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    final r = bookings.requests.single;
    expect(r.handOver, HandOver.dropoff);
    expect(r.lines.single.toJson(), {'service_id': 'sv3', 'qty': 2});
    expect(r.window.start, DateTime.utc(2026, 12, 7, 6, 30));
    expect(r.readyDate, isNull);
    expect(r.pickupAddress, isNull);

    // The new order: waiting for the shop, with its reply deadline.
    expect(find.byType(OrderScreen), findsOneWidget);
    expect(find.text('Request sent'), findsOneWidget);
    expect(find.text('Waiting for Maa Tarini Tailors to reply'), findsOneWidget);
    expect(find.text('They reply by Today · 12:00 PM.'), findsOneWidget);
    expect(find.text('Drop off: Today · 12:00 PM – 1:00 PM'), findsOneWidget);
    expect(find.text('Fall & pico × 2'), findsOneWidget);

    // Done goes back to the shop page.
    await tester.scrollUntilVisible(find.text('Done'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(ShopScreen), findsOneWidget);
  });

  testWidgets('pickup by weight: address, fee, kg estimate', (tester) async {
    await openBooking(tester);
    await tester.tap(find.text('Laundry'));
    await tester.pumpAndSettle();
    expect(find.text('Fall & pico'), findsNothing);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Approximate weight'), findsOneWidget);

    await tapVisible(tester, find.text('Pick it up from me'));
    expect(find.text('₹30 pickup fee · within 4 km'), findsOneWidget);
    expect(find.text('When should the shop come?'), findsOneWidget);
    await tapVisible(tester, find.text('Tomorrow'));
    await tapVisible(tester, find.text('10:00 AM – 11:00 AM'));

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(bookings.requests, isEmpty);
    await tester.scrollUntilVisible(
      find.text('Enter the address (at least 5 letters).'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField).first, 'Flat 4B, Sai Residency, Patia');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 2 kg x Rs 80 = 160, less 10 % = 144, + Rs 30 pickup = 174.
    expect(find.text('₹174'), findsWidgets);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    final r = bookings.requests.single;
    expect(r.handOver, HandOver.pickup);
    expect(r.lines.single.toJson(), {'service_id': 'sv4', 'weight_g': 2000});
    expect(r.pickupAddress, 'Flat 4B, Sai Residency, Patia');
    expect(find.text('Pickup: Tomorrow · 10:00 AM – 11:00 AM'), findsOneWidget);
    expect(find.text('Wash & iron · about 2 kg'), findsOneWidget);
  });

  testWidgets('a refused booking says why and stays on the form', (tester) async {
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    bookings.failure = const BookingRefused(BookingProblem.fullyBooked);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('This shop is fully booked. Try another shop.'), findsOneWidget);
    expect(find.byType(BookingScreen), findsOneWidget);
  });

  testWidgets('express only when chosen: earlier date, surcharge on the bill', (tester) async {
    await openBooking(tester);
    await tester.tap(find.text('Laundry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // Normal: ready in 2 days, no express line.
    expect(find.text('Ready by Wed, 9 Dec'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Express'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Ready sooner, 50% extra'), findsOneWidget);
    expect(find.textContaining('Express (+'), findsNothing);

    await tapVisible(tester, find.text('Express'));
    expect(find.text('Ready tomorrow'), findsOneWidget);
    expect(find.text('Choose an earlier date. The shop confirms it when it accepts.'), findsOneWidget);
    // 2 kg x 80 = 160 + 80 express - 24 discount = 216.
    await tester.scrollUntilVisible(find.text('Express (+50%)'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('+ ₹80'), findsOneWidget);
    expect(find.text('₹216'), findsWidgets);

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    final r = bookings.requests.single;
    expect(r.express, isTrue);
    expect(r.readyDate, DateTime.utc(2026, 12, 8));
  });

  testWidgets('pickup from a saved address, or save a new one', (tester) async {
    addresses.addresses.add(
      const SavedAddress(id: 'h', kind: AddressKind.home, address: 'Flat 4B, Sai Residency, Patia'),
    );
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('Pick it up from me'));
    await tapVisible(tester, find.text('Home'));
    expect(find.text('Flat 4B, Sai Residency, Patia'), findsOneWidget);
    // A saved address offers no "save" switch.
    expect(find.text('Save this address for next time'), findsNothing);

    await tapVisible(tester, find.text('New address'));
    await tester.enterText(find.byType(TextField).first, 'Room 12, KIIT hostel 5');
    await tester.pump();
    await tapVisible(tester, find.text('Save this address for next time'));
    await tapVisible(tester, find.text('Other'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    // Other needs a name.
    expect(bookings.requests, isEmpty);
    await tester.scrollUntilVisible(
      find.text('Give it a name, or choose Home or Office.'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.descendant(of: find.widgetWithText(AppTextField, 'Name this place'), matching: find.byType(TextField)),
      'Hostel',
    );
    await tester.pump();
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(bookings.requests.single.pickupAddress, 'Room 12, KIIT hostel 5');
    expect(addresses.addresses.last.name, 'Hostel');
    expect(addresses.addresses.last.address, 'Room 12, KIIT hostel 5');
  });

  testWidgets('pickup: "Use my current location" sends the exact spot and saves it', (tester) async {
    location.precise = const LocationFound(20.3533, 85.8195);
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('Pick it up from me'));
    await tester.enterText(find.byType(TextField).first, 'Flat 4B, Sai Residency, Patia');
    await tester.pump();
    await tapVisible(tester, find.text('Use my current location'));
    expect(find.text('Exact location added'), findsOneWidget);
    await tapVisible(tester, find.text('Save this address for next time'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    final r = bookings.requests.single;
    expect((r.pickupLat, r.pickupLng), (20.3533, 85.8195));
    expect(addresses.addresses.single.hasSpot, isTrue);
  });

  testWidgets('location not allowed: says how, nothing added', (tester) async {
    location.precise = const LocationMissing(LocationProblem.imprecise);
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('Pick it up from me'));
    await tapVisible(tester, find.text('Use my current location'));
    expect(find.text('Turn on Precise location for Dwaartak to add your exact spot.'), findsOneWidget);
    expect(find.text('Exact location added'), findsNothing);
    await tapVisible(tester, find.text('Open settings'));
    expect(location.openedSettingsFor, LocationProblem.imprecise);
  });

  testWidgets('a saved address with a spot carries it to the order', (tester) async {
    addresses.addresses.add(
      const SavedAddress(
        id: 'h',
        kind: AddressKind.home,
        address: 'Flat 4B, Sai Residency, Patia',
        lat: 20.35,
        lng: 85.82,
      ),
    );
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('Pick it up from me'));
    await tapVisible(tester, find.text('Home'));
    expect(find.text('Exact location added'), findsOneWidget);
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(bookings.requests.single.pickupLat, 20.35);
  });

  testWidgets('cancel a request with a reason', (tester) async {
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Cancel request'));
    expect(find.text('Why are you cancelling?'), findsOneWidget);
    // Nothing chosen: says so.
    await tester.tap(find.widgetWithText(AppButton, 'Cancel request').last);
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason, or write one.'), findsOneWidget);
    await tester.tap(find.text('I booked another shop'));
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Cancel request').last);
    await tester.pumpAndSettle();
    expect(bookings.cancels.single.reason, 'booked_elsewhere');
    expect(find.text('Request cancelled'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Reason: I booked another shop'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.widgetWithText(AppButton, 'Cancel request'), findsNothing);
  });

  testWidgets('cancel in my own words', (tester) async {
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Cancel request'));
    await tester.tap(find.text('Something else'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.widgetWithText(AppTextField, 'Something else'), matching: find.byType(TextField)),
      'Going out of town',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Cancel request').last);
    await tester.pumpAndSettle();
    expect(bookings.cancels.single.reason, 'Going out of town');
    await tester.scrollUntilVisible(
      find.text('Reason: Going out of town'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
  });

  // ------------------------------------------------------------------ chat
  testWidgets('Ask the shop: write, get a reply with the EMP ID, report it', (tester) async {
    await openShop(tester);
    await tester.tap(find.text('Ask the shop'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Question before booking'), findsOneWidget);
    expect(find.text('Phone numbers stay hidden. Keep chats about the work.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Do you starch cotton sarees?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Do you starch cotton sarees?'), findsOneWidget);

    chatFake.reply('ask-s1', 'Yes, Rs 20 extra per saree.', employeeCode: 'EMP-03');
    await tester.pumpAndSettle();
    expect(find.text('Yes, Rs 20 extra per saree.'), findsOneWidget);
    expect(find.textContaining('EMP-03'), findsOneWidget);

    await tester.longPress(find.text('Yes, Rs 20 extra per saree.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report message'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam or advertising'));
    await tester.pump();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(chatFake.reports.single.reason, ChatReportReason.spam);
    expect(find.text('Thanks. We’ll look into it.'), findsOneWidget);
    // My own messages can't be reported.
    await tester.longPress(find.text('Do you starch cotton sarees?'));
    await tester.pumpAndSettle();
    expect(find.text('Report message'), findsNothing);
  });

  testWidgets('block stops writing until unblocked', (tester) async {
    await openShop(tester);
    await tester.tap(find.text('Ask the shop'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block this chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block this chat').last);
    await tester.pumpAndSettle();
    expect(find.text('You blocked this chat. Nobody can send messages.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('chats list: unread marked "New", opening reads it', (tester) async {
    chatFake.threadList.add(
      ChatThread(
        id: 't1',
        partnerId: 's1',
        shopName: 'Maa Tarini Tailors',
        customerName: 'Asha',
        orderId: 'o9',
        orderCode: 'BBS-2612-0042',
        lastMessageAt: _monday11,
        lastBody: 'Your blouse is ready for trial.',
        lastFromShop: true,
        unread: true,
      ),
    );
    await pumpApp(tester);
    await tester.tap(find.byType(ChatsButton));
    await tester.pumpAndSettle();
    expect(find.text('Order BBS-2612-0042'), findsOneWidget);
    expect(find.text('Your blouse is ready for trial.'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    await tester.tap(find.text('Maa Tarini Tailors'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('New'), findsNothing);
  });

  testWidgets('chat about an order from its page', (tester) async {
    await openBooking(tester);
    await tester.tap(find.byTooltip('Add one'));
    await tapVisible(tester, find.text('12:00 PM – 1:00 PM'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Chat with the shop'));
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Order BBS-2612-0042'), findsOneWidget);
  });

  testWidgets('a higher final amount: the customer sees why and approves', (tester) async {
    final o = FakeShopOrdersRepository.sampleRequest(
      id: 'o7',
      createdAt: _monday11,
      respondBy: _monday11,
      status: OrderStatus.accepted,
    );
    bookings.orders.add(
      copyOrder(
        o,
        bill: const Bill(itemsPaise: 24000, discountPct: 10, pickupFeePaise: 3000, isFinal: true),
        finalApprovalRequestedAt: _monday11,
        finalAmountNote: 'Two heavy blankets inside',
      ),
    );
    await pumpApp(tester);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wash & iron'));
    await tester.pumpAndSettle();
    expect(find.text('Approve the final amount'), findsOneWidget);
    // 240 - 24 + 30 = 246 now; the estimate was 160 - 16 + 30 = 174.
    expect(find.text('The shop’s final amount is ₹246. The estimate was ₹174.'), findsOneWidget);
    expect(find.text('Shop’s reason: Two heavy blankets inside'), findsOneWidget);
    await tester.tap(find.text('Approve ₹246'));
    await tester.pumpAndSettle();
    expect(find.text('Approved. The shop can start.'), findsOneWidget);
    expect(bookings.orders.single.status, OrderStatus.received);
    expect(find.text('Approve the final amount'), findsNothing);
  });

  // ------------------------------------------------------------------ order page
  CustomerOrder inProgressOrder() {
    final o = FakeShopOrdersRepository.sampleRequest(
      id: 'o8',
      code: 'BBS-2612-0051',
      createdAt: _monday11.subtract(const Duration(days: 1)),
      respondBy: _monday11,
      status: OrderStatus.inProgress,
    );
    bookings.eventLog['o8'] = [
      OrderEvent(kind: 'created', toStatus: OrderStatus.requested, createdAt: DateTime.utc(2026, 12, 6, 4, 30)),
      OrderEvent(
        kind: 'status',
        fromStatus: OrderStatus.requested,
        toStatus: OrderStatus.accepted,
        employeeCode: 'EMP-03',
        createdAt: DateTime.utc(2026, 12, 6, 4, 45),
      ),
      OrderEvent(
        kind: 'status',
        fromStatus: OrderStatus.accepted,
        toStatus: OrderStatus.received,
        createdAt: DateTime.utc(2026, 12, 6, 9),
      ),
      OrderEvent(
        kind: 'status',
        fromStatus: OrderStatus.received,
        toStatus: OrderStatus.inProgress,
        createdAt: DateTime.utc(2026, 12, 7, 4),
      ),
      OrderEvent(
        kind: 'date_revised',
        note: '2026-12-12: Dryer is being repaired',
        createdAt: DateTime.utc(2026, 12, 7, 5),
      ),
    ];
    bookings.photoList['o8'] = const [
      OrderPhoto(id: 'p1', stage: 'received', path: 'o8/received-1.jpg'),
      OrderPhoto(id: 'p2', stage: 'damage', path: 'o8/damage-1.jpg'),
    ];
    return copyOrder(o, revisedReadyDate: DateTime.utc(2026, 12, 12));
  }

  Future<void> openOrder(WidgetTester tester, {String lang = 'en'}) async {
    await pumpApp(tester, lang: lang);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(OrderCard).first);
    await tester.pumpAndSettle();
  }

  testWidgets('order page: progress with times, the moved ready date and why, damage photos', (tester) async {
    bookings.orders.add(inProgressOrder());
    await openOrder(tester);
    await tester.scrollUntilVisible(find.text('Progress'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Sun, 6 Dec · 10:00 AM'), findsOneWidget); // requested
    expect(find.text('Sun, 6 Dec · 10:15 AM'), findsOneWidget); // accepted
    await tester.scrollUntilVisible(
      find.text('Moved to Sat, 12 Dec: Dryer is being repaired'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('The shop noted damage when it received your items. See the photos.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(PhotoGrid), findsOneWidget);
  });

  testWidgets('help: report a problem with a photo; then its status shows', (tester) async {
    bookings.orders.add(inProgressOrder());
    await openOrder(tester);
    await tapVisible(tester, find.text('Get help with this order'));
    expect(find.text('How can we help?'), findsOneWidget);
    await tester.tap(find.text('Report a problem to Dwaartak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('Choose what went wrong.'), findsOneWidget);
    await tester.tap(find.text('It’s late'));
    await tester.pump();
    await tapVisible(tester, find.text('Add a photo'));
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('Thanks. Dwaartak support will look into it.'), findsOneWidget);
    expect(bookings.issueList['o8']!.single.reason, IssueReason.late);
    expect(bookings.reportedPhotos, hasLength(1));
    await tester.scrollUntilVisible(find.text('Your report'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Sent'), findsOneWidget);
  });

  testWidgets('what to pay: the bill, then Pay the shop by UPI opens the UPI app', (tester) async {
    bookings.orders.add(copyOrder(inProgressOrder(), status: OrderStatus.ready));
    await openOrder(tester);
    await tapVisible(tester, find.text('What to pay'));
    expect(find.text('The money goes straight to the shop, not through Dwaartak.'), findsOneWidget);
    expect(find.text('maatarini@okaxis'), findsOneWidget);
    await tester.tap(find.text('Pay the shop by UPI'));
    await tester.pumpAndSettle();
    final u = launched.single;
    expect(u.scheme, 'upi');
    expect(u.queryParameters['pa'], 'maatarini@okaxis');
    expect(u.queryParameters['am'], '174.00');
  });

  testWidgets('no UPI ID: pay cash', (tester) async {
    bookings
      ..upiId = null
      ..orders.add(copyOrder(inProgressOrder(), status: OrderStatus.ready));
    await openOrder(tester);
    await tapVisible(tester, find.text('What to pay'));
    expect(find.text('This shop hasn’t added a UPI ID. Pay in cash at the shop.'), findsOneWidget);
    expect(find.text('Pay the shop by UPI'), findsNothing);
  });

  testWidgets('collected: confirm completes the order', (tester) async {
    bookings.orders.add(
      copyOrder(
        inProgressOrder(),
        status: OrderStatus.delivered,
        amountPaidPaise: 17400,
        paymentMode: PaymentMode.cash,
      ),
    );
    await openOrder(tester);
    expect(find.text('Did you get everything?'), findsOneWidget);
    await tester.tap(find.text('Yes, I got everything'));
    await tester.pumpAndSettle();
    expect(find.text('Thanks! The order is complete.'), findsOneWidget);
    expect(bookings.orders.single.status, OrderStatus.completed);
  });

  testWidgets('collected: something wrong puts the order on hold', (tester) async {
    bookings.orders.add(copyOrder(inProgressOrder(), status: OrderStatus.delivered));
    await openOrder(tester);
    await tester.tap(find.text('Something’s wrong'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Something is missing'));
    await tester.pump();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(bookings.orders.single.status, OrderStatus.disputed);
    expect(find.text('You reported a problem. Dwaartak is looking into it.'), findsOneWidget);
  });

  for (final lang in ['en', 'or', 'hi']) {
    testWidgets('what to pay $lang', (tester) async {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      bookings.orders.add(copyOrder(inProgressOrder(), status: OrderStatus.ready));
      await openOrder(tester, lang: lang);
      await tapVisible(tester, find.widgetWithText(AppButton, l.billTitle));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/pay_$lang.png'));
    });
  }

  for (final lang in ['en', 'or', 'hi']) {
    testWidgets('order page $lang', (tester) async {
      bookings.orders.add(inProgressOrder());
      await openOrder(tester, lang: lang);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/order_$lang.png'));
    });
  }

  // ------------------------------------------------------------------ saved addresses
  testWidgets('saved addresses: add, rename, delete', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saved addresses'));
    await tester.tap(find.text('Saved addresses'));
    await tester.pumpAndSettle();
    expect(find.text('No saved addresses'), findsOneWidget);

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.widgetWithText(AppTextField, 'Pickup address'), matching: find.byType(TextField)),
      'Flat 4B, Sai Residency, Patia',
    );
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.text('Address saved'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Flat 4B, Sai Residency, Patia'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Office').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(addresses.addresses.single.kind, AddressKind.office);
    expect(find.text('Office'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete Office'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(addresses.addresses, isEmpty);
    expect(find.text('No saved addresses'), findsOneWidget);
  });

  // ------------------------------------------------------------------ orders tab
  testWidgets('Orders tab: active orders with progress, then past ones', (tester) async {
    final shop = _shop();
    final fall = shop.services.firstWhere((s) => s.id == 'sv3');
    CustomerOrder order(String id, OrderStatus status, DateTime created) => CustomerOrder(
      id: id,
      code: 'BBS-2612-00$id',
      status: status,
      shopId: 's1',
      shopName: 'Maa Tarini Tailors',
      handOver: HandOver.dropoff,
      createdAt: created,
      readyDate: DateTime.utc(2026, 12, 9),
      lines: [OrderLine(names: fall.names, mode: fall.mode, qty: 3, unitPricePaise: 6000)],
      bill: const Bill(itemsPaise: 18000, discountPct: 10),
    );
    bookings.orders.addAll([
      order('42', OrderStatus.accepted, _monday11),
      order('17', OrderStatus.cancelledByCustomer, DateTime.utc(2026, 11, 20)),
    ]);
    await pumpApp(tester);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Past'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors · Booked Fri, 20 Nov'), findsOneWidget);

    await tester.tap(find.text('Accepted'));
    await tester.pumpAndSettle();
    expect(find.text('Maa Tarini Tailors accepted'), findsOneWidget);
    expect(find.text('Fall & pico × 3'), findsOneWidget);
    expect(find.text('₹162'), findsOneWidget);
  });

  // ------------------------------------------------------------------ goldens
  for (final lang in ['en', 'or', 'hi']) {
    testWidgets('chat $lang', (tester) async {
      final l = await AppLocalizations.delegate.load(Locale(lang));
      await openShop(tester, lang: lang);
      await tester.ensureVisible(find.text(l.askTheShop));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.askTheShop));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Do you starch cotton sarees?');
      await tester.tap(find.byTooltip(l.chatSend));
      await tester.pumpAndSettle();
      chatFake.reply('ask-s1', 'Yes, Rs 20 extra per saree. Drop them by 6 PM.', employeeCode: 'EMP-03');
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/chat_$lang.png'));
    });
    for (final scale in [1.0, 2.0]) {
      testWidgets('booking $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final l = await AppLocalizations.delegate.load(Locale(lang));
        await openBooking(tester, lang: lang, book: l.bookNow);
        await tester.tap(find.byType(AppChip).at(1)); // Laundry
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.addToRequest));
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/booking_$lang.png'));
        }
        // The whole form lays out at 200 % (no overflow while scrolling).
        await tester.scrollUntilVisible(find.byType(BillSummary), 300, scrollable: find.byType(Scrollable).first);
      });
    }
  }
}
