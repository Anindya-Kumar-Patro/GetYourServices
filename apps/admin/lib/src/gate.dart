import 'dart:async';

import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gys_admin/src/admin_auth.dart';
import 'package:gys_admin/src/home.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart' show FormPage, supabaseReadyProvider;
import 'package:material_ui/material_ui.dart';

/// The sign-in stage, recomputed on every session change.
final adminStageProvider = StreamProvider<AdminStage>((ref) async* {
  await ref.watch(supabaseReadyProvider.future);
  final auth = ref.watch(adminAuthProvider);
  yield await auth.stage();
  await for (final _ in auth.changes()) {
    yield await auth.stage();
  }
});

/// Re-reads the stage after a step that doesn't change the session event
/// stream in tests (and after MFA, which refreshes the session).
void refreshStage(WidgetRef ref) => ref.invalidate(adminStageProvider);

/// Shows the right screen for where the admin is in signing in.
class AdminGate extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(adminStageProvider)) {
    AsyncData(value: AdminStage.ready) => const AdminHome(),
    AsyncData(value: AdminStage.signedOut) => const AdminSignInScreen(),
    AsyncData(value: AdminStage.needsEnrol) => const AdminEnrolScreen(),
    AsyncData(value: AdminStage.needsCode) => const AdminCodeScreen(),
    AsyncData(value: AdminStage.notAdmin) => const _NotAdmin(),
    _ => const Scaffold(body: BrandSplash()),
  };
}

class AdminSignInScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AdminSignInScreen> createState() => _AdminSignInScreenState();
}

class _AdminSignInScreenState extends ConsumerState<AdminSignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final l = context.l10n;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = l.adminLoginWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(adminAuthProvider).signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshStage(ref);
      case Err(failure: ValidationFailure()):
        setState(() => _error = l.adminLoginWrong);
      case Err(failure: RateLimitedFailure()):
        setState(() => _error = l.staffLoginLimited);
      case Err():
        setState(() => _error = l.adminFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FormPage(
      title: l.adminTitle,
      body: l.adminSignInBody,
      action: AppButton(label: l.signInAction, expand: true, loading: _busy, onPressed: _signIn),
      children: [
        AppTextField(
          label: l.fieldEmail,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofocus: true,
        ),
        const SizedBox(height: AppSpacing.s16),
        AppTextField(
          label: l.fieldPassword,
          controller: _password,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _signIn(),
        ),
        if (_error case final e?) Semantics(liveRegion: true, child: AppFieldError(e)),
      ],
    );
  }
}

/// Six digits, submitted from the keyboard too.
class _CodeField extends StatelessWidget {
  const new({required this.controller, required this.onSubmit, this.error});

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final String? error;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: context.l10n.fieldSixDigits,
    controller: controller,
    error: error,
    keyboardType: TextInputType.number,
    autofocus: true,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
    onSubmitted: (_) => onSubmit(),
  );
}

/// First sign-in: add an authenticator (QR code or key), then confirm it.
class AdminEnrolScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AdminEnrolScreen> createState() => _AdminEnrolScreenState();
}

class _AdminEnrolScreenState extends ConsumerState<AdminEnrolScreen> {
  final _code = TextEditingController();
  TotpSetup? _setup;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final result = await ref.read(adminAuthProvider).startEnrol();
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Ok(:final value):
          _setup = value;
        case Err():
          _error = context.l10n.adminFailed;
      }
    });
  }

  Future<void> _verify() async {
    final l = context.l10n;
    final setup = _setup;
    if (setup == null || _code.text.length != 6) {
      setState(() => _error = l.adminCodeWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(adminAuthProvider).verify(_code.text, factorId: setup.factorId);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshStage(ref);
      case Err(failure: ValidationFailure()):
        setState(() => _error = l.adminCodeWrong);
      case Err():
        setState(() => _error = l.adminFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final setup = _setup;
    return FormPage(
      title: l.adminEnrolTitle,
      body: l.adminEnrolBody,
      leading: AppIconButton(
        icon: AppIcons.back,
        tooltip: l.signOutAction,
        onPressed: () => ref.read(adminAuthProvider).signOut().then((_) => refreshStage(ref)),
      ),
      action: AppButton(label: l.verifyAction, expand: true, loading: _busy, onPressed: setup == null ? null : _verify),
      children: [
        if (setup != null) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              // A QR code needs a light background in either theme.
              color: AppColors.light.surface,
              child: SvgPicture.string(setup.qrSvg, width: 200, height: 200, semanticsLabel: l.adminEnrolTitle),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          SelectableText(l.adminSecretLabel(setup.secret), style: t.bodySm.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s24),
          _CodeField(controller: _code, onSubmit: _verify, error: _error),
        ] else if (_error case final e?)
          AppFieldError(e)
        else
          const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

/// Later sign-ins: the authenticator's current code.
class AdminCodeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AdminCodeScreen> createState() => _AdminCodeScreenState();
}

class _AdminCodeScreenState extends ConsumerState<AdminCodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final l = context.l10n;
    if (_code.text.length != 6) {
      setState(() => _error = l.adminCodeWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(adminAuthProvider).verify(_code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshStage(ref);
      case Err(failure: ValidationFailure()):
        setState(() => _error = l.adminCodeWrong);
      case Err():
        setState(() => _error = l.adminFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FormPage(
      title: l.adminCodeTitle,
      body: l.adminCodeBody,
      leading: AppIconButton(
        icon: AppIcons.back,
        tooltip: l.signOutAction,
        onPressed: () => ref.read(adminAuthProvider).signOut().then((_) => refreshStage(ref)),
      ),
      action: AppButton(label: l.verifyAction, expand: true, loading: _busy, onPressed: _verify),
      children: [_CodeField(controller: _code, onSubmit: _verify, error: _error)],
    );
  }
}

class _NotAdmin extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return FormPage(
      title: l.adminNotAdminTitle,
      body: l.adminNotAdminBody,
      action: AppButton(
        label: l.signOutAction,
        variant: AppButtonVariant.secondary,
        expand: true,
        onPressed: () => ref.read(adminAuthProvider).signOut().then((_) => refreshStage(ref)),
      ),
      children: const [],
    );
  }
}
