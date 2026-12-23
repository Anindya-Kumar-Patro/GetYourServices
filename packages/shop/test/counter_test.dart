import 'dart:typed_data' show Uint8List;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:gys_shop/src/counter.dart';
import 'package:gys_shop/src/media_picker.dart';
import 'package:gys_shop/src/requests.dart';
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
final _now = DateTime.utc(2026, 12, 7, 5, 30);

ShopMembership _live(String role) => ShopMembership(
  partnerId: 'p1',
  shopName: 'Maa Tarini Tailors',
  role: role,
  employeeCode: role == 'owner' ? 'EMP-01' : 'EMP-03',
);

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopOrdersRepository orders;
  late FakeNotificationsRepository notifications;

  setUp(() {
    orders = FakeShopOrdersRepository(
      orders: [
        FakeShopOrdersRepository.sampleRequest(
          id: 'a1',
          code: 'BBS-2612-0050',
          createdAt: _now.subtract(const Duration(hours: 3)),
          respondBy: _now.subtract(const Duration(hours: 2)),
          handOver: HandOver.dropoff,
          status: OrderStatus.accepted,
        ),
      ],
    );
    notifications = FakeNotificationsRepository();
  });

  Future<void> pumpApp(WidgetTester tester, {String lang = 'en', String role = 'staff'}) async {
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
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(profile: onboardedProfile, memberships: [_live(role)]),
          ),
          chatRepositoryProvider.overrideWithValue(chatFake),
          notificationsRepositoryProvider.overrideWithValue(notifications),
          shopOrdersRepositoryProvider.overrideWithValue(orders),
          shopSetupRepositoryProvider.overrideWithValue(FakeShopSetupRepository()),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(FakePriceListRepository()),
          partnerNowProvider.overrideWithValue(() => _now),
          mediaPickerProvider.overrideWithValue(_Camera()),
        ],
        child: GysShellApp(
          title: 'Test',
          packageName: 'in.dwaartak.pro',
          tabs: shopTabs,
          role: AppRole.partner,
          openNotification: openShopNotification,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> openCounter(WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.text('Waiting for items'), findsOneWidget);
    await tapText(tester, 'Wash & iron · about 2 kg');
    await tester.tap(find.text('Receive items'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceiveScreen), findsOneWidget);
  }

  Future<void> setWeight(WidgetTester tester, String kg) async {
    final field = find.descendant(of: find.byType(KgInput), matching: find.byType(TextField));
    await tester.enterText(field, kg);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  testWidgets('receive: weigh, tag, photo, save; the bill uses the weighed amount', (tester) async {
    await openCounter(tester);
    await setWeight(tester, '2.2');
    // 2.2 kg x 80 = 176 (estimate 160: 10 % over, no approval).
    expect(find.text('₹176'), findsOneWidget);
    expect(find.text('Estimate ₹160'), findsOneWidget);
    expect(find.textContaining('more than 15%'), findsNothing);
    await tester.enterText(
      find.descendant(of: find.widgetWithText(AppTextField, 'Tag number'), matching: find.byType(TextField)),
      'A12',
    );
    await tapText(tester, 'Photo of damage');
    expect(find.text('1 photo'), findsOneWidget);
    await tester.tap(find.text('Save and receive'));
    await tester.pumpAndSettle();
    expect(orders.calls, contains('receive a1'));
    expect(orders.orders.single.status, OrderStatus.received);
    expect(orders.orders.single.lines.single.tagNo, 'A12');
    expect(orders.photoList['a1']!.single.stage, 'damage');
    expect(find.text('Items received. The customer has been told.'), findsOneWidget);
    // Back on the order: start work, then ready.
    await tester.tap(find.text('Start work'));
    await tester.pumpAndSettle();
    expect(orders.orders.single.status, OrderStatus.inProgress);
    await tester.tap(find.text('Mark ready'));
    await tester.pumpAndSettle();
    expect(orders.orders.single.status, OrderStatus.ready);
    expect(find.text('Marked ready. The customer has been told.'), findsOneWidget);
  });

  testWidgets('more than 15 % over: needs a reason, then waits for the customer', (tester) async {
    await openCounter(tester);
    await setWeight(tester, '3');
    expect(find.textContaining('more than 15% above the estimate'), findsOneWidget);
    await tester.tap(find.text('Save and receive'));
    await tester.pumpAndSettle();
    expect(orders.calls, isNot(contains('receive a1')));
    expect(find.text('Write a reason (2 letters at least).'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(AppTextField, 'Why is it higher? (the customer reads this)'),
        matching: find.byType(TextField),
      ),
      'Two heavy blankets inside',
    );
    await tester.pump();
    await tester.tap(find.text('Save and receive'));
    await tester.pumpAndSettle();
    expect(find.text('Sent to the customer to approve.'), findsOneWidget);
    expect(orders.orders.single.status, OrderStatus.accepted);
    // 3 kg x 80 = 240, less 10 % = 216.
    expect(find.text('Waiting for the customer to approve ₹216'), findsOneWidget);
    expect(find.text('Two heavy blankets inside'), findsOneWidget);
  });

  testWidgets('change the ready date: the customer sees the reason', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Wash & iron · about 2 kg');
    await tapText(tester, 'Change ready date');
    await tester.tap(find.text('Save new date'));
    await tester.pumpAndSettle();
    expect(find.text('Write a reason (2 letters at least).'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(AppTextField, 'Reason (the customer sees it)'),
        matching: find.byType(TextField),
      ),
      'Dryer is being repaired',
    );
    await tester.pump();
    await tester.tap(find.text('Save new date'));
    await tester.pumpAndSettle();
    expect(orders.calls.last, 'revise a1 2026-12-11 Dryer is being repaired');
    expect(find.text('Ready date changed. The customer has been told.'), findsOneWidget);
  });

  testWidgets('the owner undoes a staff change within 30 minutes; staff see no undo', (tester) async {
    orders.orders[0] = copyOrder(orders.orders[0], status: OrderStatus.inProgress);
    await orders.markReady('a1');
    await pumpApp(tester);
    await tapText(tester, 'Wash & iron · about 2 kg');
    expect(find.text('Undo last change'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, role: 'owner');
    await tapText(tester, 'Wash & iron · about 2 kg');
    await tester.scrollUntilVisible(find.text('Ready · EMP-03'), 200, scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'Undo last change');
    await tester.enterText(
      find.descendant(of: find.widgetWithText(AppTextField, 'Why?'), matching: find.byType(TextField)),
      'Not ironed yet',
    );
    await tester.pump();
    await tester.tap(find.text('Undo last change').last);
    await tester.pumpAndSettle();
    expect(orders.orders.single.status, OrderStatus.inProgress);
    expect(find.text('Change undone.'), findsOneWidget);
  });

  testWidgets('hand over: the bill total to start with, paid by UPI', (tester) async {
    orders.orders[0] = copyOrder(
      orders.orders[0],
      status: OrderStatus.ready,
      bill: const Bill(itemsPaise: 16000, discountPct: 10, isFinal: true),
    );
    await pumpApp(tester);
    await tapText(tester, 'Wash & iron · about 2 kg');
    await tester.tap(find.text('Hand over'));
    await tester.pumpAndSettle();
    expect(find.text('Hand over the items'), findsOneWidget);
    expect(find.text('144'), findsOneWidget);
    await tester.tap(find.text('UPI'));
    await tester.pump();
    await tester.tap(find.text('Save and hand over'));
    await tester.pumpAndSettle();
    expect(orders.calls, contains('handOver a1 14400 upi'));
    expect(orders.orders.single.status, OrderStatus.delivered);
    expect(find.text('Handed over. The customer can confirm in the app.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Paid ₹144 · UPI'), 200, scrollable: find.byType(Scrollable).first);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('counter $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final l = await AppLocalizations.delegate.load(Locale(lang));
        await pumpApp(tester, lang: lang);
        final line = orderLineText(l, orders.orders.single.lines.single, lang);
        await tester.scrollUntilVisible(find.text(line).last, 200, scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(line).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.receiveItems));
        await tester.pumpAndSettle();
        await setWeight(tester, '3');
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/counter_$lang.png'));
        }
        await tester.scrollUntilVisible(find.text(l.damagePhoto), 300, scrollable: find.byType(Scrollable).first);
      });
    }
  }
}

/// Every "take a photo" returns one small JPEG.
class _Camera implements MediaPicker {
  @override
  Future<List<Uint8List>> photos({required bool camera, int limit = 1}) async => [
    Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0]),
  ];

  @override
  Future<Picked?> document({required bool camera}) async => null;
}
