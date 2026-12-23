import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The owner's ₹99 months, newest first.
final FutureProviderFamily<Result<List<FeeMonth>>, String> feeMonthsProvider = FutureProvider.autoDispose
    .family<Result<List<FeeMonth>>, String>((ref, id) => ref.watch(shopFeesRepositoryProvider).months(id));

/// Shop tab subtitle: what's owed, all paid, or not started.
String? feeSummary(AppLocalizations l, List<FeeMonth>? months) {
  if (months == null) return null;
  if (months.isEmpty) return l.feeNotStarted;
  final due = months.where((m) => m.status == FeeStatus.due).fold<int>(0, (a, m) => a + m.amountPaise);
  return due > 0 ? l.feeSummaryDue(GysFormat.rupees(due)) : l.feeAllPaid;
}

/// Monthly fee (owner): ₹99 a month from the month after going live. Each
/// due month can be paid by UPI to Dwaartak; Dwaartak marks it paid.
class FeesScreen extends ConsumerWidget {
  const new({required this.shop, super.key});

  final ShopMembership shop;

  Future<void> _pay(BuildContext context, WidgetRef ref, Uri link) async {
    final ok = await ref.read(externalLauncherProvider)(link);
    if (!ok && context.mounted) {
      AppToast.show(context, message: context.l10n.upiOpenFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final state = ref.watch(feeMonthsProvider(shop.partnerId));
    return Scaffold(
      appBar: AppBar(title: Text(l.feeTitle)),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return RefreshIndicator(
            onRefresh: () => ref.refresh(feeMonthsProvider(shop.partnerId).future),
            child: ListView(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
              children: [
                Text(l.feeIntro(GysFormat.rupees(9900)), style: t.body.copyWith(color: c.ink2)),
                const SizedBox(height: AppSpacing.s16),
                ...switch (state) {
                  AsyncValue(value: Ok(value: final months)) when months.isEmpty => [
                    EmptyState(title: l.feeTitle, body: l.feeNone),
                  ],
                  AsyncValue(value: Ok(value: final months)) => [
                    for (final m in months) ...[
                      _MonthCard(
                        month: m,
                        label: f.monthYear(m.month),
                        onPay: switch (m.upiLink(l.feeUpiNote(shop.shopCode ?? shop.shopName, f.monthYear(m.month)))) {
                          final link? => () => unawaited(_pay(context, ref, link)),
                          null => null,
                        },
                      ),
                      const SizedBox(height: AppSpacing.s12),
                    ],
                    if (months.any((m) => m.status == FeeStatus.due))
                      Text(
                        months.first.upiId == null ? l.feeNoUpi : l.feePayNote,
                        style: t.bodySm.copyWith(color: c.ink2),
                      ),
                  ],
                  AsyncValue(value: Err()) || AsyncError() => [
                    ErrorState(
                      title: l.somethingWrong,
                      body: l.feeLoadError,
                      retryLabel: l.retry,
                      onRetry: () => ref.invalidate(feeMonthsProvider(shop.partnerId)),
                    ),
                  ],
                  _ => [SkeletonScope(semanticLabel: l.feeTitle, child: const SkeletonCard())],
                },
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const new({required this.month, required this.label, required this.onPay});

  final FeeMonth month;
  final String label;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final (status, tone, icon) = switch (month.status) {
      FeeStatus.due => (l.feeStatusDue, StatusTone.warning, AppIcons.waiting),
      FeeStatus.paid => (l.feeStatusPaid, StatusTone.success, AppIcons.checkCircle),
      FeeStatus.waived => (l.feeStatusWaived, StatusTone.neutral, AppIcons.checkCircle),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.s12,
              runSpacing: AppSpacing.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(label, style: t.title.copyWith(color: c.ink)),
                Text(GysFormat.rupees(month.amountPaise), style: AppTypography.tabular(t.body).copyWith(color: c.ink2)),
                StatusPill(label: status, tone: tone, icon: icon),
              ],
            ),
            if (onPay != null) ...[
              const SizedBox(height: AppSpacing.s12),
              AppButton(
                label: l.feePayUpi(GysFormat.rupees(month.amountPaise)),
                icon: AppIcons.send,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: onPay,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
