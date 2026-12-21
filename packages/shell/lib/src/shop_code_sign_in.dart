import 'dart:async';

import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, LengthLimitingTextInputFormatter, TextEditingValue, TextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/session.dart' show FormBackButton, FormPage;
import 'package:material_ui/material_ui.dart';

class _Upper extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Staff on a shared shop phone: shop code + EMP ID + password (no WhatsApp
/// code). Works once the person has signed in with their mobile and set a
/// password in Profile. Every miss gets the same message.
class ShopCodeSignInScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ShopCodeSignInScreen> createState() => _ShopCodeSignInScreenState();
}

class _ShopCodeSignInScreenState extends ConsumerState<ShopCodeSignInScreen> {
  final _code = TextEditingController();
  final _emp = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _emp.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final l = context.l10n;
    if (_code.text.trim().length != 6 || _emp.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = l.staffLoginWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithShopCode(_code.text.trim(), _emp.text.trim(), _password.text);
    if (!mounted) return;
    switch (result) {
      case Ok():
        // A shared shop phone works in shop mode (the one app).
        if (ref.read(dualModeProvider)) unawaited(ref.read(appModeProvider.notifier).set(AppRole.partner));
        // The sign-in gate takes over from here.
        Navigator.of(context).popUntil((r) => r.isFirst);
      case Err(failure: RateLimitedFailure()):
        setState(() {
          _busy = false;
          _error = l.staffLoginLimited;
        });
      case Err(failure: ValidationFailure()):
        setState(() {
          _busy = false;
          _error = l.staffLoginWrong;
        });
      case Err(failure: NetworkFailure()):
        setState(() {
          _busy = false;
          _error = l.shopsLoadErrorBody;
        });
      case Err():
        setState(() {
          _busy = false;
          _error = l.somethingWrong;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return FormPage(
      title: l.shopCodeSignInTitle,
      body: l.shopCodeSignInBody,
      leading: const FormBackButton(),
      action: AppButton(label: l.signInAction, expand: true, haptic: true, loading: _busy, onPressed: _signIn),
      children: [
        AppTextField(
          label: l.fieldShopCode,
          controller: _code,
          hint: 'ABC234',
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
            LengthLimitingTextInputFormatter(6),
            _Upper(),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        AppTextField(
          label: l.fieldEmployeeId,
          controller: _emp,
          hint: l.employeeIdHint,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(8), _Upper()],
        ),
        const SizedBox(height: AppSpacing.s16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: l.fieldPassword,
                controller: _password,
                obscureText: _hidden,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _signIn(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s24),
              child: AppIconButton(
                icon: _hidden ? AppIcons.eye : AppIcons.eyeOff,
                tooltip: _hidden ? l.showPassword : l.hidePassword,
                variant: AppIconButtonVariant.plain,
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
          ],
        ),
        if (_error case final e?) Semantics(liveRegion: true, child: AppFieldError(e)),
        const SizedBox(height: AppSpacing.s16),
        Text(l.forgotPasswordHint, style: t.bodySm.copyWith(color: c.ink2)),
      ],
    );
  }
}
