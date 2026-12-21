import 'dart:async';

import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, LengthLimitingTextInputFormatter, TextEditingValue, TextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/mode_ui.dart';
import 'package:gys_shell/src/push.dart';
import 'package:gys_shell/src/screens.dart' show BottomActionColumn;
import 'package:gys_shell/src/shop_code_sign_in.dart';
import 'package:material_ui/material_ui.dart';

/// Which app this is (set by `GysShellApp`).
final appRoleProvider = Provider<AppRole>((ref) => AppRole.customer);

/// The signed-in person's profile; refetched when the user changes.
final profileProvider = FutureProvider<Result<Profile>>((ref) async {
  final uid = ref.watch(currentUserIdProvider).value;
  if (uid == null) return const Err(UnauthorizedFailure());
  return await ref.watch(accountRepositoryProvider).fetchProfile();
});

/// Shops the person works at (partner app).
final membershipsProvider = FutureProvider<Result<List<ShopMembership>>>((ref) async {
  final uid = ref.watch(currentUserIdProvider).value;
  if (uid == null) return const Ok([]);
  return await ref.watch(accountRepositoryProvider).memberships();
});

/// Partner app: builds the register-a-shop form (set by `GysShellApp`).
/// Null = joining by invite code is the only way in.
final registerShopBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// The shop picked on the shop picker (partner app, several shops). Cleared
/// when the person changes; "Switch shop" in Profile clears it too.
final selectedShopIdProvider = NotifierProvider<SelectedShopId, String?>(SelectedShopId.new);

class SelectedShopId extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentUserIdProvider);
    return null;
  }

  // A method reads better at call sites (`select(null)` = show the picker).
  // ignore: use_setters_to_change_properties
  void select(String? partnerId) => state = partnerId;
}

/// The shop the partner app works in: the only one, or the one picked.
/// Null while loading, with no shop, or before picking among several.
final currentShopProvider = Provider<ShopMembership?>((ref) {
  final list = ref.watch(membershipsProvider).value?.valueOrNull;
  if (list == null || list.isEmpty) return null;
  if (list.length == 1) return list.single;
  final picked = ref.watch(selectedShopIdProvider);
  return list.where((m) => m.partnerId == picked).firstOrNull;
});

final areasProvider = FutureProvider<Result<List<AreaItem>>>((ref) => ref.watch(accountRepositoryProvider).areas());

/// A Google sign-in whose mobile belongs to an older account: the number
/// that [SignInScreen] should verify and then link Google to. Null normally.
final pendingGoogleLinkProvider = NotifierProvider<PendingGoogleLink, String?>(PendingGoogleLink.new);

class PendingGoogleLink extends Notifier<String?> {
  @override
  String? build() => null;

  String? get phone => state;
  set phone(String? value) => state = value;
}

/// After the language is chosen: sign in → (Google) confirm mobile →
/// first-time setup → (partner) join a shop → [home].
class SessionGate extends ConsumerWidget {
  const new({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserIdProvider);
    final role = ref.watch(appRoleProvider);
    final m = AppMotion.of(context);

    Widget page;
    if (uid case AsyncData(value: null)) {
      page = const SignInScreen();
    } else if (uid case AsyncData()) {
      page = switch (ref.watch(profileProvider)) {
        // Every account needs a verified mobile (Google sign-ins confirm one).
        AsyncData(value: Ok(value: final p)) when p.phone == null => const ConfirmPhoneScreen(),
        AsyncData(value: Ok(value: final p)) when !p.onboarded => const ProfileSetupScreen(),
        AsyncData(value: Ok()) when role == AppRole.partner => _partnerPage(ref),
        AsyncData(value: Ok()) => home,
        AsyncData(value: Err()) || AsyncError() => _LoadError(onRetry: () => ref.invalidate(profileProvider)),
        _ => const _Loading(),
      };
    } else {
      page = const _Loading();
    }

    return AnimatedSwitcher(
      duration: m.emphasis,
      reverseDuration: m.exitFor(m.emphasis),
      switchInCurve: AppMotion.emphasisCurve,
      child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
    );
  }

