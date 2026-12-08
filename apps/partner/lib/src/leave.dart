import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/shop_tab.dart' show refreshShop, shopSettingsProvider;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

const _maxLeaveDays = 90;

/// Opens a date-range picker from [first] (today) up to a year ahead.
typedef PickDateRange = Future<DateTimeRange?> Function(BuildContext context, DateTime first, DateTimeRange? initial);

/// The Material range picker; tests swap in fixed dates.
final pickDateRangeProvider = Provider<PickDateRange>(
  (ref) =>
      (context, first, initial) => showDateRangePicker(
        context: context,
        firstDate: first,
        lastDate: first.add(const Duration(days: 365)),
        initialDateRange: initial,
      ),
);

/// "Fri, 12 Dec" for one day, "Fri, 12 Dec – Sun, 14 Dec" for several.
String leaveDates(AppLocalizations l, DateTime from, DateTime to) {
  final f = GysFormat(l);
  return from == to ? f.date(from) : l.dateRange(f.date(from), f.date(to));
}

/// Upcoming holidays and leave. Each add and remove saves at once.
class LeaveScreen extends ConsumerWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  Future<void> _add(BuildContext context, WidgetRef ref, List<ShopLeave> existing) async {
    final l = context.l10n;
    final added = await showAppBottomSheet<bool>(
      context,
      builder: (_) => AddLeaveSheet(partnerId: partnerId, existing: existing),
    );
    if (added != true || !context.mounted) return;
    refreshShop(ref, partnerId);
    AppToast.show(context, message: l.leaveAdded, tone: AppToastTone.success);
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, ShopLeave leave) async {
    final l = context.l10n;
    final ok = await AppDialog.show(
      context,
      AppDialog(
        title: l.removeLeaveTitle,
        body: l.removeLeaveBody,
        confirmLabel: l.removeAction,
        cancelLabel: l.cancel,
        destructive: true,
      ),
    );
    if (!ok || !context.mounted) return;
    final result = await ref.read(shopSetupRepositoryProvider).removeLeave(leave.id);
    if (!context.mounted) return;
    refreshShop(ref, partnerId);
    AppToast.show(
      context,
      message: result.isOk ? l.leaveRemoved : l.leaveRemoveFailed,
      tone: result.isOk ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final state = ref.watch(shopSettingsProvider(partnerId));
    final leave = state.value?.valueOrNull?.leave;

    return FormPage(
      title: l.leaveTitle,
      body: l.leaveBody,
      leading: const FormBackButton(),
      action: AppButton(
        label: l.addLeave,
        icon: AppIcons.plus,
        variant: AppButtonVariant.secondary,
        expand: true,
        onPressed: leave == null ? null : () => _add(context, ref, leave),
      ),
      children: [
        switch (state) {
          AsyncValue(value: Ok(value: ShopSettings(leave: final list))) when list.isEmpty => Text(
            l.noLeave,
            style: t.body.copyWith(color: c.ink2),
          ),
          AsyncValue(value: Ok(value: ShopSettings(leave: final list))) => SettingsGroup(
            children: [
              for (final x in list)
                _LeaveRow(key: ValueKey('leave${x.id}'), leave: x, onRemove: () => _remove(context, ref, x)),
            ],
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.shopDetailsLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopSettingsProvider(partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.leaveTitle, child: const SkeletonCard()),
        },
      ],
    );
  }
}

class _LeaveRow extends StatelessWidget {
  const new({required this.leave, required this.onRemove, super.key});

  final ShopLeave leave;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final dates = leaveDates(l, leave.from, leave.to);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(AppSpacing.s16, AppSpacing.s12, AppSpacing.s4, AppSpacing.s12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dates, style: t.title.copyWith(color: c.ink)),
                if (leave.note case final note?) ...[
                  const SizedBox(height: AppSpacing.s2),
                  Text(note, style: t.bodySm.copyWith(color: c.ink2)),
                ],
              ],
            ),
          ),
          AppIconButton(
            icon: AppIcons.delete,
            tooltip: l.removeLeaveFor(dates),
            variant: AppIconButtonVariant.plain,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Pick the dates and an optional note. Pops true once added.
class AddLeaveSheet extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.existing, super.key});

  final String partnerId;
  final List<ShopLeave> existing;

  @override
  ConsumerState<AddLeaveSheet> createState() => _AddLeaveSheetState();
}

class _AddLeaveSheetState extends ConsumerState<AddLeaveSheet> {
  final _note = TextEditingController();
  DateTime? _from;
  DateTime? _to;
  bool _busy = false;
  bool _tried = false;
  bool _serverOverlap = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String? _error(AppLocalizations l) {
    final (from, to) = (_from, _to);
    if (from == null || to == null) return _tried ? l.pickDates : null;
    if (to.difference(from).inDays + 1 > _maxLeaveDays) return l.leaveTooLong;
    if (_serverOverlap || widget.existing.any((x) => x.overlaps(from, to))) return l.leaveOverlap;
    return null;
  }

  Future<void> _pickDates() async {
    final today = todayInIndia();
    final picked = await ref.read(pickDateRangeProvider)(
      context,
      DateTime(today.year, today.month, today.day),
      switch ((_from, _to)) {
        (final f?, final t?) => DateTimeRange(
          start: DateTime(f.year, f.month, f.day),
          end: DateTime(t.year, t.month, t.day),
        ),
        _ => null,
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _from = DateTime.utc(picked.start.year, picked.start.month, picked.start.day);
      _to = DateTime.utc(picked.end.year, picked.end.month, picked.end.day);
      _serverOverlap = false;
    });
  }

  Future<void> _add() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final (from, to) = (_from, _to);
    if (from == null || to == null || _error(l) != null) return;
    setState(() => _busy = true);
    final note = _note.text.trim();
    final result = await ref
        .read(shopSetupRepositoryProvider)
        .addLeave(widget.partnerId, from, to, note: note.isEmpty ? null : note);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        Navigator.of(context).pop(true);
      case Err(failure: ConflictFailure()):
        setState(() => _serverOverlap = true);
      case Err():
        AppToast.show(context, message: l.leaveAddFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (from, to) = (_from, _to);
    final error = _error(l);
    return AppBottomSheet(
      title: l.addLeave,
      closeLabel: l.close,
      action: AppButton(label: l.addAction, expand: true, loading: _busy, onPressed: _add),
      // Hugs its content; scrolls at large text sizes.
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              label: from == null || to == null ? l.pickDates : leaveDates(l, from, to),
              icon: AppIcons.calendar,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: _pickDates,
            ),
            if (error != null) AppFieldError(error),
            const SizedBox(height: AppSpacing.s16),
            AppTextField(label: l.leaveNote, helper: l.leaveNoteHelper, controller: _note, maxLength: 120),
          ],
        ),
      ),
    );
  }
}
