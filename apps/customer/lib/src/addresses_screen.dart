import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/bill.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// The customer's saved places, oldest first.
final FutureProvider<Result<List<SavedAddress>>> savedAddressesProvider =
    FutureProvider.autoDispose<Result<List<SavedAddress>>>((ref) async {
      if (ref.watch(currentUserIdProvider).value == null) return const Ok([]);
      return await ref.watch(addressRepositoryProvider).list();
    });

IconData _icon(AddressKind k) => switch (k) {
  AddressKind.home => AppIcons.home,
  AddressKind.office => AppIcons.shop,
  AddressKind.other => AppIcons.pin,
};

/// Home · Office · Other.
class AddressKindChips extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final AddressKind value;
  final ValueChanged<AddressKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        for (final k in AddressKind.values)
          AppChip(
            label: switch (k) {
              AddressKind.home => l.addressHome,
              AddressKind.office => l.addressOffice,
              AddressKind.other => l.addressOther,
            },
            icon: _icon(k),
            selected: value == k,
            onSelected: (_) => onChanged(k),
          ),
      ],
    );
  }
}

/// Profile → Saved addresses.
class SavedAddressesGroup extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => SettingsGroup(
    children: [
      SettingsTile(
        icon: AppIcons.pin,
        title: context.l10n.savedAddresses,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SavedAddressesScreen())),
      ),
    ],
  );
}

class SavedAddressesScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, SavedAddress a) async {
    final l = context.l10n;
    final ok = await AppDialog.show(
      context,
      AppDialog(
        title: l.deleteAddressTitle,
        body: l.deleteAddressBody,
        confirmLabel: l.deleteAddressAction,
        cancelLabel: l.cancel,
        destructive: true,
      ),
    );
    if (!ok || !context.mounted) return;
    final r = await ref.read(addressRepositoryProvider).delete(a.id);
    ref.invalidate(savedAddressesProvider);
    if (!context.mounted) return;
    AppToast.show(
      context,
      message: r is Ok ? l.addressDeleted : l.addressDeleteFailed,
      tone: r is Ok ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final result = ref.watch(savedAddressesProvider);
    final list = switch (result) {
      AsyncData(value: Ok(:final value)) => value,
      _ => null,
    };
    final full = (list?.length ?? 0) >= maxSavedAddresses;
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));

    return Scaffold(
      appBar: AppBar(title: Text(l.savedAddresses)),
      bottomNavigationBar: list == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (full)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                        child: Text(l.addressLimit, style: t.bodySm.copyWith(color: c.ink2)),
                      ),
                    AppButton(
                      label: l.addAddress,
                      icon: AppIcons.plus,
                      expand: true,
                      onPressed: full ? null : () => unawaited(showAddressSheet(context, ref)),
                    ),
                  ],
                ),
              ),
            ),
      body: switch (result) {
        AsyncData(value: Ok(value: final items)) when items.isEmpty => centered(
          EmptyState(title: l.noAddressesTitle, body: l.noAddressesBody),
        ),
        AsyncData(value: Ok(value: final items)) => LayoutBuilder(
          builder: (context, box) {
            final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
            return ListView(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
              children: [
                Text(l.addressesPrivacy, style: t.bodySm.copyWith(color: c.ink2)),
                const SizedBox(height: AppSpacing.s12),
                for (final a in items)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.border)),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                    child: Row(
                      children: [
                        Icon(_icon(a.kind), size: 24, color: c.ink2),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(addressTitle(l, a), style: t.title),
                              Text(a.address, style: t.body.copyWith(color: c.ink2)),
                            ],
                          ),
                        ),
                        AppIconButton(
                          icon: AppIcons.edit,
                          tooltip: l.editAddressNamed(addressTitle(l, a)),
                          onPressed: () => unawaited(showAddressSheet(context, ref, existing: a)),
                        ),
                        AppIconButton(
                          icon: AppIcons.delete,
                          tooltip: l.deleteAddressNamed(addressTitle(l, a)),
                          onPressed: () => unawaited(_delete(context, ref, a)),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        AsyncData(value: Err()) || AsyncError() => centered(
          ErrorState(
            title: l.addressesLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(savedAddressesProvider),
          ),
        ),
        _ => Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SkeletonList(semanticLabel: l.savedAddresses),
        ),
      },
    );
  }
}

/// Add a place, or edit [existing]: kind, a name for Other, the address.
Future<void> showAddressSheet(BuildContext context, WidgetRef ref, {SavedAddress? existing}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddressSheet(existing: existing),
    );

class _AddressSheet extends ConsumerStatefulWidget {
  const new({this.existing});

  final SavedAddress? existing;

  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  late AddressKind _kind = widget.existing?.kind ?? AddressKind.home;
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _address = TextEditingController(text: widget.existing?.address ?? '');
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _addressOk => _address.text.trim().length >= 5;
  bool get _nameOk => _kind != AddressKind.other || _name.text.trim().isNotEmpty;

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (!_addressOk || !_nameOk) return;
    setState(() => _busy = true);
    final repo = ref.read(addressRepositoryProvider);
    final existing = widget.existing;
    final r = existing == null
        ? await repo.add(kind: _kind, address: _address.text, name: _name.text)
        : await repo.update(existing.id, kind: _kind, address: _address.text, name: _name.text);
    if (!mounted) return;
    setState(() => _busy = false);
    ref.invalidate(savedAddressesProvider);
    switch (r) {
      case Ok():
        Navigator.of(context).pop();
        AppToast.show(context, message: l.addressSaved, tone: AppToastTone.success);
      case Err(failure: ConflictFailure()):
        AppToast.show(context, message: l.addressLimit, tone: AppToastTone.error);
      case Err():
        AppToast.show(context, message: l.addressSaveFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: widget.existing == null ? l.addAddress : l.editAddress,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(label: l.saveAddress, expand: true, loading: _busy, onPressed: _save),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AddressKindChips(value: _kind, onChanged: (k) => setState(() => _kind = k)),
            if (_kind == AddressKind.other) ...[
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: l.addressNameLabel,
                hint: l.addressNameHint,
                controller: _name,
                maxLength: 30,
                error: _tried && !_nameOk ? l.addressNameError : null,
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: AppSpacing.s16),
            AppTextField(
              label: l.pickupAddressLabel,
              hint: l.pickupAddressHint,
              controller: _address,
              maxLength: 300,
              maxLines: 3,
              keyboardType: TextInputType.streetAddress,
              error: _tried && !_addressOk ? l.pickupAddressError : null,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}