  /// Partner app: no shop → join one; several → pick one; else [home]. Keeps
  /// the current page while the list refreshes (pull to refresh on Home).
  Widget _partnerPage(WidgetRef ref) {
    final shops = ref.watch(membershipsProvider);
    return switch (shops.value) {
      Ok(value: final list) when list.isEmpty =>
        ref.watch(registerShopBuilderProvider) == null ? const JoinShopScreen() : const PartnerStartScreen(),
      Ok() when ref.watch(currentShopProvider) == null => const ShopPickerScreen(),
      Ok() => home,
      Err() => _LoadError(onRetry: () => ref.invalidate(membershipsProvider)),
      null when shops.hasError => _LoadError(onRetry: () => ref.invalidate(membershipsProvider)),
      null => const _Loading(),
    };
  }
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BrandSplash(name: context.l10n.brandName, tagline: context.l10n.brandTagline),
  );
}

class _LoadError extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ErrorState(title: l.somethingWrong, body: l.profileLoadError, retryLabel: l.retry, onRetry: onRetry),
          ),
        ),
      ),
    );
  }
}

/// A page with the brand mark (or a back button), a title, a body and one
/// action pinned to the bottom (above the keyboard). Used by sign-in, setup
/// and the partner app's register-shop form.
class FormPage extends StatelessWidget {
  const new({required this.title, required this.children, this.action, this.body, this.leading, super.key});

  final String title;
  final String? body;
  final List<Widget> children;

  /// Pinned to the bottom; none for pages whose rows are the actions.
  final Widget? action;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Scaffold(
      appBar: leading == null ? null : backAppBar(context, leading: leading!),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
            return ListView(
              padding: EdgeInsets.fromLTRB(
                side,
                leading == null ? AppSpacing.s40 : AppSpacing.s8,
                side,
                AppSpacing.s24,
              ),
              children: [
                if (leading == null) ...[
                  const Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 48)),
                  const SizedBox(height: AppSpacing.s24),
                ],
                Semantics(header: true, child: Text(title, style: t.h2)),
                if (body case final b?) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Text(b, style: t.body.copyWith(color: c.ink2)),
                ],
                const SizedBox(height: AppSpacing.s24),
                ...children,
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: action == null
          ? null
          : SafeArea(
              child: BottomActionColumn(
                bottom: AppSpacing.s16 + MediaQuery.viewInsetsOf(context).bottom,
                child: action!,
              ),
            ),
    );
  }
}

String _failureText(AppLocalizations l, AppFailure f) => switch (f) {
  ValidationFailure(field: 'code') => l.otpError,
  RateLimitedFailure() => l.tooManyTries,
  NetworkFailure() => l.offline,
  ServerFailure(debugMessage: 'auth hook') => l.whatsappUnavailable,
  _ => l.somethingWrong,
};

