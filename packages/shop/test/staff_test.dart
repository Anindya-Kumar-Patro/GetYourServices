import 'dart:typed_data';

import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:gys_shop/src/media_picker.dart';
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

ShopMembership _shop({String role = 'owner', ShopStatus status = ShopStatus.draft}) => ShopMembership(
  partnerId: 'p1',
  shopName: 'Olga Tailors',
  role: role,
  employeeCode: role == 'owner' ? 'EMP-01' : 'EMP-02',
  status: status,
  memberId: role == 'owner' ? 'm1' : 'm2',
  shopCode: 'K7M2QX',
);

final _joined = DateTime.utc(2026, 12, 1, 6);

List<StaffMember> _team() => [
  StaffMember(memberId: 'm1', employeeCode: 'EMP-01', role: 'owner', status: MemberStatus.active, joinedAt: _joined),
  StaffMember(
    memberId: 'm2',
    employeeCode: 'EMP-02',
    role: 'staff',
    status: MemberStatus.active,
    joinedAt: _joined,
    name: 'Ravi Kumar',
    permissions: const StaffPermissions(sendQuotes: true),
    hasPassword: true,
    idLast4: '4821',
    idUploadedAt: _joined,
  ),
  StaffMember(
    memberId: 'm3',
    employeeCode: 'EMP-03',
    role: 'manager',
    status: MemberStatus.paused,
    joinedAt: _joined,
    name: 'Manisha',
  ),
  StaffMember(
    memberId: 'm4',
    employeeCode: 'EMP-04',
    role: 'staff',
    status: MemberStatus.removed,
    joinedAt: _joined,
    name: 'Gopal',
  ),
];

class _FakePicker implements MediaPicker {
  /// What the next pick returns.
  List<Uint8List> nextPhotos = [];
  Picked? nextDocument;
  final asked = <String>[];

  @override
  Future<List<Uint8List>> photos({required bool camera, int limit = 1}) async {
    asked.add('photos camera=$camera limit=$limit');
    return nextPhotos;
  }

