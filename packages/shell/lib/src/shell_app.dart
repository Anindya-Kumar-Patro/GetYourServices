import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show AppRole, Err, authRepositoryProvider, currentUserIdProvider;
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/locale_controller.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/notifications.dart';
import 'package:gys_shell/src/screens.dart';
import 'package:gys_shell/src/session.dart';
import 'package:gys_shell/src/startup.dart';
import 'package:material_ui/material_ui.dart';

/// The app's navigator: a tapped push opens its page from outside any
/// widget's context.
final shellNavigatorKey = GlobalKey<NavigatorState>();

/// The whole app frame for the customer and partner apps.
///
/// splash → (config error | maintenance | update required) → language
/// picker on first launch → sign in (mobile + WhatsApp code) → first-time
/// setup → (partner app) join a shop → home with bottom nav. Theme follows the system
/// light/dark setting; language follows the saved choice.
class GysShellApp extends ConsumerWidget {
  const new({
    required this.title,
    required this.packageName,
    required this.tabs,
    this.role = AppRole.customer,
    this.registerShop,
    this.openNotification,
    this.shopTabs,
    this.openShopNotification,
    super.key,
  });

  /// Set in the one Dwaartak app: shop mode's tabs. The app then switches
  /// between [tabs] (customer) and these by [appModeProvider], and [role]
  /// is ignored.
  final List<ShellTab>? shopTabs;

  /// What a tapped shop notification opens (with [shopTabs]).
  final NotificationOpener? openShopNotification;

  /// What a tapped notification opens (an order, a request).
  final NotificationOpener? openNotification;

  /// Partner app: the register-a-shop form, offered when the person has no
  /// shop yet.
  final WidgetBuilder? registerShop;

  /// Customer or partner app: decides consents' source and whether the
  /// person must belong to a shop.
  final AppRole role;

  /// Task-switcher title, e.g. "Dwaartak".
  final String title;

  /// Play Store id for the update screen.
  final String packageName;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(localeProvider);
    final locale = chosen ?? deviceLocale(context);
    final shop = shopTabs;
    final dual = shop != null;
    // Supabase starts inside the startup gate below: nothing here may touch
    // the session until it's ready (the Supabase client doesn't exist yet).
    final ready = dual && ref.watch(supabaseReadyProvider).hasValue;
    final uid = ready ? ref.watch(currentUserIdProvider).value : null;
    final shared = uid != null && ref.watch(authRepositoryProvider).sharedDeviceSession;
    if (ready) {
      // Each sign-in starts where the account belongs (see appModeProvider).
      // Idempotent: it decides once per signed-in account.
      final shops = uid == null ? null : ref.watch(membershipsProvider);
      final failed = shops != null && (shops.hasError || shops.value is Err);
      final list = shops?.value?.valueOrNull;
      unawaited(Future.microtask(() => ref.read(appModeProvider.notifier).onSession(uid, list, shopsFailed: failed)));
    }
    final decided = dual ? ref.watch(appModeProvider) : role;
    final mode = !dual ? role : (shared ? AppRole.partner : (decided ?? AppRole.customer));
    // A fresh sign-in waits on the splash until its mode is known, instead of
    // flashing customer Home first.
    final deciding = dual && uid != null && decided == null && !shared;
    final isShop = mode == AppRole.partner;
    return ProviderScope(
      overrides: [
        appRoleProvider.overrideWithValue(mode),
        dualModeProvider.overrideWithValue(dual),
        registerShopBuilderProvider.overrideWithValue(registerShop),
        notificationOpenerProvider.overrideWithValue(isShop && dual ? openShopNotification : openNotification),
      ],
      child: MaterialApp(
        navigatorKey: shellNavigatorKey,
        title: title,
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: GysLocales.supported,
        localizationsDelegates: GysLocales.delegates,
        theme: AppTheme.light(locale),
        darkTheme: AppTheme.dark(locale),
        home: deciding
            ? const _ModeSplash()
            : _StartupGate(key: ValueKey(mode), packageName: packageName, tabs: isShop && shop != null ? shop : tabs),
      ),
    );
  }
}

class _StartupGate extends ConsumerWidget {
  const new({required this.packageName, required this.tabs, super.key});

  final String packageName;
  final List<ShellTab> tabs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Restore the saved language once start-up has read it.
    ref.listen(startupProvider, (_, next) {
      if (next.value case StartupReady(:final languageCode)) {
        ref.read(localeProvider.notifier).restore(languageCode);
      }
    });
    final startup = ref.watch(startupProvider);
    final chosen = ref.watch(localeProvider);
    final m = AppMotion.of(context);

    final page = switch (startup) {
      AsyncData(value: StartupConfigError(:final message)) => ConfigErrorScreen(message: message),
      AsyncData(value: StartupMaintenance()) => const MaintenanceScreen(),
      AsyncData(value: StartupUpdateRequired()) => UpdateRequiredScreen(packageName: packageName),
      AsyncData(value: StartupReady(:final languageCode)) when chosen == null && languageCode == null =>
        LanguagePickerScreen(initial: deviceLocale(context)),
      AsyncData(value: StartupReady()) when chosen != null => SessionGate(home: ShellHome(tabs: tabs)),
      // Unexpected start-up error: treat as an outage, offer retry.
      AsyncError() => const MaintenanceScreen(),
      _ => Scaffold(
        body: BrandSplash(name: context.l10n.brandName, tagline: context.l10n.brandTagline),
      ),
    };

    // A quick cross-fade between start-up states; none with reduced motion.
    return AnimatedSwitcher(
      duration: m.emphasis,
      reverseDuration: m.exitFor(m.emphasis),
      switchInCurve: AppMotion.emphasisCurve,
      child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
    );
  }
}

/// The brand splash while a fresh sign-in's mode is decided (a moment).
class _ModeSplash extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BrandSplash(name: context.l10n.brandName, tagline: context.l10n.brandTagline),
  );
}