/// Mobile number, then the WhatsApp code.
class SignInScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  static const _resendAfter = 60;

  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String? _error;
  bool _busy = false;
  bool _googleBusy = false;
  int _wait = 0;
  Timer? _timer;

  /// Verifying an older account so Google can be linked to it.
  bool _linking = false;

  @override
  void initState() {
    super.initState();
    final pending = ref.read(pendingGoogleLinkProvider);
    if (pending != null) {
      // The code was already sent by switchToExistingAccount.
      _sentTo = pending;
      _linking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startCountdown();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _google() async {
    if (_busy || _googleBusy) return;
    setState(() {
      _googleBusy = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleBusy = false);
    if (result case Err(:final failure)) {
      AppToast.show(
        context,
        message: failure is NetworkFailure ? context.l10n.offline : context.l10n.googleSignInError,
        tone: AppToastTone.error,
      );
    }
    // Signed in: the session gate moves on. Closed the sheet: nothing to do.
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _wait = _resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _send({bool resend = false}) async {
    final l = context.l10n;
    final phone = resend ? _sentTo : indianMobileToE164(_phone.text);
    if (phone == null) {
      setState(() => _error = l.fieldPhoneError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).sendCode(phone);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        setState(() {
          _sentTo = phone;
          _code.clear();
        });
        _startCountdown();
        if (resend) AppToast.show(context, message: l.codeResent, tone: AppToastTone.success);
      case Err(:final failure):
        setState(() => _error = _failureText(l, failure));
    }
  }

  Future<void> _verify(String code) async {
    final phone = _sentTo;
    if (phone == null || code.length != 6 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l = context.l10n;
    final auth = ref.read(authRepositoryProvider);
    if (_linking) {
      final result = await auth.verifyCodeAndLinkGoogle(phone, code);
      if (!mounted) return;
      switch (result) {
        case Ok(:final value):
          ref.read(pendingGoogleLinkProvider.notifier).phone = null;
          AppToast.show(
            context,
            message: value ? l.googleLinked : l.googleLinkFailed,
            tone: value ? AppToastTone.success : AppToastTone.neutral,
          );
        case Err(:final failure):
          setState(() {
            _busy = false;
            _error = _failureText(l, failure);
          });
      }
      return;
    }
    final result = await auth.verifyCode(phone, code);
    if (!mounted) return;
    if (result case Err(:final failure)) {
      setState(() {
        _busy = false;
        _error = _failureText(l, failure);
      });
    }
    // On success the session gate moves on by itself.
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final sentTo = _sentTo;
    // Customers only (decided 2026-12-06): shop staff sign in by mobile, since
    // invites and employee IDs are tied to the verified number.
    // The one app shows both: Google for customers, the shop code for staff
    // on a shared shop phone.
    final dual = ref.watch(dualModeProvider);
    final showGoogle =
        (dual || ref.watch(appRoleProvider) == AppRole.customer) && ref.watch(authRepositoryProvider).googleAvailable;

    if (sentTo == null) {
      return FormPage(
        title: l.signInTitle,
        body: l.signInBody,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: l.sendCodeWhatsApp,
              icon: AppIcons.whatsapp,
              expand: true,
              haptic: true,
              loading: _busy,
              onPressed: _googleBusy ? null : _send,
            ),
            if (showGoogle) ...[
              const SizedBox(height: AppSpacing.s12),
              _OrDivider(label: l.signInOr),
              const SizedBox(height: AppSpacing.s12),
              AppButton(
                label: l.continueWithGoogle,
                variant: AppButtonVariant.secondary,
                leading: const GoogleLogo(),
                expand: true,
                loading: _googleBusy,
                onPressed: _busy ? null : _google,
              ),
            ],
            if (dual || ref.watch(appRoleProvider) == AppRole.partner) ...[
              const SizedBox(height: AppSpacing.s4),
              AppButton(
                label: l.shopCodeSignInLink,
                variant: AppButtonVariant.ghost,
                expand: true,
                onPressed: _busy
                    ? null
                    : () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => const ShopCodeSignInScreen())),
              ),
            ],
            const SizedBox(height: AppSpacing.s8),
            Text(
              l.termsNotice,
              style: t.caption.copyWith(color: c.ink3),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        children: [
          AppTextField(
            label: l.fieldPhone,
            controller: _phone,
            hint: l.phoneHint,
            prefixText: '+91 ',
            error: _error,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofocus: true,
            inputFormatters: [_IndianMobileFormatter()],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _send(),
          ),
        ],
      );
    }

    return FormPage(
      title: l.otpTitle,
      body: l.otpSentTo(maskPhone(sentTo)),
      leading: AppIconButton(
        icon: AppIcons.back,
        tooltip: l.changeNumber,
        onPressed: () {
          _timer?.cancel();
          if (_linking) ref.read(pendingGoogleLinkProvider.notifier).phone = null;
          setState(() {
            _sentTo = null;
            _error = null;
            _linking = false;
          });
        },
      ),
      action: AppButton(
        label: l.verifyCode,
        expand: true,
        haptic: true,
        loading: _busy,
        onPressed: () => _verify(_code.text),
      ),
      children: [
        if (_linking) ...[
          Text(l.linkGoogleNote, style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s16),
        ],
        OtpField(
          semanticLabel: l.otpSemantic,
          controller: _code,
          error: _error,
          autofocus: true,
          enabled: !_busy,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onCompleted: _verify,
        ),
        const SizedBox(height: AppSpacing.s16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _wait > 0
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                  child: Text(l.resendIn(_wait), style: t.bodySm.copyWith(color: c.ink3)),
                )
              : AppButton(
                  label: l.resendCode,
                  variant: AppButtonVariant.ghost,
                  icon: AppIcons.retry,
                  onPressed: _busy ? null : () => _send(resend: true),
                ),
        ),
      ],
    );
  }
}

/// Digits only, at most 10 after dropping a pasted "+91" or leading 0.
class _IndianMobileFormatter extends TextInputFormatter {
  final TextInputFormatter _digits = FilteringTextInputFormatter.digitsOnly;
  final LengthLimitingTextInputFormatter _max = LengthLimitingTextInputFormatter(10);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var v = _digits.formatEditUpdate(oldValue, newValue);
    if (v.text.length > 10 && v.text.startsWith('91')) {
      v = TextEditingValue(text: v.text.substring(2));
    } else if (v.text.length > 10 && v.text.startsWith('0')) {
      v = TextEditingValue(text: v.text.substring(1));
    }
    v = _max.formatEditUpdate(oldValue, v);
    return v.copyWith(selection: TextSelection.collapsed(offset: v.text.length));
  }
}

