import 'dart:convert' show jsonEncode;

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/media_picker.dart';
import 'package:gys_partner/src/photos.dart' show uploadProblem;
import 'package:gys_partner/src/shop_details.dart' show DiscardGuard;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The owner's staff list and open invites.
final FutureProviderFamily<Result<(List<StaffMember>, List<StaffInvite>)>, String> staffProvider = FutureProvider
    .autoDispose
    .family<Result<(List<StaffMember>, List<StaffInvite>)>, String>((ref, partnerId) async {
      final repo = ref.watch(staffRepositoryProvider);
      final (members, invites) = await (repo.staff(partnerId), repo.invites(partnerId)).wait;
      return switch ((members, invites)) {
        (Ok(value: final m), Ok(value: final i)) => Ok((m, i)),
        (Err(:final failure), _) || (_, Err(:final failure)) => Err(failure),
      };
    });

String memberName(AppLocalizations l, StaffMember m) => (m.name ?? '').trim().isEmpty ? l.noName : m.name!.trim();

StatusPill memberPill(AppLocalizations l, MemberStatus s) {
  final (label, tone) = switch (s) {
    MemberStatus.active => (l.memberActive, StatusTone.success),
    MemberStatus.paused => (l.memberPaused, StatusTone.warning),
    MemberStatus.removed => (l.memberRemoved, StatusTone.neutral),
  };
  return StatusPill(label: label, tone: tone, semanticsPrefix: l.statusWord);
}

/// "+91" + 10 digits, or null.
String? indianMobile(String text) {
  var digits = text.replaceAll(RegExp('[^0-9]'), '');
  if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
  if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
  return digits.length == 10 && RegExp('^[6-9]').hasMatch(digits) ? '+91$digits' : null;
}

/// Staff (owner): shop code, everyone with their EMP ID and status, open
/// invites, add employee.
class StaffScreen extends ConsumerWidget {
  const new({required this.shop, super.key});

  final ShopMembership shop;

