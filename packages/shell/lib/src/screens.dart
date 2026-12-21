import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/locale_controller.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/mode_ui.dart';
import 'package:gys_shell/src/notifications.dart';
import 'package:gys_shell/src/push.dart';
import 'package:gys_shell/src/session.dart';
import 'package:gys_shell/src/shell_app.dart' show shellNavigatorKey;
import 'package:gys_shell/src/startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const _languages = [
  LanguageOption(code: 'or', nativeName: 'ଓଡ଼ିଆ', englishName: 'Odia'),
  LanguageOption(code: 'hi', nativeName: 'हिन्दी', englishName: 'Hindi'),
  LanguageOption(code: 'en', nativeName: 'English', englishName: 'English'),
];

/// First launch: pick a language. The title is in all three languages
/// because the person has not chosen yet; the button and hint switch to
/// the selected language as they tap, so they see what they are choosing.
class LanguagePickerScreen extends ConsumerStatefulWidget {
  const new({required this.initial, super.key});

  final Locale initial;

  @override
  ConsumerState<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends ConsumerState<LanguagePickerScreen> {
  late String _code = widget.initial.languageCode;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final picked = lookupAppLocalizations(Locale(_code));
    final pickedType = AppTypography.forLocale(Locale(_code), ink: c.ink);
    final titles = [for (final o in _languages) lookupAppLocalizations(Locale(o.code)).chooseLanguage];

    return Scaffold(
      body: SafeArea(
        // Laptops and tablets: the same centred column as the sign-in screens.
        child: LayoutBuilder(
          builder: (context, box) => ListView(
            padding: EdgeInsets.fromLTRB(
              contentSide(box.maxWidth),
              AppSpacing.s40,
              contentSide(box.maxWidth),
              AppSpacing.s24,
            ),
            children: [
              const Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 48)),
              const SizedBox(height: AppSpacing.s24),
              Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, title) in titles.indexed)
                      Text(title, style: AppTypography.forLocale(Locale(_languages[i].code), ink: c.ink).h2),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              LanguageSwitcher(options: _languages, selected: _code, onChanged: (code) => setState(() => _code = code)),
              const SizedBox(height: AppSpacing.s16),
              Text(picked.changeLaterHint, style: pickedType.bodySm.copyWith(color: c.ink2)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: BottomActionColumn(
          child: AppButton(
            label: picked.continueLabel,
            expand: true,
            haptic: true,
            loading: _saving,
            onPressed: () async {
              setState(() => _saving = true);
              await ref.read(localeProvider.notifier).choose(_code);
            },
          ),
        ),
      ),
    );
  }
}

/// Maintenance or backend outage. Retry reruns start-up.
class MaintenanceScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final retrying = ref.watch(startupProvider).isLoading;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ErrorState(
              icon: AppIcons.settings,
              title: l.maintenanceTitle,
              body: l.maintenanceBody,
              retryLabel: l.retry,
              retrying: retrying,
              onRetry: () => ref.invalidate(startupProvider),
            ),
          ),
        ),
      ),
    );
  }
}

/// This build is below `app_config.min_version`.
class UpdateRequiredScreen extends StatelessWidget {
  const new({required this.packageName, super.key});

  /// Play Store id, e.g. "in.dwaartak.app".
  final String packageName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: EmptyState(
              title: l.updateTitle,
              body: l.updateBody,
              actionLabel: l.updateAction,
              onAction: () => unawaited(
                launchUrl(
                  Uri.parse('https://play.google.com/store/apps/details?id=$packageName'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Developer-facing only: the build was run without its env file.
class ConfigErrorScreen extends StatelessWidget {
  const new({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.forLocale(const Locale('en'), ink: AppColors.of(context).ink);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Build config missing', style: t.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(message, style: t.body),
              const SizedBox(height: AppSpacing.s16),
              Text('Run with: flutter run --flavor dev --dart-define-from-file=../../.env.dev', style: t.bodySm),
            ],
          ),
        ),
      ),
    );
  }
}

/// One top-level tab.
@immutable
class ShellTab {
  const new({required this.icon, required this.label, required this.builder});

  final IconData icon;
  final String Function(AppLocalizations l) label;

  /// Null = a "coming soon" placeholder (built in a later section).
  final WidgetBuilder? builder;
}

/// Home: bottom nav (a rail on wide screens), the offline banner, and each
/// tab's page.
class ShellHome extends ConsumerStatefulWidget {
  const new({required this.tabs, super.key});

  final List<ShellTab> tabs;

  @override
  ConsumerState<ShellHome> createState() => _ShellHomeState();
}

// Per launch, not per Home: the one app rebuilds Home when it switches mode.
bool _initialOpenHandled = false;
Map<String, String>? _pendingPush;

/// Tests: forget which push launched the app.
@visibleForTesting
void resetPushOpenState() {
  _initialOpenHandled = false;
  _pendingPush = null;
}

class _ShellHomeState extends ConsumerState<ShellHome> {
  int _index = 0;
  StreamSubscription<Map<String, String>>? _opened;