/// First sign-in: name, area, WhatsApp updates consent.
/// A thin rule with "or" in the middle, between two ways to sign in.
class _OrDivider extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Row(
      children: [
        Expanded(child: Divider(color: c.border, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
          child: Text(label, style: t.bodySm.copyWith(color: c.ink3)),
        ),
        Expanded(child: Divider(color: c.border, height: 1)),
      ],
    );
  }
}

/// After a Google sign-in: confirm a mobile number once with a WhatsApp
/// code. If the number already has an account, offer to verify it and add
/// Google to that account instead.
class ConfirmPhoneScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ConfirmPhoneScreen> createState() => _ConfirmPhoneScreenState();
}

class _ConfirmPhoneScreenState extends ConsumerState<ConfirmPhoneScreen> {
  static const _resendAfter = 60;

  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String? _inUse;
  String? _error;
  bool _busy = false;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _wait = _resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _send({bool resend = false}) async {
    final l = context.l10n;
    final phone = resend ? _sentTo : indianMobileToE164(_phone.text);
    if (phone == null) {
      setState(() => _error = l.fieldPhoneError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).sendPhoneConfirmCode(phone);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        setState(() {
          _sentTo = phone;
          _code.clear();
        });
        _startCountdown();
        if (resend) AppToast.show(context, message: l.codeResent, tone: AppToastTone.success);
      case Err(failure: PhoneInUseFailure()):
        setState(() => _inUse = phone);
      case Err(:final failure):
        setState(() => _error = _failureText(l, failure));
    }
  }