  Future<void> _open(BuildContext context, WidgetRef ref, Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    ref.invalidate(staffProvider(shop.partnerId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final state = ref.watch(staffProvider(shop.partnerId));
    final code = shop.shopCode;

    return FormPage(
      title: l.staffTitle,
      body: l.staffBody,
      leading: const FormBackButton(),
      action: AppButton(
        label: l.addEmployee,
        icon: AppIcons.plus,
        expand: true,
        onPressed: () => _open(context, ref, AddEmployeeScreen(shop: shop)),
      ),
      children: [
        if (code != null) ...[
          SettingsGroup(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.shopCodeLabel(code), style: t.h3),
                    const SizedBox(height: AppSpacing.s4),
                    Text(l.shopCodeHelp, style: t.bodySm.copyWith(color: c.ink2)),
                    const SizedBox(height: AppSpacing.s8),
                    AppButton(
                      label: l.copyCode,
                      icon: AppIcons.copy,
                      variant: AppButtonVariant.ghost,
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (context.mounted) AppToast.show(context, message: l.codeCopied);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
        ],
        switch (state) {
          AsyncValue(value: Ok(value: (final members, final invites))) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SettingsGroup(
                children: [
                  for (final m in members)
                    SettingsTile(
                      key: ValueKey('member-${m.memberId}'),
                      title: m.role == 'owner'
                          ? '${m.name?.trim().isNotEmpty ?? false ? m.name!.trim() : l.youLabel} · ${m.employeeCode}'
                          : '${memberName(l, m)} · ${m.employeeCode}',
                      subtitle: [
                        roleLabel(l, m.role),
                        if (m.status == MemberStatus.paused) l.memberPaused,
                        if (m.status == MemberStatus.removed) l.memberRemoved,
                        if (m.role != 'owner')
                          switch (m.idLast4) {
                            final last4? => l.idOnFile(last4),
                            null => l.noIdYet,
                          },
                        if (m.hasPassword) l.passwordSet,
                      ].join(' · '),
                      onTap: m.role == 'owner' ? null : () => _open(context, ref, MemberScreen(shop: shop, member: m)),
                    ),
                ],
              ),
              if (invites.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s24),
                SettingsGroup(
                  title: l.invitesTitle,
                  children: [
                    for (final i in invites)
                      Padding(
                        key: ValueKey('invite-${i.id}'),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpacing.s16,
                          AppSpacing.s8,
                          AppSpacing.s4,
                          AppSpacing.s8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(i.name ?? l.noName, style: t.title.copyWith(color: c.ink)),
                                  Text(
                                    l.inviteLine(roleLabel(l, i.role), i.phoneLast4, f.day(i.expiresAt)),
                                    style: t.bodySm.copyWith(color: c.ink2),
                                  ),
                                ],
                              ),
                            ),
                            AppIconButton(
                              icon: AppIcons.close,
                              tooltip: l.cancelInvite,
                              variant: AppIconButtonVariant.plain,
                              onPressed: () async {
                                final r = await ref.read(staffRepositoryProvider).revokeInvite(i.id);
                                ref.invalidate(staffProvider(shop.partnerId));
                                if (context.mounted) {
                                  AppToast.show(
                                    context,
                                    message: r.isOk ? l.inviteCancelled : l.saveChangesFailed,
                                    tone: r.isOk ? AppToastTone.success : AppToastTone.error,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.staffLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(staffProvider(shop.partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.staffTitle, child: const SkeletonCard()),
        },
      ],
    );
  }
}

/// Role chips and the three switches, shared by add and edit.
class _RoleAndPermissions extends StatelessWidget {
  const new({required this.role, required this.permissions, required this.onRole, required this.onPermissions});

  final String role;
  final StaffPermissions permissions;
  final ValueChanged<String> onRole;
  final ValueChanged<StaffPermissions> onPermissions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final p = permissions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.roleLabel, style: t.label.copyWith(color: c.ink)),
        const SizedBox(height: AppSpacing.s8),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            AppChip(label: l.roleManager, selected: role == 'manager', onSelected: (_) => onRole('manager')),
            AppChip(label: l.roleStaff, selected: role == 'staff', onSelected: (_) => onRole('staff')),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(role == 'manager' ? l.managerHelp : l.staffHelp, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s24),
        SettingsGroup(
          title: l.allowLabel,
          children: [
            if (role == 'manager')
              SettingsTile.toggle(
                title: l.allowEditPrices,
                switchValue: p.editPrices,
                onSwitch: (v) => onPermissions(
                  StaffPermissions(editPrices: v, sendQuotes: p.sendQuotes, seeCustomerPhone: p.seeCustomerPhone),
                ),
              ),
            SettingsTile.toggle(
              title: l.allowSendQuotes,
              switchValue: p.sendQuotes,
              onSwitch: (v) => onPermissions(
                StaffPermissions(editPrices: p.editPrices, sendQuotes: v, seeCustomerPhone: p.seeCustomerPhone),
              ),
            ),
            SettingsTile.toggle(
              title: l.allowSeePhone,
              switchValue: p.seeCustomerPhone,
              onSwitch: (v) => onPermissions(
                StaffPermissions(editPrices: p.editPrices, sendQuotes: p.sendQuotes, seeCustomerPhone: v),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Name, mobile, role and switches → a one-time invite code.
class AddEmployeeScreen extends ConsumerStatefulWidget {
  const new({required this.shop, super.key});

  final ShopMembership shop;

  @override
  ConsumerState<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends ConsumerState<AddEmployeeScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _role = 'staff';
  StaffPermissions _permissions = const StaffPermissions();
  bool _busy = false;
  bool _tried = false;
  String? _serverError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _dirty => _name.text.trim().isNotEmpty || _phone.text.trim().isNotEmpty;

  Future<void> _create() async {
    final l = context.l10n;
    setState(() {
      _tried = true;
      _serverError = null;
    });
    final phone = indianMobile(_phone.text);
    if (_name.text.trim().length < 2 || phone == null) return;
    setState(() => _busy = true);
    final result = await ref
        .read(staffRepositoryProvider)
        .invite(widget.shop.partnerId, name: _name.text.trim(), phone: phone, role: _role, permissions: _permissions);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok(value: final code):
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) =>
                InviteCodeScreen(shopName: widget.shop.shopName, name: _name.text.trim(), phone: phone, code: code),
          ),
        );
      case Err(failure: ConflictFailure()):
        setState(() => _serverError = l.alreadyWorksHere);
      case Err():
        setState(() => _serverError = l.inviteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DiscardGuard(
      dirty: _dirty && !_busy,
      child: FormPage(
        title: l.addEmployee,
        body: l.addEmployeeBody,
        leading: const FormBackButton(),
        action: AppButton(label: l.createInvite, expand: true, haptic: true, loading: _busy, onPressed: _create),
        children: [
          AppTextField(
            label: l.fieldEmployeeName,
            controller: _name,
            maxLength: 60,
            error: _tried && _name.text.trim().length < 2 ? l.employeeNameError : null,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.s16),
          AppTextField(
            label: l.fieldEmployeeMobile,
            helper: l.employeeMobileHelper,
            controller: _phone,
            prefixText: '+91 ',
            error: _tried && indianMobile(_phone.text) == null ? l.mobileError : null,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.s24),
          _RoleAndPermissions(
            role: _role,
            permissions: _permissions,
            onRole: (r) => setState(() => _role = r),
            onPermissions: (p) => setState(() => _permissions = p),
          ),
          if (_serverError case final e?) Semantics(liveRegion: true, child: AppFieldError(e)),
        ],
      ),
    );
  }
}

/// The invite code, once: send it on WhatsApp or copy it.
class InviteCodeScreen extends ConsumerWidget {
  const new({required this.shopName, required this.name, required this.phone, required this.code, super.key});

  final String shopName;
  final String name;
  final String phone;
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return FormPage(
      title: l.inviteReadyTitle(name),
      body: l.inviteReadyBody,
      leading: const FormBackButton(),
      action: AppButton(
        label: l.sendOnWhatsApp,
        icon: AppIcons.whatsapp,
        expand: true,
        onPressed: () async {
          final uri = Uri.https('wa.me', '/${phone.replaceFirst('+', '')}', {'text': l.inviteMessage(shopName, code)});
          final ok = await ref.read(externalLauncherProvider)(uri);
          if (!ok && context.mounted) AppToast.show(context, message: l.couldNotOpen, tone: AppToastTone.error);
        },
      ),
      children: [
        Semantics(
          label: code.split('').join(' '),
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: c.border),
            ),
            alignment: Alignment.center,
            child: SelectableText(code, style: AppTypography.tabular(t.h1).copyWith(color: c.ink, letterSpacing: 4)),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l.copyCode,
            icon: AppIcons.copy,
            variant: AppButtonVariant.ghost,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) AppToast.show(context, message: l.codeCopied);
            },
          ),
        ),
      ],
    );
  }
}

/// One employee: name, role, switches, ID, pause / resume, remove.
class MemberScreen extends ConsumerStatefulWidget {
  const new({required this.shop, required this.member, super.key});

  final ShopMembership shop;
  final StaffMember member;

  @override
  ConsumerState<MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends ConsumerState<MemberScreen> {
  late final _name = TextEditingController(text: widget.member.name ?? '');
  late String _role = widget.member.role == 'manager' ? 'manager' : 'staff';
  late StaffPermissions _permissions = widget.member.permissions;
  late final String _start = _snapshot();
  late StaffMember _member = widget.member;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _snapshot() => jsonEncode([
    _name.text.trim(),
    _role,
    _permissions.editPrices && _role == 'manager',
    _permissions.sendQuotes,
    _permissions.seeCustomerPhone,
  ]);

  String get _display => _name.text.trim().isEmpty ? context.l10n.noName : _name.text.trim();

  Future<bool> _apply(MemberStatus status) async {
    final repo = ref.read(staffRepositoryProvider);
    final m = widget.member;
    final renamed = _name.text.trim() != (m.name ?? '').trim();
    if (renamed) {
      final r = await repo.rename(m.memberId, _name.text.trim());
      if (!r.isOk) return false;
    }
    final r = await repo.updateMember(m.memberId, role: _role, status: status, permissions: _permissions);
    return r.isOk;
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (_name.text.trim().length < 2) return;
    setState(() => _busy = true);
    final ok = await _apply(_member.status);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      AppToast.show(context, message: l.employeeSaved, tone: AppToastTone.success);
      Navigator.of(context).pop();
    } else {
      AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  Future<void> _setStatus(MemberStatus status) async {
    final l = context.l10n;
    if (status == MemberStatus.removed) {
      final ok = await AppDialog.show(
        context,
        AppDialog(
          title: l.removeEmployeeTitle(_display),
          body: l.removeEmployeeBody,
          confirmLabel: l.removeAction,
          cancelLabel: l.cancel,
          destructive: true,
        ),
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    final ok = await _apply(status);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
      return;
    }
    AppToast.show(
      context,
      message: switch (status) {
        MemberStatus.paused => l.employeePausedToast(_display),
        MemberStatus.active => l.employeeResumedToast(_display),
        MemberStatus.removed => l.employeeRemovedToast(_display),
      },
      tone: AppToastTone.success,
    );
    Navigator.of(context).pop();
  }

  Future<void> _uploadId() async {
    final uploaded = await showAppBottomSheet<String>(
      context,
      builder: (_) => EmployeeIdSheet(partnerId: widget.shop.partnerId, memberId: _member.memberId, ownerFor: _display),
    );
    if (uploaded == null || !mounted) return;
    setState(() {
      _member = StaffMember(
        memberId: _member.memberId,
        employeeCode: _member.employeeCode,
        role: _member.role,
        status: _member.status,
        joinedAt: _member.joinedAt,
        name: _member.name,
        permissions: _member.permissions,
        hasPassword: _member.hasPassword,
        idLast4: uploaded,
        idUploadedAt: DateTime.now(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final m = _member;
    final removed = m.status == MemberStatus.removed;

    return DiscardGuard(
      dirty: _snapshot() != _start && !_busy,
      child: FormPage(
        title: '${l.editEmployee} · ${m.employeeCode}',
        leading: const FormBackButton(),
        action: removed ? null : AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          Align(alignment: AlignmentDirectional.centerStart, child: memberPill(l, m.status)),
          const SizedBox(height: AppSpacing.s16),
          if (removed) ...[
            Text(l.removedNote, style: t.body.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s16),
            AppButton(
              label: l.bringBack,
              variant: AppButtonVariant.secondary,
              expand: true,
              loading: _busy,
              onPressed: () => _setStatus(MemberStatus.active),
            ),
          ] else ...[
            AppTextField(
              label: l.fieldEmployeeName,
              controller: _name,
              maxLength: 60,
              error: _tried && _name.text.trim().length < 2 ? l.employeeNameError : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.s24),
            _RoleAndPermissions(
              role: _role,
              permissions: _permissions,
              onRole: (r) => setState(() => _role = r),
              onPermissions: (p) => setState(() => _permissions = p),
            ),
            const SizedBox(height: AppSpacing.s24),
            SettingsGroup(
              title: l.idTitle,
              children: [
                SettingsTile(
                  icon: AppIcons.idCard,
                  title: m.idLast4 == null
                      ? l.noIdYet
                      : l.idUploadedLine(m.idLast4!, GysFormat(l).day(m.idUploadedAt ?? DateTime.now())),
                  value: m.idLast4 == null ? l.uploadAction : l.replaceId,
                  onTap: _uploadId,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s24),
            Text(l.pauseHelp, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                AppButton(
                  label: m.status == MemberStatus.paused ? l.resumeEmployee : l.pauseEmployee,
                  variant: AppButtonVariant.secondary,
                  onPressed: _busy
                      ? null
                      : () => _setStatus(m.status == MemberStatus.paused ? MemberStatus.active : MemberStatus.paused),
                ),
                AppButton(
                  label: l.removeEmployee,
                  variant: AppButtonVariant.destructive,
                  onPressed: _busy ? null : () => _setStatus(MemberStatus.removed),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Last 4 digits + consent + file (camera or photo/PDF). Pops the last 4
/// digits once saved. [ownerFor] = the employee's name when the owner
/// uploads for them; null when the employee uploads their own.
class EmployeeIdSheet extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.memberId, this.ownerFor, super.key});

  final String partnerId;
  final String memberId;
  final String? ownerFor;

  @override
  ConsumerState<EmployeeIdSheet> createState() => _EmployeeIdSheetState();
}

class _EmployeeIdSheetState extends ConsumerState<EmployeeIdSheet> {
  final _last4 = TextEditingController();
  bool _consent = false;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _last4.dispose();
    super.dispose();
  }

  bool get _last4Ok => RegExp(r'^\d{4}$').hasMatch(_last4.text);

  Future<void> _choose(bool camera) async {
    final l = context.l10n;
    setState(() {
      _tried = true;
      _error = null;
    });
    if (!_last4Ok || !_consent) return;
    final picked = await ref.read(mediaPickerProvider).document(camera: camera);
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    final result = switch (picked) {
      PickedTooBig() => const Err<void>(FileRefused(FileProblem.tooBig)),
      PickedBytes(:final bytes) =>
        await ref
            .read(staffRepositoryProvider)
            .saveEmployeeId(widget.partnerId, widget.memberId, bytes, last4: _last4.text, consent: _consent),
    };
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        AppToast.show(context, message: l.idSaved, tone: AppToastTone.success);
        Navigator.of(context).pop(_last4.text);
      case Err(:final failure):
        setState(() => _error = uploadProblem(l, failure, maxMb: 10));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final owner = widget.ownerFor;
    return AppBottomSheet(
      title: l.idTitle,
      closeLabel: l.close,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.idBody, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s16),
            AppTextField(
              label: l.fieldLast4,
              controller: _last4,
              keyboardType: TextInputType.number,
              error: _tried && !_last4Ok ? l.last4Error : null,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.s12),
            SettingsGroup(
              children: [
                CheckboxListTile(
                  value: _consent,
                  onChanged: (v) => setState(() => _consent = v ?? false),
                  title: Text(
                    owner == null ? l.idConsentSelf : l.idConsentOwner(owner),
                    style: t.body.copyWith(color: c.ink),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
            if (_tried && !_consent) AppFieldError(l.idConsentError),
            if (_error case final e?) AppFieldError(e),
            const SizedBox(height: AppSpacing.s16),
            if (_busy)
              Center(
                child: Text(l.uploading, style: t.bodySm.copyWith(color: c.ink2)),
              )
            else
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  AppButton(
                    label: l.takePhoto,
                    icon: AppIcons.camera,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _choose(true),
                  ),
                  AppButton(
                    label: l.chooseFile,
                    icon: AppIcons.image,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _choose(false),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
