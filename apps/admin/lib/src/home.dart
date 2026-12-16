import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/admin_auth.dart';
import 'package:gys_admin/src/gate.dart' show refreshStage;
import 'package:gys_admin/src/pages/audit.dart';
import 'package:gys_admin/src/pages/commission.dart';
import 'package:gys_admin/src/pages/dashboard.dart';
import 'package:gys_admin/src/pages/gst.dart';
import 'package:gys_admin/src/pages/orders.dart';
import 'package:gys_admin/src/pages/people.dart';
import 'package:gys_admin/src/pages/reports.dart';
import 'package:gys_admin/src/pages/shops.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Pages of the admin website, in navigation order.
enum AdminSection { dashboard, shops, orders, customers, shopPeople, reports, commission, gst, audit }

/// The page showing, and the filter the dashboard can set (a shop status,
/// or which reports tab).
class AdminNav extends Notifier<(AdminSection, Object?)> {
  @override
  (AdminSection, Object?) build() => (AdminSection.dashboard, null);

  void go(AdminSection section, {ShopStatus? shopFilter, ReportsTab? reportsTab}) =>
      state = (section, shopFilter ?? reportsTab);
}

final adminNavProvider = NotifierProvider<AdminNav, (AdminSection, Object?)>(AdminNav.new);

/// Navigation rail on a laptop, a bottom bar on a narrow window.
class AdminHome extends ConsumerWidget {
  const new({super.key});

  static (IconData, String) _item(AppLocalizations l, AdminSection s) => switch (s) {
    AdminSection.dashboard => (AppIcons.home, l.navDashboard),
    AdminSection.shops => (AppIcons.stitching, l.navShops),
    AdminSection.customers => (AppIcons.user, l.navCustomers),
    AdminSection.shopPeople => (AppIcons.staff, l.navShopPeople),
    AdminSection.orders => (AppIcons.orders, l.orders),
    AdminSection.reports => (AppIcons.alert, l.navReports),
    AdminSection.commission => (AppIcons.discount, l.navCommission),
    AdminSection.gst => (AppIcons.idCard, l.navGst),
    AdminSection.audit => (AppIcons.notes, l.navAudit),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final (section, filter) = ref.watch(adminNavProvider);
    final page = switch (section) {
      AdminSection.dashboard => const DashboardPage(),
      AdminSection.shops => ShopsPage(key: ValueKey(filter), initialStatus: filter as ShopStatus?),
      AdminSection.orders => const OrdersPage(),
      AdminSection.customers => const PeoplePage(kind: 'customers'),
      AdminSection.shopPeople => const PeoplePage(kind: 'shop'),
      AdminSection.reports => ReportsPage(
        key: ValueKey(filter),
        initial: filter is ReportsTab ? filter : ReportsTab.orderProblems,
      ),
      AdminSection.commission => const CommissionPage(),
      AdminSection.gst => const GstPage(),
      AdminSection.audit => const AuditPage(),
    };
    void go(int i) => ref.read(adminNavProvider.notifier).go(AdminSection.values[i]);
    final signOut = AppIconButton(
      icon: AppIcons.logout,
      tooltip: l.signOutAction,
      variant: AppIconButtonVariant.plain,
      onPressed: () => ref.read(adminAuthProvider).signOut().then((_) => refreshStage(ref)),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                // Nine pages: the rail scrolls when the window is short.
                LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: section.index,
                          onDestinationSelected: go,
                          labelType: NavigationRailLabelType.all,
                          leading: const Padding(
                            padding: EdgeInsets.symmetric(vertical: AppSpacing.s16),
                            child: BrandMark(size: 40),
                          ),
                          trailing: Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s16),
                            child: signOut,
                          ),
                          destinations: [
                            for (final s in AdminSection.values)
                              NavigationRailDestination(icon: Icon(_item(l, s).$1), label: Text(_item(l, s).$2)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                VerticalDivider(width: 1, color: c.border),
                Expanded(child: SafeArea(child: page)),
              ],
            ),
          );
        }
        // Seven pages are too many for a bottom bar (Material: 3-5), so a
        // narrow window gets the same list in a navigation drawer.
        return Scaffold(
          appBar: AppBar(
            title: Text(l.adminTitle),
            actions: [signOut],
            automaticallyImplyLeading: false,
            leading: Builder(
              builder: (context) => AppIconButton(
                icon: AppIcons.menu,
                tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
                variant: AppIconButtonVariant.plain,
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
          drawer: Builder(
            builder: (context) => NavigationDrawer(
              selectedIndex: section.index,
              onDestinationSelected: (i) {
                go(i);
                Navigator.of(context).pop();
              },
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s16, AppSpacing.s24, AppSpacing.s16),
                  child: Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 40)),
                ),
                for (final s in AdminSection.values)
                  NavigationDrawerDestination(icon: Icon(_item(l, s).$1), label: Text(_item(l, s).$2)),
              ],
            ),
          ),
          body: SafeArea(child: page),
        );
      },
    );
  }
}
