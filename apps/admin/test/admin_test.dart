import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_admin/src/admin_auth.dart';
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/app.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_core/gys_core.dart' show todayInIndia;
import 'package:gys_design_system/gys_design_system.dart' show AppChip;
import 'package:gys_design_system/testing.dart';
import 'package:gys_shell/gys_shell.dart' show externalLauncherProvider, supabaseReadyProvider;
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeAdminAuth auth;
  late FakeAdminRepository repo;
  final opened = <Uri>[];

  Future<void> pumpAdmin(
    WidgetTester tester, {
    AdminStage stage = AdminStage.ready,
    bool hasFactor = false,
    bool isAdmin = true,
    double width = 1280,
  }) async {
    auth = FakeAdminAuth(current: stage, hasFactor: hasFactor, isAdmin: isAdmin);
    repo = FakeAdminRepository();
    opened.clear();
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseReadyProvider.overrideWith((ref) async {}),
          adminAuthProvider.overrideWithValue(auth),
          adminRepositoryProvider.overrideWithValue(repo),
          adminImageProvider.overrideWithValue((url) => null),
          externalLauncherProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: const AdminApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    if (find.text(text).evaluate().isEmpty) {
      final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(find.text(text), 300, scrollable: list, maxScrolls: 40);
    }
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> giveReason(WidgetTester tester, String reason) async {
    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), reason);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
  }

  group('sign in', () {
    testWidgets('first time: password, then add an authenticator with a QR code', (tester) async {
      await pumpAdmin(tester, stage: AdminStage.signedOut);
      expect(find.text('Dwaartak Admin'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'admin@dwaartak.example');
      await tester.enterText(fields.at(1), 'wrong');
      await tapText(tester, 'Sign in');
      expect(find.text('Email or password is wrong.'), findsOneWidget);

      await tester.enterText(fields.at(1), 'right-password');
      await tapText(tester, 'Sign in');
      expect(find.text('Add an authenticator app'), findsOneWidget);
      expect(find.textContaining('JBSWY3DPEHPK3PXP'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '000000');
      await tapText(tester, 'Verify');
      expect(find.textContaining('That code didn’t work'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tapText(tester, 'Verify');
      expect(auth.calls, contains('verify f1'));
      expect(find.text('Shops waiting for approval'), findsOneWidget);
    });

    testWidgets('later: password, then the authenticator code', (tester) async {
      await pumpAdmin(tester, stage: AdminStage.signedOut, hasFactor: true);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'admin@dwaartak.example');
      await tester.enterText(fields.at(1), 'right-password');
      await tapText(tester, 'Sign in');
      expect(find.text('Enter your authenticator code'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tapText(tester, 'Verify');
      expect(auth.calls, contains('verify existing'));
      expect(find.text('Dashboard'), findsWidgets);
    });

    testWidgets('an account that is not an admin is told so and can sign out', (tester) async {
      await pumpAdmin(tester, stage: AdminStage.notAdmin);
      expect(find.text('This account isn’t an admin'), findsOneWidget);
      await tapText(tester, 'Sign out');
      expect(find.text('Email or password is wrong.'), findsNothing);
      expect(find.text('Dwaartak Admin'), findsOneWidget);
    });
  });

  testWidgets('dashboard counts open their lists', (tester) async {
    await pumpAdmin(tester);
    expect(find.bySemanticsLabel('Shops waiting for approval: 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Live shops: 44'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Shops waiting for approval: 2'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('shops submitted '));
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  testWidgets('approve a shop: a reason is required, then it goes live', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    await tapText(tester, 'Maa Tarini Tailors');
    await tapText(tester, 'Approve: go live');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Write a reason.'), findsOneWidget);
    await giveReason(tester, 'Photos and documents checked');
    expect(repo.calls, contains('status p1 live "Photos and documents checked"'));
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('shops show their kind and filter by it', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    expect(find.text('Hair salon'), findsWidgets);
    await tester.tap(find.widgetWithText(AppChip, 'Hair salon'));
    await tester.pumpAndSettle();
    expect(find.text('Glow Salon'), findsOneWidget);
    expect(find.text('Maa Tarini Tailors'), findsNothing);
    await tester.tap(find.widgetWithText(AppChip, 'Tailor or laundry'));
    await tester.pumpAndSettle();
    expect(find.text('Glow Salon'), findsNothing);
    expect(find.text('Maa Tarini Tailors'), findsOneWidget);
  });

  testWidgets('a refused change shows the database reason', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    await tapText(tester, 'Maa Tarini Tailors');
    repo.refuse = 'cannot move a shop from submitted to live';
    await tapText(tester, 'Approve: go live');
    await giveReason(tester, 'test');
    expect(find.text('Not done: cannot move a shop from submitted to live'), findsOneWidget);
  });

  testWidgets('documents, staff ID and the monthly fee on the shop page', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    await tapText(tester, 'Maa Tarini Tailors');
    await tapText(tester, 'Open');
    expect(repo.calls, contains('link p1/id.pdf'));
    expect(opened.single.host, 'example.invalid');
    await tapText(tester, 'Approve');
    await giveReason(tester, 'Aadhaar masked, name matches');
    expect(repo.calls, contains('document d1 approved'));

    await tapText(tester, 'Open ID');
    expect(repo.calls, contains('link p1/staff/m2/a.jpg'));

    expect(find.text('Monthly fee: Due'), findsOneWidget);
    expect(find.text('Change commission'), findsNothing, reason: 'no commission since 2026-12-23');
  });

  testWidgets('pause an employee from the shop page', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    await tapText(tester, 'Maa Tarini Tailors');
    await tapText(tester, 'Pause');
    await giveReason(tester, 'Customer complaint');
    expect(repo.calls, contains('member m2 paused'));
  });

  testWidgets('customers: search and fix a name with a reason', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Customers');
    expect(find.text('Asha Demo · +919000000001'), findsOneWidget);
    expect(find.textContaining('3 orders'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)), 'Asha Das');
    await tapText(tester, 'Save');
    await giveReason(tester, 'Spelling');
    expect(repo.calls, contains('updateProfile c1 {display_name: Asha Das}'));
  });

  testWidgets('complaints: close one as actioned', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Reports');
    await tapText(tester, 'Shop complaints');
    expect(find.text('Maa Tarini Tailors · Wrong prices or details'), findsOneWidget);
    await tapText(tester, 'Action taken');
    await giveReason(tester, 'Address fixed with the owner');
    expect(repo.calls, contains('report r1 actioned'));
  });

  testWidgets('dashboard: orders and reports open their pages', (tester) async {
    await pumpAdmin(tester);
    expect(find.bySemanticsLabel('Orders today: 7'), findsOneWidget);
    expect(find.bySemanticsLabel('Order problems: 1'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Reported chats: 1'));
    await tester.pumpAndSettle();
    expect(find.text('Stop wasting my time'), findsOneWidget);
  });

  testWidgets('orders: search, filter, open one with its history, bill and problem', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Orders');
    expect(find.text('BBS-2612-0042 · Maa Tarini Tailors'), findsOneWidget);
    expect(find.text('BBS-2612-0043 · Neel Wash & Iron'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '9000000001');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('orders 9000000001'));
    await tester.tap(find.widgetWithText(AppChip, 'Problem'));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'orders problem 9000000001');
    await tapText(tester, 'BBS-2612-0042 · Maa Tarini Tailors');
    expect(find.text('Order BBS-2612-0042'), findsOneWidget);
    expect(find.text('On hold until resolved'), findsWidgets);
    expect(find.textContaining('EMP-03'), findsOneWidget);
    expect(find.text('Paid ₹174 · Cash'), findsOneWidget);
    await tapText(tester, 'Resolve');
    expect(find.text('Answer the customer'), findsOneWidget);
    await giveReason(tester, 'Shop found the saree; returned today');
    expect(repo.calls, contains('issue i1 resolved'));
  });

  testWidgets('reported chat: read the whole chat, then mark actioned', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Reports');
    await tapText(tester, 'Reported chats');
    expect(find.text('Reported by the customer · Tue, 8 Dec · 11:30 AM'), findsOneWidget);
    await tapText(tester, 'Show the chat');
    expect(find.text('Where is my saree?'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, 'Action taken');
    await giveReason(tester, 'Warned the shop');
    expect(repo.calls, contains('chat report cr1 actioned'));
  });

  testWidgets('monthly fees: mark a month paid with how and a reference; undo; months back', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Monthly fees');
    expect(find.text('1 paid · 1 due · 0 waived'), findsOneWidget);
    expect(find.text('MAAT34 · UPI · UPI ref 4411'), findsOneWidget);
    await tapText(tester, 'Mark paid');
    await tapText(tester, 'UPI');
    await giveReason(tester, 'UPI ref 5520');
    final month = todayInIndia();
    expect(repo.calls, contains('fee p2 ${month.year}-${month.month} paid upi'));
    await tapText(tester, 'Mark due again');
    await giveReason(tester, 'Marked the wrong shop');
    expect(repo.calls, contains('fee p1 ${month.year}-${month.month} due -'));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(repo.calls.where((c) => c.startsWith('fees')), hasLength(greaterThanOrEqualTo(2)));
  });

  testWidgets('monthly fees: waive a month', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Monthly fees');
    await tapText(tester, 'Waive');
    await giveReason(tester, 'Shop closed for Raja festival');
    expect(repo.calls.where((c) => c.startsWith('fee p2') && c.endsWith('waived -')), hasLength(1));
  });

  testWidgets('shop page: change the app discount with a reason', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'Shops');
    await tapText(tester, 'Maa Tarini Tailors');
    expect(find.text('App discount: 10%'), findsOneWidget);
    await tapText(tester, 'Change discount');
    await tester.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)).first, '15');
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await giveReason(tester, 'Launch offer agreed with the owner');
    expect(repo.calls, contains('discount p1 15'));
  });

  testWidgets('GST list and audit log', (tester) async {
    await pumpAdmin(tester);
    await tapText(tester, 'GST & documents');
    expect(find.textContaining('GST 21AAAAA0000A1Z5'), findsOneWidget);
    await tapText(tester, 'Audit log');
    expect(find.text('admin_update_shop · partners'), findsOneWidget);
    expect(find.text('Reason: Owner asked'), findsOneWidget);
  });

  testWidgets('a narrow window uses a menu drawer', (tester) async {
    await pumpAdmin(tester, width: 600);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationDrawer), matching: find.text('Reports')));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDrawer), findsNothing);
    expect(find.text('Reports'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final (name, width) in [('wide', 1280.0), ('narrow', 600.0)]) {
    testWidgets('dashboard and shop page $name', (tester) async {
      await pumpAdmin(tester, width: width);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/dashboard_$name.png'));
      if (width > 900) {
        await tapText(tester, 'Shops');
      } else {
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(NavigationDrawerDestination).at(1));
        await tester.pumpAndSettle();
      }
      await tapText(tester, 'Maa Tarini Tailors');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/shop_$name.png'));
      expect(tester.takeException(), isNull);
    });
  }
}