  Future<void> _verify(String code) async {
    final phone = _sentTo;
    if (phone == null || code.length != 6 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(authRepositoryProvider).confirmPhone(phone, code);
    if (!mounted) return;
    switch (result) {
      case Ok():
        // The database mirrors the verified number into the profile.
        ref.invalidate(profileProvider);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _error = _failureText(context.l10n, failure);
        });
    }
  }

  Future<void> _useExisting() async {
    final phone = _inUse;
    if (phone == null || _busy) return;
    setState(() => _busy = true);
    // Set first: signing out swaps this screen for SignInScreen, which picks
    // the number up and goes straight to the code.
    ref.read(pendingGoogleLinkProvider.notifier).phone = phone;
    final result = await ref.read(authRepositoryProvider).switchToExistingAccount(phone);
    if (result case Err(:final failure)) {
      ref.read(pendingGoogleLinkProvider.notifier).phone = null;
      if (!mounted) return;
      setState(() => _busy = false);
      AppToast.show(context, message: _failureText(context.l10n, failure), tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final sentTo = _sentTo;
    final inUse = _inUse;

    if (inUse != null) {
      return FormPage(
        title: l.phoneInUseTitle,
        body: l.phoneInUseBody,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(label: l.useExistingAccount, expand: true, loading: _busy, onPressed: _useExisting),
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: l.useDifferentNumber,
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed: _busy ? null : () => setState(() => _inUse = null),
            ),
          ],
        ),
        children: [Text(maskPhone(inUse), style: AppTypography.tabular(t.h3))],
      );
    }

    if (sentTo == null) {
      return FormPage(
        title: l.confirmPhoneTitle,
        body: l.confirmPhoneBody,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: l.sendCodeWhatsApp,
              icon: AppIcons.whatsapp,
              expand: true,
              haptic: true,
              loading: _busy,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: l.logout,
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed: _busy ? null : () => signOutAndForgetDevice(ref),
            ),
          ],
        ),
        children: [
          AppTextField(
            label: l.fieldPhone,
            controller: _phone,
            hint: l.phoneHint,
            prefixText: '+91 ',
            error: _error,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofocus: true,
            inputFormatters: [_IndianMobileFormatter()],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _send(),
          ),
        ],
      );
    }

    return FormPage(
      title: l.otpTitle,
      body: l.otpSentTo(maskPhone(sentTo)),
      leading: AppIconButton(
        icon: AppIcons.back,
        tooltip: l.changeNumber,
        onPressed: () {
          _timer?.cancel();
          setState(() {
            _sentTo = null;
            _error = null;
          });
        },
      ),
      action: AppButton(
        label: l.verifyCode,
        expand: true,
        haptic: true,
        loading: _busy,
        onPressed: () => _verify(_code.text),
      ),
      children: [
        OtpField(
          semanticLabel: l.otpSemantic,
          controller: _code,
          error: _error,
          autofocus: true,
          enabled: !_busy,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onCompleted: _verify,
        ),
        const SizedBox(height: AppSpacing.s16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _wait > 0
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                  child: Text(l.resendIn(_wait), style: t.bodySm.copyWith(color: c.ink3)),
                )
              : AppButton(
                  label: l.resendCode,
                  variant: AppButtonVariant.ghost,
                  icon: AppIcons.retry,
                  onPressed: _busy ? null : () => _send(resend: true),
                ),
        ),
      ],
    );
  }
}

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  // Prefilled from Google when the person signed in that way; editable.
  late final _name = TextEditingController(text: ref.read(authRepositoryProvider).googleName ?? '');
  int? _areaId;
  bool _whatsapp = true;
  bool _busy = false;
  String? _nameError;
  String? _areaError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final name = _name.text.trim();
    setState(() {
      _nameError = name.isEmpty ? l.nameError : null;
      _areaError = _areaId == null ? l.areaError : null;
    });
    final areaId = _areaId;
    if (name.isEmpty || areaId == null) return;
    setState(() => _busy = true);
    final result = await ref
        .read(accountRepositoryProvider)
        .completeSetup(
          name: name,
          areaId: areaId,
          languageCode: Localizations.localeOf(context).languageCode,
          whatsappUpdates: _whatsapp,
          role: ref.read(appRoleProvider),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        ref.invalidate(profileProvider);
      case Err(:final failure):
        AppToast.show(context, message: _failureText(l, failure), tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final areas = ref.watch(areasProvider).value?.valueOrNull ?? const <AreaItem>[];
    return FormPage(
      title: l.setupTitle,
      body: l.setupBody,
      action: AppButton(label: l.continueLabel, expand: true, haptic: true, loading: _busy, onPressed: _save),
      children: [
        AppTextField(
          label: l.fieldName,
          controller: _name,
          error: _nameError,
          maxLength: 60,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
        const SizedBox(height: AppSpacing.s16),
        Text(l.areaSheetTitle, style: t.label.copyWith(color: c.ink)),
        const SizedBox(height: AppSpacing.s8),
        AreaPicker(
          areas: [
            for (final a in areas) AreaOption(id: '${a.id}', name: a.nameFor(lang), keywords: a.names.values.toList()),
          ],
          selectedId: _areaId?.toString(),
          onSelected: (id) => setState(() {
            _areaId = int.parse(id);
            _areaError = null;
          }),
          placeholder: l.chooseArea,
          sheetTitle: l.areaSheetTitle,
          searchHint: l.areaSearch,
          noResultsLabel: l.areaNoResults,
          closeLabel: l.close,
        ),
        if (_areaError case final e?) ...[
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: [
              Icon(AppIcons.error, size: AppSpacing.s16, color: c.error),
              const SizedBox(width: AppSpacing.s4),
              Expanded(
                child: Text(e, style: t.bodySm.copyWith(color: c.error)),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.s16),
        SettingsGroup(
          children: [
            SettingsTile.toggle(
              icon: AppIcons.whatsapp,
              title: l.whatsappConsent,
              subtitle: l.whatsappConsentHelper,
              switchValue: _whatsapp,
              onSwitch: (v) => setState(() => _whatsapp = v),
            ),
          ],
        ),
      ],
    );
  }
}

/// Back arrow for a pushed [FormPage], in the app's own icon set.
class FormBackButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: AppIcons.back,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.of(context).maybePop(),
  );
}

/// An app bar whose back button lines up with the page's content edge
/// (the screen margin, or the side of a centred column of [maxWidth]).
PreferredSizeWidget backAppBar(
  BuildContext context, {
  Widget leading = const FormBackButton(),
  double maxWidth = AppSpacing.contentMaxWidth,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final side = ((width - maxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
  return AppBar(
    automaticallyImplyLeading: false,
    leadingWidth: side + AppSpacing.minTouch,
    leading: Padding(
      padding: EdgeInsetsDirectional.only(start: side),
      child: Align(alignment: AlignmentDirectional.centerStart, child: leading),
    ),
  );
}

/// Partner app, no shop yet: register one, or join one with a code.
class PartnerStartScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final register = ref.watch(registerShopBuilderProvider);
    return FormPage(
      title: l.startTitle,
      body: l.startBody,
      children: [
        SettingsGroup(
          children: [
            if (register != null)
              SettingsTile(
                icon: AppIcons.stitching,
                title: l.ownShopOption,
                subtitle: l.ownShopOptionSub,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: register)),
              ),
            SettingsTile(
              icon: AppIcons.user,
              title: l.workAtShopOption,
              subtitle: l.workAtShopOptionSub,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const JoinShopScreen())),
            ),
          ],
        ),
        const BackToCustomerButton(),
      ],
    );
  }
}