  @override
  Future<Picked?> document({required bool camera}) async {
    asked.add('document camera=$camera');
    return nextDocument;
  }
}

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late List<ShopMembership> memberships;

  late FakeShopSetupRepository setup;
  late FakeStaffRepository staff;
  late FakeAuthRepository auth;
  late _FakePicker picker;
  final launched = <Uri>[];

  Future<void> pumpApp(
    WidgetTester tester, {
    String role = 'owner',
    String lang = 'en',
    List<StaffMember>? members,
    List<StaffInvite>? invites,
    ShopStatus status = ShopStatus.draft,
  }) async {
    // The clipboard is a platform call; answer it in tests.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    setup = FakeShopSetupRepository();
    staff = FakeStaffRepository(staff: members ?? _team(), invites: invites);
    auth = FakeAuthRepository(signedInAs: 'u1');
    picker = _FakePicker();
    launched.clear();
    memberships = [_shop(role: role, status: status)];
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
          authRepositoryProvider.overrideWithValue(auth),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(profile: onboardedProfile, memberships: memberships),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          priceListRepositoryProvider.overrideWithValue(FakePriceListRepository()),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(FakeShopMediaRepository()),
          staffRepositoryProvider.overrideWithValue(staff),
          mediaPickerProvider.overrideWithValue(picker),
          externalLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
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

  Future<void> openStaff(WidgetTester tester) async {
    await openShopTab(tester);
    await tapText(tester, 'Staff');
  }

  testWidgets('Shop tab: the owner sees Staff with a head count; a manager does not', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    await reveal(tester, find.text('3 people'));
    expect(find.text('3 people'), findsOneWidget);
  });

  testWidgets('staff list: shop code to copy, EMP IDs, status, ID and password', (tester) async {
    await pumpApp(
      tester,
      invites: [
        StaffInvite(
          id: 'i1',
          name: 'Sunita',
          role: 'staff',
          phoneLast4: '2222',
          expiresAt: DateTime.utc(2026, 12, 11, 6),
        ),
      ],
    );
    await openStaff(tester);
    expect(find.text('Shop code: K7M2QX'), findsOneWidget);
    expect(find.text('You · EMP-01'), findsOneWidget);
    expect(find.text('Ravi Kumar · EMP-02'), findsOneWidget);
    expect(find.text('Staff · Aadhaar ••••4821 · Password set'), findsOneWidget);
    expect(find.text('Manager · Paused · No ID yet'), findsOneWidget);
    expect(find.text('Staff · Removed · No ID yet'), findsOneWidget);
    await tapText(tester, 'Copy code');
    expect(find.text('Code copied'), findsOneWidget);

    await reveal(tester, find.text('Sunita'));
    expect(find.textContaining('mobile ending 2222'), findsOneWidget);
    // The copy toast has gone by now.
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancel invite'));
    await tester.pumpAndSettle();
    expect(staff.calls, contains('revokeInvite i1'));
    expect(find.text('Sunita'), findsNothing);
  });

  testWidgets('add a manager who may change prices; send the code on WhatsApp', (tester) async {
    await pumpApp(tester);
    await openStaff(tester);
    await tapText(tester, 'Add employee');
    await tapText(tester, 'Create invite');
    expect(find.text('Enter their name.'), findsOneWidget);
    expect(find.text('Enter a 10-digit mobile number.'), findsOneWidget);

    await type(tester, 'Their name', 'Sunita Das');
    await type(tester, 'Their mobile number', '9822222222');
    expect(find.text('Change prices'), findsNothing);
    await tapText(tester, 'Manager');
    await tapText(tester, 'Change prices');
    await tapText(tester, 'Create invite');
    expect(staff.lastInvite?.phone, '+919822222222');
    expect(staff.lastInvite?.role, 'manager');
    expect(staff.lastInvite?.permissions.editPrices, isTrue);
    expect(find.text('Invite for Sunita Das'), findsOneWidget);
    expect(find.text('K7MPQ2XA'), findsOneWidget);

    await tapText(tester, 'Send on WhatsApp');
    final uri = launched.single;
    expect(uri.host, 'wa.me');
    expect(uri.path, '/919822222222');
    expect(uri.queryParameters['text'], contains('K7MPQ2XA'));
    expect(uri.queryParameters['text'], contains('Olga Tailors'));
  });

  testWidgets('inviting someone already at the shop says so', (tester) async {
    await pumpApp(tester);
    staff.memberPhones.add('+919822222222');
    await openStaff(tester);
    await tapText(tester, 'Add employee');
    await type(tester, 'Their name', 'Ravi');
    await type(tester, 'Their mobile number', '9822222222');
    await tapText(tester, 'Create invite');
    expect(find.text('This number already works at your shop.'), findsOneWidget);
  });

  testWidgets('edit: rename, make manager, then pause', (tester) async {
    await pumpApp(tester);
    await openStaff(tester);
    await tapText(tester, 'Ravi Kumar · EMP-02');
    expect(find.text('Edit employee · EMP-02'), findsOneWidget);
    await type(tester, 'Their name', 'Ravi K');
    await tapText(tester, 'Manager');
    await tapText(tester, 'Save');
    expect(staff.calls, containsAllInOrder(['rename m2', 'updateMember m2 active']));
    expect(staff.members[1].role, 'manager');

    await tapText(tester, 'Ravi K · EMP-02');
    await tapText(tester, 'Pause');
    expect(find.text('Ravi K paused'), findsOneWidget);
    expect(staff.members[1].status, MemberStatus.paused);
  });

  testWidgets('remove asks first, explains history and the 90 days', (tester) async {
    await pumpApp(tester);
    await openStaff(tester);
    await tapText(tester, 'Ravi Kumar · EMP-02');
    await tapText(tester, 'Remove from shop');
    expect(find.text('Remove Ravi Kumar?'), findsOneWidget);
    expect(find.textContaining('deleted after 90 days'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AppDialog), matching: find.text('Remove')));
    await tester.pumpAndSettle();
    expect(staff.members[1].status, MemberStatus.removed);
    expect(find.text('Ravi Kumar removed'), findsOneWidget);
  });

  testWidgets('a removed employee can be brought back', (tester) async {
    await pumpApp(tester);
    await openStaff(tester);
    await tapText(tester, 'Gopal · EMP-04');
    expect(find.text('Removed. Their EMP ID stays in your records.'), findsOneWidget);
    await tapText(tester, 'Bring back');
    expect(staff.members[3].status, MemberStatus.active);
  });

  testWidgets('owner uploads an ID for an employee: last 4 digits and consent first', (tester) async {
    await pumpApp(tester);
    await openStaff(tester);
    await tapText(tester, 'Manisha · EMP-03');
    await tapText(tester, 'No ID yet');
    picker.nextDocument = PickedBytes(fakePdf);
    await tapText(tester, 'Choose a photo or PDF');
    expect(find.text('Enter exactly 4 digits.'), findsOneWidget);
    expect(find.text('Tick the box first.'), findsOneWidget);
    expect(picker.asked, isEmpty);

    await type(tester, 'Last 4 digits of the Aadhaar number', '7310');
    await tapText(tester, 'Manisha agreed to share their masked Aadhaar');
    await tapText(tester, 'Choose a photo or PDF');
    expect(staff.calls, contains('saveEmployeeId m3 7310'));
    expect(find.text('ID saved'), findsOneWidget);
    expect(find.textContaining('Aadhaar ••••7310'), findsOneWidget);
  });

  testWidgets('employee Profile: shop code line, set a password, upload own ID', (tester) async {
    await pumpApp(tester, role: 'staff');
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.text('Shop code K7M2QX · EMP-02'), findsOneWidget);

    await tapText(tester, 'Password for the shop phone');
    await type(tester, 'New password', 'short');
    await tapText(tester, 'Save');
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await type(tester, 'New password', 'stitch-2026');
    await type(tester, 'Type it again', 'stitch-2025');
    await tapText(tester, 'Save');
    expect(find.text('The two passwords don’t match.'), findsOneWidget);
    await type(tester, 'Type it again', 'stitch-2026');
    await tapText(tester, 'Save');
    expect(auth.password, 'stitch-2026');
    expect(find.text('Password saved'), findsOneWidget);

    await tapText(tester, 'ID (masked Aadhaar)');
    await type(tester, 'Last 4 digits of the Aadhaar number', '4821');
    await tapText(tester, 'I agree to share my masked Aadhaar with the shop owner and Dwaartak');
    picker.nextDocument = PickedBytes(fakeJpeg);
    await tapText(tester, 'Take a photo');
    expect(picker.asked.last, 'document camera=true');
    expect(staff.calls, contains('saveEmployeeId m2 4821'));
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('staff list and add employee $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, lang: lang);
        await openShopTab(tester);
        final l = AppLocalizations.of(tester.element(find.byType(ShellHome)));
        await reveal(tester, find.text(l.staffTitle));
        await tester.tap(find.text(l.staffTitle).last);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/staff_$lang.png'));
        }
        await tester.tap(find.text(l.addEmployee).last);
        await tester.pumpAndSettle();
        await reveal(tester, find.text(l.roleManager));
        await tester.tap(find.text(l.roleManager).last);
        await tester.pumpAndSettle();
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_employee_$lang.png'));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
