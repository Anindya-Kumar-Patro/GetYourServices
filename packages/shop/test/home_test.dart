import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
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

/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'or', 'hi']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('partner home $lang ${scale == 1 ? '100' : '200'}', (tester) async {
        tester.view
          ..physicalSize = const Size(390 * 2, 844 * 2)
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
              isOnlineProvider.overrideWith((ref) => Stream.value(lang != 'hi')),
              chatRepositoryProvider.overrideWithValue(chatFake),
              notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
              shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedInAs: 'u1')),
              accountRepositoryProvider.overrideWithValue(
                FakeAccountRepository(
                  profile: onboardedProfile,
                  memberships: [
                    const ShopMembership(
                      partnerId: 'p1',
                      shopName: 'Olga Tailors',
                      role: 'owner',
                      employeeCode: 'EMP-01',
                    ),
                  ],
                ),
              ),
            ],
            child: GysShellApp(title: 'Test', packageName: 'in.dwaartak.pro', tabs: shopTabs),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ShellHome), findsOneWidget);
        // Every tab renders without overflow.
        for (var i = shopTabs.length - 1; i >= 0; i--) {
          await tester.tap(find.byType(NavigationDestination).at(i));
          await tester.pumpAndSettle();
        }
        if (scale == goldenScale) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_$lang.png'));
        }
      });
    }
  }
}
