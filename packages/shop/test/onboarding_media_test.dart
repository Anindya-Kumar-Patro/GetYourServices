import 'dart:typed_data';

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
import 'package:gys_shop/src/photos.dart';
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
);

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

List<ShopPhoto> _work(int n) => [
  for (var i = 0; i < n; i++)
    ShopPhoto(id: 'w$i', kind: PhotoKind.work, path: 'p1/w$i.jpg', url: 'https://example.invalid/w$i.jpg', sort: i),
];

/// Every required item done (location still optional).
List<SetupStep> _ready() => [
  for (final s in emptyChecklist()) SetupStep(item: s.item, done: s.required, required: s.required),
];

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  late List<ShopMembership> memberships;

  late FakeShopSetupRepository setup;
  late FakeShopMediaRepository media;
  late _FakePicker picker;
  late FakeLocationService location;

  Future<void> pumpApp(
    WidgetTester tester, {
    String role = 'owner',
    String lang = 'en',
    List<SetupStep>? steps,
    List<ShopPhoto>? photos,
    List<ShopDocument> docs = const [],
    ShopStatus status = ShopStatus.draft,
  }) async {
    setup = FakeShopSetupRepository(steps: steps);
    media = FakeShopMediaRepository(photos: photos, docs: docs);
    picker = _FakePicker();
    location = FakeLocationService()..precise = const LocationFound(20.3548761, 85.8193245);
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
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(profile: onboardedProfile, memberships: memberships),
          ),
          shopSetupRepositoryProvider.overrideWithValue(setup),
          staffRepositoryProvider.overrideWithValue(FakeStaffRepository()),
          priceListRepositoryProvider.overrideWithValue(FakePriceListRepository()),
          shopFeesRepositoryProvider.overrideWithValue(FakeShopFeesRepository()),
          shopMediaRepositoryProvider.overrideWithValue(media),
          mediaPickerProvider.overrideWithValue(picker),
          photoImageProvider.overrideWithValue((url) => null),
          locationServiceProvider.overrideWithValue(location),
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

  Future<void> openPhotos(WidgetTester tester) async {
    await openShopTab(tester);
    await tapText(tester, 'Shop photos');
  }

  testWidgets('add the shop front from the camera, then replace it', (tester) async {
    await pumpApp(tester);
    await openPhotos(tester);
    picker.nextPhotos = [fakeJpeg];
    await tester.tap(find.widgetWithText(AppButton, 'Add photo').first);
    await tester.pumpAndSettle();
    await tapText(tester, 'Take a photo');
    expect(picker.asked.last, 'photos camera=true limit=1');
    expect(media.calls, contains('addPhoto front'));
    expect(find.text('Photo added'), findsOneWidget);
    expect(find.text('Replace photo'), findsOneWidget);

    await tapText(tester, 'Replace photo');
    await tapText(tester, 'Choose from gallery');
    expect(media.photoList.where((p) => p.kind == PhotoKind.front), hasLength(1));
  });

  testWidgets('work photos: several at once from the gallery, count shown', (tester) async {
    await pumpApp(tester, photos: _work(2));
    await openPhotos(tester);
    expect(find.text('2 of 5 needed'), findsOneWidget);
    picker.nextPhotos = [fakeJpeg, fakeJpeg, fakeJpeg];
    await tapText(tester, 'Add photos');
    await tapText(tester, 'Choose from gallery');
    expect(picker.asked.last, 'photos camera=false limit=20');
    expect(find.text('3 photos added'), findsOneWidget);
    expect(find.text('5 photos'), findsOneWidget);
    expect(media.photoList.map((p) => p.sort), [0, 1, 2, 3, 4]);
  });

  testWidgets('a file that is not a photo is refused with a reason', (tester) async {
    await pumpApp(tester);
    await openPhotos(tester);
    picker.nextPhotos = [fakePdf.sublist(4)];
    await tapText(tester, 'Add photos');
    await tapText(tester, 'Choose from gallery');
    expect(find.text('Choose a photo (JPG, PNG) or a PDF.'), findsOneWidget);
    expect(media.photoList, isEmpty);
  });

  testWidgets('a work photo: move it later, then remove it', (tester) async {
    await pumpApp(tester, photos: _work(3));
    await openPhotos(tester);
    await tester.tap(find.bySemanticsLabel('Work photo 1'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Move later');
    expect(media.calls, contains('arrange w1,w0,w2'));

    await tester.tap(find.bySemanticsLabel('Work photo 3'));
    await tester.pumpAndSettle();
    expect(find.text('Move later'), findsNothing);
    await tapText(tester, 'Remove photo');
    expect(find.text('Remove this photo?'), findsOneWidget);
    await tapText(tester, 'Remove');
    expect(media.calls, contains('removePhoto w2'));
    expect(find.text('2 of 5 needed'), findsOneWidget);
  });

  testWidgets('documents: upload ID proof as a PDF; a sent-back one shows the reason', (tester) async {
    await pumpApp(
      tester,
      docs: [
        ShopDocument(
          id: 'd0',
          kind: DocKind.shopProof,
          status: DocStatus.rejected,
          note: 'The bill is not readable',
          uploadedAt: DateTime.utc(2026, 12, 8, 6),
        ),
      ],
    );
    await openShopTab(tester);
    await tapText(tester, 'Documents');
    expect(find.text('Not uploaded'), findsOneWidget);
    expect(find.text('Sent back'), findsOneWidget);
    expect(find.text('Reason from Dwaartak: The bill is not readable'), findsOneWidget);

    picker.nextDocument = PickedBytes(fakePdf);
    await tapText(tester, 'Upload');
    await tapText(tester, 'Choose a photo or PDF');
    expect(media.calls, contains('addDocument idProof'));
    expect(find.text('Document uploaded'), findsOneWidget);
    expect(find.text('Being checked'), findsOneWidget);
  });

  testWidgets('documents: a file over 10 MB is refused before upload', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    await tapText(tester, 'Documents');
    picker.nextDocument = const PickedTooBig();
    await tapText(tester, 'Upload');
    await tapText(tester, 'Take a photo');
    expect(find.text('This file is over 10 MB. Choose a smaller one.'), findsOneWidget);
    expect(media.calls.where((c) => c.startsWith('addDocument')), isEmpty);
  });

  testWidgets('agreement: ₹99 a month shown, must tick, accepted with device facts', (tester) async {
    await pumpApp(tester);
    await openShopTab(tester);
    expect(find.text('To accept'), findsOneWidget);
    await tapText(tester, 'Partner agreement');
    expect(find.textContaining('Monthly fee: ₹99 a month'), findsOneWidget);
    expect(find.textContaining('no commission on your orders'), findsOneWidget);
    await tapText(tester, 'Accept');
    expect(find.text('Tick the box to agree first.'), findsOneWidget);
    expect(media.calls, isNot(contains('accept')));
    await tapText(tester, 'I have read this and I agree');
    await tapText(tester, 'Accept');
    expect(media.acceptedWith, {'platform': 'android', 'app': 'dwaartak', 'app_version': '0.1.0', 'language': 'en'});
    expect(find.text('Agreement accepted'), findsWidgets);
  });

  testWidgets('managers see no documents or agreement', (tester) async {
    await pumpApp(tester, role: 'manager');
    await openShopTab(tester);
    expect(find.text('Documents'), findsNothing);
    expect(find.text('Only the owner can see and upload documents.'), findsOneWidget);
  });

  testWidgets('not ready: no send button, says what to do', (tester) async {
    await pumpApp(tester);
    await reveal(tester, find.text('Finish every item marked To do to send your shop for approval.'));
    expect(find.text('Send for approval'), findsNothing);
  });

  testWidgets('ready: send for approval, confirm, Home shows the review note', (tester) async {
    await pumpApp(tester, steps: _ready());
    await tapText(tester, 'Send for approval');
    expect(find.text('Send your shop for approval?'), findsOneWidget);
    // Approval flips the status; the shop list reloads with it.
    memberships[0] = _shop(status: ShopStatus.submitted);
    await tester.tap(find.descendant(of: find.byType(AppDialog), matching: find.text('Send for approval')));
    await tester.pumpAndSettle();
    expect(media.calls, contains('submit'));
    expect(find.text('Sent for approval'), findsWidgets);
    expect(find.text('We’re checking your shop'), findsOneWidget);
  });

  testWidgets('a manager is told only the owner can send', (tester) async {
    await pumpApp(tester, role: 'manager', steps: _ready());
    await reveal(tester, find.text('Only the owner can send the shop for approval.'));
    expect(find.text('Send for approval'), findsNothing);
  });

  testWidgets('location from the checklist: I am at the shop', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Shop location');
    await tapText(tester, 'I’m at the shop: use this spot');
    expect(setup.savedLocation, (20.3548761, 85.8193245));
    expect(find.text('Location set'), findsOneWidget);
  });

  testWidgets('location: approximate only explains Precise location', (tester) async {
    await pumpApp(tester);
    location.precise = const LocationMissing(LocationProblem.imprecise);
    await tapText(tester, 'Shop location');
    await tapText(tester, 'I’m at the shop: use this spot');
    expect(find.textContaining('Turn on Precise location'), findsOneWidget);
    await tapText(tester, 'Open settings');
    expect(location.openedSettingsFor, LocationProblem.imprecise);
    expect(setup.savedLocation, isNull);
  });

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('photos, documents, agreement $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(
          tester,
          lang: lang,
          photos: [
            const ShopPhoto(id: 'f', kind: PhotoKind.front, path: 'p1/f.jpg', url: 'u'),
            ..._work(3),
          ],
          docs: [
            ShopDocument(
              id: 'd1',
              kind: DocKind.idProof,
              status: DocStatus.pending,
              uploadedAt: DateTime.utc(2026, 12, 8, 6),
            ),
          ],
        );
        await openShopTab(tester);
        final l = AppLocalizations.of(tester.element(find.byType(ShellHome)));
        for (final (name, title) in [
          ('photos', l.photosTitle),
          ('documents', l.documentsTitle),
          ('agreement', l.setupAgreement),
        ]) {
          await reveal(tester, find.text(title));
          await tester.tap(find.text(title).last);
          await tester.pumpAndSettle();
          if (scale == goldenScale) {
            await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_$lang.png'));
          }
          expect(tester.takeException(), isNull);
          await tester.tap(find.byType(FormBackButton).last);
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
