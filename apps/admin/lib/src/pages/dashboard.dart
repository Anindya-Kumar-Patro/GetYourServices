import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/home.dart';
import 'package:gys_admin/src/pages/reports.dart' show ReportsTab;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProvider<Result<DashboardCounts>> dashboardProvider = FutureProvider.autoDispose<Result<DashboardCounts>>(
  (ref) => ref.watch(adminRepositoryProvider).dashboard(),
);

/// Counts that need attention first, then the size of things. Each count
/// opens its list.
class DashboardPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final nav = ref.read(adminNavProvider.notifier);
    return AdminPage(
      title: l.navDashboard,
      actions: [
        AppIconButton(
          icon: AppIcons.retry,
          tooltip: l.refreshAction,
          variant: AppIconButtonVariant.plain,
          onPressed: () => ref.invalidate(dashboardProvider),
        ),
      ],
      children: [
        asyncBody(context, ref.watch(dashboardProvider), () => ref.invalidate(dashboardProvider), (d) {
          final tiles = <(String, int, VoidCallback, bool)>[
            (
              l.dashWaiting,
              d['shops_waiting'],
              () => nav.go(AdminSection.shops, shopFilter: ShopStatus.submitted),
              true,
            ),
            (l.dashDocs, d['documents_pending'], () => nav.go(AdminSection.gst), true),
            (
              l.dashIssues,
              d['issues_open'],
              () => nav.go(AdminSection.reports, reportsTab: ReportsTab.orderProblems),
              true,
            ),
            (
              l.dashChatReports,
              d['chat_reports_open'],
              () => nav.go(AdminSection.reports, reportsTab: ReportsTab.chats),
              true,
            ),
            (l.dashReports, d['reports_open'], () => nav.go(AdminSection.reports, reportsTab: ReportsTab.shops), true),
            (
              l.dashReviewRequests,
              d['review_requests'],
              () => nav.go(AdminSection.shops, shopFilter: ShopStatus.live),
              true,
            ),
            (l.dashOrdersToday, d['orders_today'], () => nav.go(AdminSection.orders), false),
            (l.dashOrdersMonth, d['orders_month'], () => nav.go(AdminSection.orders), false),
            (l.dashOrdersActive, d['orders_active'], () => nav.go(AdminSection.orders), false),
            (l.dashLive, d['shops_live'], () => nav.go(AdminSection.shops, shopFilter: ShopStatus.live), false),
            (l.dashDraft, d['shops_draft'], () => nav.go(AdminSection.shops, shopFilter: ShopStatus.draft), false),
            (
              l.dashSuspended,
              d['shops_suspended'],
              () => nav.go(AdminSection.shops, shopFilter: ShopStatus.suspended),
              false,
            ),
            (l.dashCustomers, d['customers'], () => nav.go(AdminSection.customers), false),
            (l.dashShopPeople, d['shop_people'], () => nav.go(AdminSection.shopPeople), false),
            (l.dashNewPeople, d['new_people_7d'], () => nav.go(AdminSection.customers), false),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  // Equal columns that fill the width; at least 200 wide each.
                  const gap = AppSpacing.s12;
                  final cols = ((box.maxWidth + gap) / (200 + gap)).floor().clamp(1, 5);
                  final width = (box.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final (label, count, onTap, attention) in tiles)
                        SizedBox(
                          width: width,
                          child: Semantics(
                            button: true,
                            label: '$label: $count',
                            excludeSemantics: true,
                            child: Material(
                              color: c.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                                side: BorderSide(color: attention && count > 0 ? c.primary : c.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: onTap,
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.s16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('$count', style: AppTypography.tabular(t.h1).copyWith(color: c.ink)),
                                      const SizedBox(height: AppSpacing.s4),
                                      Text(label, style: t.bodySm.copyWith(color: c.ink2)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        }),
      ],
    );
  }
}