/// Partner app, no shop yet: join one with an invite code.
class JoinShopScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<JoinShopScreen> createState() => _JoinShopScreenState();
}

class _JoinShopScreenState extends ConsumerState<JoinShopScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final l = context.l10n;
    final code = _code.text.trim();
    if (code.length != 8) {
      setState(() => _error = l.inviteCodeError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(accountRepositoryProvider).acceptInvite(code);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        ref.invalidate(membershipsProvider);
        // Opened from the start screen: return to the gate, which now shows Home.
        Navigator.of(context).popUntil((r) => r.isFirst);
      case Err(failure: ValidationFailure()):
        setState(() => _error = l.inviteCodeError);
      case Err(:final failure):
        setState(() => _error = _failureText(l, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return FormPage(
      title: l.joinShopTitle,
      body: l.joinShopBody,
      leading: Navigator.of(context).canPop() ? const FormBackButton() : null,
      action: AppButton(label: l.joinShop, expand: true, haptic: true, loading: _busy, onPressed: _join),
      children: [
        AppTextField(
          label: l.inviteCodeLabel,
          controller: _code,
          error: _error,
          autofocus: true,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
            LengthLimitingTextInputFormatter(8),
            _UpperCaseFormatter(),
          ],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _join(),
        ),
        if (ref.watch(registerShopBuilderProvider) == null) ...[
          const SizedBox(height: AppSpacing.s24),
          Text(l.registerShopSoon, style: t.bodySm.copyWith(color: c.ink2)),
        ],
      ],
    );
  }
}

/// Localised name of a shop role.
String roleLabel(AppLocalizations l, String role) => switch (role) {
  'owner' => l.roleOwner,
  'manager' => l.roleManager,
  'runner' => l.roleRunner,
  _ => l.roleStaff,
};

/// Partner app, several shops: pick the one to work in.
class ShopPickerScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shops = ref.watch(membershipsProvider).value?.valueOrNull ?? const <ShopMembership>[];
    return FormPage(
      title: l.chooseShopTitle,
      body: l.chooseShopBody,
      children: [
        SettingsGroup(
          children: [
            for (final m in shops)
              SettingsTile(
                icon: AppIcons.stitching,
                title: m.shopName,
                subtitle: l.membershipLine(roleLabel(l, m.role), m.employeeCode),
                onTap: () => ref.read(selectedShopIdProvider.notifier).select(m.partnerId),
              ),
          ],
        ),
        const BackToCustomerButton(),
      ],
    );
  }
}

