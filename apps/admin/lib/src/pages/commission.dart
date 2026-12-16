import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show AdminShopScreen;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<CommissionRow>>, DateTime> adminCommissionProvider = FutureProvider.autoDispose
    .family<Result<List<CommissionRow>>, DateTime>((ref, m) => ref.watch(adminRepositoryProvider).commission(m));

/// The first day of this month in India (the clock is overridable in tests).
final adminMonthProvider = Provider<DateTime>((ref) {
  final today = todayInIndia();
  return DateTime.utc(today.year, today.month);
});

/// What each shop owes Dwaartak for a month: completed app orders, the work
/// after the discount, the commission. Monthly statements are a later
/// section.
class CommissionPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CommissionPage> createState() => _CommissionPageState();
}

class _CommissionPageState extends ConsumerState<CommissionPage> {
  late DateTime _month = ref.read(adminMonthProvider);

  void _shift(int months) => setState(() => _month = DateTime.utc(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final isCurrent = _month == ref.watch(adminMonthProvider);
    Widget cell(String text, {bool end = false, TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      child: Text(text, textAlign: end ? TextAlign.end : TextAlign.start, style: style ?? t.body),
    );
    return AdminPage(
      title: l.navCommission,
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
        Text(l.commissionNote, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(
          context,
          ref.watch(adminCommissionProvider(_month)),
          () => ref.invalidate(adminCommissionProvider(_month)),
          (rows) {
            if (rows.isEmpty) return Text(l.adminNothingHere);
            final orders = rows.fold<int>(0, (a, r) => a + r.orders);
            final base = rows.fold<int>(0, (a, r) => a + r.basePaise);
            final total = rows.fold<int>(0, (a, r) => a + r.commissionPaise);
            final num = AppTypography.tabular(t.body);
            return DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: c.border),
              ),
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(3),
                  1: FlexColumnWidth(),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(2),
                },
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.border)),
                    ),
                    children: [
                      cell(l.colShop, style: t.label),
                      cell(l.colOrders, end: true, style: t.label),
                      cell(l.colBase, end: true, style: t.label),
                      cell(l.colCommission, end: true, style: t.label),
                    ],
                  ),
                  for (final r in rows)
                    TableRow(
                      children: [
                        TableRowInkWell(
                          onTap: () =>
                              Navigator.of(context)
                                  .push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: r.shopId))),
                          child: cell(r.shopName),
                        ),
                        cell('${r.orders}', end: true, style: num),
                        cell(GysFormat.rupees(r.basePaise), end: true, style: num),
                        cell(GysFormat.rupees(r.commissionPaise), end: true, style: num),
                      ],
                    ),
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.border)),
                    ),
                    children: [
                      cell(l.totalLabel, style: t.title),
                      cell('$orders', end: true, style: AppTypography.tabular(t.title)),
                      cell(GysFormat.rupees(base), end: true, style: AppTypography.tabular(t.title)),
                      cell(GysFormat.rupees(total), end: true, style: AppTypography.tabular(t.title)),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
