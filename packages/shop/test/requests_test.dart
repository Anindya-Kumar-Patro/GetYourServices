import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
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

const _live = ShopMembership(partnerId: 'p1', shopName: 'Maa Tarini Tailors', role: 'staff', employeeCode: 'EMP-03');

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late FakeShopOrdersRepository orders;
  late FakeNotificationsRepository notifications;
  final launched = <Uri>[];

  setUp(() {
    orders = FakeShopOrdersRepository(
      orders: [
        FakeShopOrdersRepository.sampleRequest(
          createdAt: _now.subtract(const Duration(minutes: 20)),
          respondBy: _now.add(const Duration(minutes: 40)),
        ),
        FakeShopOrdersRepository.sampleRequest(
          id: 'r2',
          code: 'BBS-2612-0043',
          createdAt: _now.subtract(const Duration(minutes: 50)),
          respondBy: _now.add(const Duration(minutes: 10)),
          handOver: HandOver.dropoff,
        ),
      ],
    );
    notifications = FakeNotificationsRepository();
  });

  Future<void> pumpApp(WidgetTester tester, {String lang = 'en'}) async {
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
            FakeAccountRepository(profile: onboardedProfile, memberships: [_live]),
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
          externalLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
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
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Home lists requests, the one closing soonest first, with reply timers', (tester) async {
    await pumpApp(tester);
    expect(find.text('New requests'), findsOneWidget);
    final first = tester.getTopLeft(find.text('Reply within 10 min')).dy;
    final second = tester.getTopLeft(find.text('Reply within 40 min')).dy;
    expect(first, lessThan(second));
    expect(find.text('Asha · Order BBS-2612-0042'), findsOneWidget);
    expect(find.text('Pickup: Tomorrow · 9:40 AM – 10:40 AM'), findsOneWidget);
  });

  testWidgets('open a request, see what and where, accept it', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Reply within 40 min');
    expect(find.byType(RequestScreen), findsOneWidget);
    expect(find.text('Customer: Asha'), findsOneWidget);
    expect(find.text('Flat 4B, Sai Residency, Patia'), findsOneWidget);
    expect(find.text('Starch the cotton sarees'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('To pay the shop'), 200, scrollable: find.byType(Scrollable).first);
    // 160 - 16 + 30 pickup.
    expect(find.text('₹174'), findsOneWidget);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['accept r1']);
    expect(find.text('Request accepted. The customer has been told.'), findsOneWidget);
    expect(find.byType(RequestScreen), findsNothing);
    expect(find.text('Reply within 40 min'), findsNothing);
    expect(find.text('Reply within 10 min'), findsOneWidget);
  });

  testWidgets('a pickup with an exact spot opens in Google Maps', (tester) async {
    orders.orders[0] = copyOrder(orders.orders[0], pickupLat: 20.3533, pickupLng: 85.8195);
    await pumpApp(tester);
    await tapText(tester, 'Reply within 40 min');
    await tapText(tester, 'Open in Google Maps');
    expect(launched.last.queryParameters['query'], '20.3533,85.8195');
  });

  testWidgets('decline needs a reason; the code is sent', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Reply within 10 min');
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.text('Why can’t you take it?'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Decline').last);
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason, or write one.'), findsOneWidget);
    await tester.tap(find.text('Too busy right now'));
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Decline').last);
    await tester.pumpAndSettle();
    expect(orders.calls, ['decline r2 too_busy']);
    expect(find.text('Request declined. The customer has been told.'), findsOneWidget);
  });

  testWidgets('answered elsewhere meanwhile: says so', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Reply within 40 min');
    orders.failure = const ServerFailure(debugMessage: 'postgrest P0001');
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(find.text('This request was already answered, or it has closed.'), findsOneWidget);
  });

  testWidgets('the bell shows unread notifications and opens the request', (tester) async {
    notifications.items.add((
      NotificationAudience.shop,
      AppNotification(
        id: 'n1',
        kind: 'new_request',
        params: const {'order_code': 'BBS-2612-0042'},
        orderId: 'r1',
        createdAt: _now,
      ),
    ));
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    expect(find.descendant(of: find.byType(NotificationBell), matching: find.text('1')), findsOneWidget);
    expect(find.bySemanticsLabel('Notifications, 1 unread'), findsOneWidget);
    semantics.dispose();
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('New request BBS-2612-0042'), findsOneWidget);
    await tester.tap(find.text('New request BBS-2612-0042'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestScreen), findsOneWidget);
    expect(notifications.items.single.$2.unread, isFalse);
  });

  testWidgets('chat with the customer from a request: shop side, EMP ID on what I send', (tester) async {
    chatFake.side = ChatSide.shop;
    await pumpApp(tester);
    await tapText(tester, 'Reply within 40 min');
    await tapText(tester, 'Chat with the customer');
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Coming at 9:40 tomorrow.');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Coming at 9:40 tomorrow.'), findsOneWidget);
    expect(find.textContaining('EMP-03'), findsOneWidget);
    // The customer's messages can be reported from the shop side too.
    chatFake.reply('order-r1', 'Thanks!');
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Thanks!'));
    await tester.pumpAndSettle();
    expect(find.text('Report message'), findsOneWidget);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('request $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang);
        final l = await AppLocalizations.delegate.load(Locale(lang));
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/requests_home_$lang.png'));
        }
        await tester.ensureVisible(find.text(l.replyWithinMinutes(40)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.replyWithinMinutes(40)));
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/request_$lang.png'));
        }
        await tester.scrollUntilVisible(find.byType(BillSummary), 300, scrollable: find.byType(Scrollable).first);
      });
    }
  }
}
