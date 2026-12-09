import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/staff.dart' show EmployeeIdSheet;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The signed-in employee's own ID record.
final FutureProviderFamily<Result<MyEmployeeId?>, String> myEmployeeIdProvider = FutureProvider.autoDispose
    .family<Result<MyEmployeeId?>, String>(
      (ref, memberId) => ref.watch(staffRepositoryProvider).myEmployeeId(memberId),
    );

/// Profile rows for anyone in a shop: the shop code and EMP ID (for
/// password sign-in), set or change the password, and (staff) their own
/// masked Aadhaar.
class MyStaffGroup extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shop = ref.watch(currentShopProvider);
    if (shop == null) return const SizedBox.shrink();
    final memberId = shop.memberId;
    final code = shop.shopCode;
    final myId = memberId == null || shop.isOwner ? null : ref.watch(myEmployeeIdProvider(memberId)).value?.valueOrNull;
    return SettingsGroup(
      children: [
        if (code != null) SettingsTile(icon: AppIcons.staff, title: l.myShopCodeLine(code, shop.employeeCode)),
        SettingsTile(
          icon: AppIcons.password,
          title: l.passwordTitle,
          subtitle: l.passwordRowSub,
          onTap: () => showAppBottomSheet<void>(context, builder: (_) => const PasswordSheet()),
        ),
        if (!shop.isOwner && memberId != null)
          SettingsTile(
            icon: AppIcons.idCard,
            title: l.idTitle,
            subtitle: switch (myId) {
              final MyEmployeeId id => l.idUploadedLine(id.last4, GysFormat(l).day(id.uploadedAt)),
              null => l.noIdYet,
            },
            onTap: () async {
              await showAppBottomSheet<String>(
                context,
                builder: (_) => EmployeeIdSheet(partnerId: shop.partnerId, memberId: memberId),
              );
              ref.invalidate(myEmployeeIdProvider(memberId));
            },
          ),
      ],
    );
  }
}

/// New password, typed twice. At least 8 characters.
class PasswordSheet extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends ConsumerState<PasswordSheet> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  bool _tried = false;
  String? _serverError;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  String? _error(AppLocalizations l) {
    if (_password.text.length < 8) return l.passwordTooShort;
    if (_password.text != _repeat.text) return l.passwordMismatch;
    return _serverError;
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() {
      _tried = true;
      _serverError = null;
    });
    if (_error(l) != null) return;
    setState(() => _busy = true);
    final result = await ref.read(authRepositoryProvider).setPassword(_password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        AppToast.show(context, message: l.passwordSaved, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err(failure: ValidationFailure()):
        setState(() => _serverError = l.passwordWeak);
      case Err():
        setState(() => _serverError = l.saveChangesFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final error = _tried ? _error(l) : null;
    return AppBottomSheet(
      title: l.passwordTitle,
      closeLabel: l.close,
      action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.passwordBody, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s16),
            AppTextField(
              label: l.fieldNewPassword,
              helper: l.passwordHelper,
              controller: _password,
              obscureText: _hidden,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.s12),
            AppTextField(
              label: l.fieldRepeatPassword,
              controller: _repeat,
              obscureText: _hidden,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: _hidden ? l.showPassword : l.hidePassword,
                icon: _hidden ? AppIcons.eye : AppIcons.eyeOff,
                variant: AppButtonVariant.ghost,
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
            if (error != null) Semantics(liveRegion: true, child: AppFieldError(error)),
          ],
        ),
      ),
    );
  }
}
