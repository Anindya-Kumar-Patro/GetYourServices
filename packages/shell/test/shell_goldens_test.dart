import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_design_system/testing.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The shell screens at phone size: light/dark × en/or/hi × 100/200% text.
/// A 200% overflow fails the test before the golden compares.
/// Chats for this file's tests (replaced in setUp where needed).
FakeChatRepository chatFake = FakeChatRepository();

void main() {
  setUp(() => chatFake = FakeChatRepository());
  setUpAll(loadAppFonts);

  final screens = <String, Widget Function()>{
    'splash': () => Builder(
      builder: (context) => Scaffold(
        body: BrandSplash(name: context.l10n.brandName, tagline: context.l10n.brandTagline),
      ),
    ),
    'language_picker': () => const LanguagePickerScreen(initial: Locale('or')),
    'maintenance': () => const MaintenanceScreen(),
    'update_required': () => const UpdateRequiredScreen(packageName: 'in.dwaartak.app'),
    'sign_in': () => const SignInScreen(),
    'confirm_phone': () => const ConfirmPhoneScreen(),
    'profile_setup': () => const ProfileSetupScreen(),
    'join_shop': () => const JoinShopScreen(),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final dark in [false, true]) {
      for (final lang in ['en', 'or', 'hi']) {
        for (final scale in [1.0, 2.0]) {
          final id = '${name}_${dark ? 'dark' : 'light'}_${lang}_${scale == 1 ? '100' : '200'}';
          testWidgets('shell $id', (tester) async {
            tester.view
              ..physicalSize = const Size(390 * 2, 844 * 2)
              ..devicePixelRatio = 2;
            addTearDown(tester.view.reset);
            final locale = Locale(lang);
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  startupProvider.overrideWith((ref) async => const StartupMaintenance()),
                  languagePreferenceProvider.overrideWithValue(_NoopPreference()),
                  chatRepositoryProvider.overrideWithValue(chatFake),
                  notificationsRepositoryProvider.overrideWithValue(FakeNotificationsRepository()),
                  shopOrdersRepositoryProvider.overrideWithValue(FakeShopOrdersRepository()),
                  authRepositoryProvider.overrideWithValue(FakeAuthRepository(googleAvailable: true)),
                  accountRepositoryProvider.overrideWithValue(FakeAccountRepository()),
                ],
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  locale: locale,
                  supportedLocales: GysLocales.supported,
                  localizationsDelegates: GysLocales.delegates,
                  theme: dark ? AppTheme.dark(locale) : AppTheme.light(locale),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
                    child: child!,
                  ),
                  home: screen(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            // Only the default size per screen is committed; others check overflow.
            if (!dark && scale == 1 || lang == 'or' && scale == 2) {
              await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$id.png'));
            }
          });
        }
      }
    }
  }
}

class _NoopPreference implements LanguagePreference {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String code) async {}
}
