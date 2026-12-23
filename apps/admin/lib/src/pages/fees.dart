import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show AdminShopScreen;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminFeeRow>>, DateTime> adminFeesProvider = FutureProvider.autoDispose
    .family<Result<List<AdminFeeRow>>, DateTime>((ref, m) => ref.watch(adminRepositoryProvider).fees(m));

/// The first day of this month in India (the clock is overridable in tests).
final adminMonthProvider = Provider<DateTime>((ref) {
  final today = todayInIndia();
  return DateTime.utc(today.year, today.month);
});

/// Shops' ₹99 for a month (decided 2026-12-23): every shop billable that
/// month, unpaid first. Mark paid (how, and a reference as the reason),
/// waive, or undo. Nothing happens automatically to an unpaid shop.
class FeesPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<FeesPage> createState() => _FeesPageState();
}

class _FeesPageState extends ConsumerState<FeesPage> {
  late DateTime _month = ref.read(adminMonthProvider);

  void _shift(int months) => setState(() => _month = DateTime.utc(_month.year, _month.month + months));

  Future<void> _set(AdminFeeRow r, FeeStatus to) async {
    final l = context.l10n;
    String? method;
    if (to == FeeStatus.paid) {
      method = await showDialog<String>(context: context, builder: (_) => const _MethodDialog());
      if (method == null || !mounted) return;
    }
    await runAdminAction(
      context,
      (why) => ref.read(adminRepositoryProvider).setFee(r.shopId, _month, to, method, why),
      title: switch (to) {
        FeeStatus.paid => l.feeMarkPaid,
        FeeStatus.waived => l.feeWaive,
        FeeStatus.due => l.feeMarkDue,
      },
      body: to == FeeStatus.paid ? l.feeReasonPaid : null,
      after: () => ref.invalidate(adminFeesProvider(_month)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final isCurrent = _month == ref.watch(adminMonthProvider);
    return AdminPage(
      title: l.navFees,
      children: [
        Row(
          children: [
            AppIconButton(icon: AppIcons.chevronLeft, tooltip: l.prevMonth, onPressed: () => _shift(-1)),
            Expanded(
              child: Text(f.monthYear(_month), textAlign: TextAlign.center, style: t.h3),
            ),
            AppIconButton(
              icon: AppIcons.chevronRight,
              tooltip: l.nextMonth,
              onPressed: isCurrent ? null : () => _shift(1),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(l.feesNote, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(context, ref.watch(adminFeesProvider(_month)), () => ref.invalidate(adminFeesProvider(_month)), (
          rows,
        ) {
          if (rows.isEmpty) return Text(l.adminNothingHere);
          int count(FeeStatus s) => rows.where((r) => r.status == s).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.feesSummary(count(FeeStatus.paid), count(FeeStatus.due), count(FeeStatus.waived)),
                style: AppTypography.tabular(t.title).copyWith(color: c.ink),
              ),
              const SizedBox(height: AppSpacing.s12),
              for (final r in rows) ...[
                _FeeTile(row: r, onSet: (to) => _set(r, to)),
                const SizedBox(height: AppSpacing.s8),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _FeeTile extends StatelessWidget {
  const new({required this.row, required this.onSet});

  final AdminFeeRow row;
  final ValueChanged<FeeStatus> onSet;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final (label, tone, icon) = switch (row.status) {
      FeeStatus.due => (l.feeStatusDue, StatusTone.warning, AppIcons.waiting),
      FeeStatus.paid => (l.feeStatusPaid, StatusTone.success, AppIcons.checkCircle),
      FeeStatus.waived => (l.feeStatusWaived, StatusTone.neutral, AppIcons.checkCircle),
    };
    final how = switch (row.method) {
      'upi' => l.feeMethodUpi,
      'cash' => l.feeMethodCash,
      'other' => l.feeMethodOther,
      _ => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Wrap(
          spacing: AppSpacing.s12,
          runSpacing: AppSpacing.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            InkWell(
              borderRadius: AppRadius.smAll,
              onTap: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: row.shopId))),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(row.shopName, style: t.title.copyWith(color: c.ink)),
                    if ([row.shopCode, how, row.note].nonNulls.isNotEmpty)
                      Text([row.shopCode, how, row.note].nonNulls.join(' · '), style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                ),
              ),
            ),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusPill(label: label, tone: tone, icon: icon),
                if (row.status == FeeStatus.due) ...[
                  AppButton(label: l.feeMarkPaid, onPressed: () => onSet(FeeStatus.paid)),
                  AppButton(
                    label: l.feeWaive,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => onSet(FeeStatus.waived),
                  ),
                ] else
                  AppButton(
                    label: l.feeMarkDue,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => onSet(FeeStatus.due),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// How the ₹99 arrived: upi, cash or other.
class _MethodDialog extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTypography.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.feeHowPaid, style: t.h3),
              const SizedBox(height: AppSpacing.s16),
              for (final (value, label) in [
                ('upi', l.feeMethodUpi),
                ('cash', l.feeMethodCash),
                ('other', l.feeMethodOther),
              ]) ...[
                AppButton(
                  label: label,
                  variant: AppButtonVariant.secondary,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(value),
                ),
                const SizedBox(height: AppSpacing.s8),
              ],
              AppButton(
                label: l.cancel,
                variant: AppButtonVariant.ghost,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