  @override
  void initState() {
    super.initState();
    // Register this device for pushes, and open what a tapped push is about.
    final push = ref.read(pushServiceProvider(pushRoleOf(ref)));
    _opened = push.opened.listen(_openPush);
    // The push that launched the app, once per launch (Home is rebuilt when
    // the one app switches mode).
    if (!_initialOpenHandled) {
      _initialOpenHandled = true;
      unawaited(push.initialOpen().then((d) => d == null ? null : _openPush(d)));
    }
    // A push for the other mode switched mode first; open it now.
    if (_pendingPush case final data?) {
      _pendingPush = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPush(data));
    }
  }

  @override
  void dispose() {
    unawaited(_opened?.cancel());
    super.dispose();
  }

  void _openPush(Map<String, String> data) {
    final id = data['notification_id'];
    final kind = data['kind'];
    final nav = shellNavigatorKey.currentContext;
    if (id == null || kind == null || nav == null || !mounted) return;
    // The one app: a push for the other mode switches to it, then opens.
    if (ref.read(dualModeProvider)) {
      final want = data['audience'] == 'shop' ? AppRole.partner : AppRole.customer;
      if (want != ref.read(appRoleProvider)) {
        if (want == AppRole.customer && ref.read(authRepositoryProvider).sharedDeviceSession) return;
        _pendingPush = data;
        unawaited(ref.read(appModeProvider.notifier).set(want));
        return;
      }
    }
    ref.invalidate(notificationsProvider);
    unawaited(ref.read(notificationsRepositoryProvider).markRead([id]));
    ref
        .read(notificationOpenerProvider)
        ?.call(
          nav,
          AppNotification(
            id: id,
            kind: kind,
            createdAt: DateTime.now(),
            orderId: data['order_id'],
            threadId: data['thread_id'],
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final online = ref.watch(isOnlineProvider).value ?? true;
    ref.watch(pushRegistrationProvider(pushAppOf(ref)));
    final tab = widget.tabs[_index];
    // Android: Back on another tab returns to the first tab; Back there
    // leaves the app.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _index = 0);
      },
      child: AppNavScaffold(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        destinations: [for (final t in widget.tabs) AppNavDestination(icon: t.icon, label: t.label(l))],
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              OfflineBanner(visible: !online, message: l.offline),
              Expanded(
                child:
                    tab.builder?.call(context) ??
                    Center(
                      child: EmptyState(title: tab.label(l), body: l.comingSoon),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Profile tab: the app's own groups ([top], e.g. Saved shops), language,
/// then log out and delete account. Changing the language rebuilds the whole
/// app in the new language, no restart.
class ProfilePlaceholder extends ConsumerWidget {
  const new({this.top = const [], super.key});

  /// Groups shown above the settings, in order.
  final List<Widget> top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final code = Localizations.localeOf(context).languageCode;
    final current = _languages.firstWhere((o) => o.code == code, orElse: () => _languages.last);
    return LayoutBuilder(
      builder: (context, box) {
        // Centre the column on wide windows (landscape, tablets) instead of
        // stretching rows edge to edge.
        final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.screen, side, AppSpacing.screen),
          children: [
            // The one app: switch between customer and shop mode, first.
            if (ref.watch(dualModeProvider)) ...[const ModeSwitchGroup(), const SizedBox(height: AppSpacing.s24)],
            for (final group in top) ...[group, const SizedBox(height: AppSpacing.s24)],
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: AppIcons.language,
                  title: l.settingsLanguage,
                  value: current.nativeName,
                  onTap: () => showAppBottomSheet<void>(
                    context,
                    builder: (sheet) => AppBottomSheet(
                      title: l.settingsLanguage,
                      closeLabel: l.close,
                      child: LanguageSwitcher(
                        options: _languages,
                        selected: code,
                        onChanged: (c) async {
                          Navigator.of(sheet).pop();
                          await ref.read(localeProvider.notifier).choose(c);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            const AccountSettingsGroup(),
          ],
        );
      },
    );
  }
}

/// Side padding that keeps a page's column at most [AppSpacing.contentMaxWidth]
/// wide and centred (laptops, tablets, landscape), never less than the
/// screen margin.
double contentSide(double width) =>
    ((width - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);

/// A page's pinned bottom action, on the same centred column as its content.
class BottomActionColumn extends StatelessWidget {
  const new({required this.child, this.bottom = AppSpacing.s16, super.key});

  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: EdgeInsets.fromLTRB(contentSide(box.maxWidth), AppSpacing.s8, contentSide(box.maxWidth), bottom),
      child: child,
    ),
  );
}