/// Partner Profile: the shop you're in, your role and employee ID, and
/// "Switch shop" when you work at more than one.
class CurrentShopGroup extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shop = ref.watch(currentShopProvider);
    final count = ref.watch(membershipsProvider).value?.valueOrNull?.length ?? 0;
    if (shop == null) return const SizedBox.shrink();
    return SettingsGroup(
      children: [
        SettingsTile(
          icon: AppIcons.stitching,
          title: shop.shopName,
          subtitle: l.membershipLine(roleLabel(l, shop.role), shop.employeeCode),
        ),
        if (count > 1)
          SettingsTile(
            icon: AppIcons.sort,
            title: l.switchShop,
            onTap: () => ref.read(selectedShopIdProvider.notifier).select(null),
          ),
      ],
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Profile rows for every signed-in person: log out, delete account (or
/// keep it while a deletion is pending).
class AccountSettingsGroup extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final pending = ref.watch(profileProvider).value?.valueOrNull?.deletionScheduled ?? false;
    final account = ref.read(accountRepositoryProvider);
    return SettingsGroup(
      children: [
        SettingsTile(
          icon: AppIcons.logout,
          title: l.logout,
          onTap: () async {
            final ok = await AppDialog.show(
              context,
              AppDialog(
                title: l.signOutConfirmTitle,
                body: l.signOutConfirmBody,
                confirmLabel: l.logout,
                cancelLabel: l.cancel,
                icon: AppIcons.logout,
              ),
            );
            if (ok) await signOutAndForgetDevice(ref);
          },
        ),
        if (pending)
          SettingsTile(
            icon: AppIcons.retry,
            title: l.keepAccount,
            onTap: () async {
              final result = await account.cancelDeletion();
              if (!context.mounted) return;
              ref.invalidate(profileProvider);
              AppToast.show(
                context,
                message: result.isOk ? l.deletionCancelled : l.somethingWrong,
                tone: result.isOk ? AppToastTone.success : AppToastTone.error,
              );
            },
          )
        else
          SettingsTile(
            icon: AppIcons.delete,
            title: l.deleteAccount,
            destructive: true,
            onTap: () async {
              final ok = await AppDialog.show(
                context,
                AppDialog(
                  title: l.deleteConfirmTitle,
                  body: l.deleteConfirmBody,
                  confirmLabel: l.deleteAccount,
                  cancelLabel: l.cancel,
                  destructive: true,
                  icon: AppIcons.delete,
                ),
              );
              if (!ok) return;
              final result = await account.requestDeletion();
              if (!context.mounted) return;
              ref.invalidate(profileProvider);
              final message = switch (result) {
                Ok() => l.deleteScheduled,
                Err(failure: DeletionBlockedFailure(block: DeletionBlock.openOrders)) => l.deleteBlockedOrders,
                Err(failure: DeletionBlockedFailure(block: DeletionBlock.ownsShop)) => l.deleteBlockedShop,
                Err(:final failure) => _failureText(l, failure),
              };
              AppToast.show(context, message: message, tone: result.isOk ? AppToastTone.neutral : AppToastTone.error);
            },
          ),
      ],
    );
  }
}
