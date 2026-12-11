import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show AppNotification, AppRole;
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_partner/src/home.dart';
import 'package:gys_partner/src/my_staff.dart';
import 'package:gys_partner/src/register_shop.dart';
import 'package:gys_partner/src/requests.dart';
import 'package:gys_partner/src/shop_tab.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Run:  flutter run --flavor dev --dart-define-from-file=../../.env.dev
void main() {
  // Keep only the Lucide glyphs we use in release builds.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(
    ProviderScope(
      child: GysShellApp(
        title: 'Dwaartak Pro',
        packageName: 'in.dwaartak.pro',
        tabs: tabs,
        role: AppRole.partner,
        registerShop: (_) => const RegisterShopScreen(),
        openNotification: openShopNotification,
      ),
    ),
  );
}

/// Home · Shop · Profile. Orders arrives with quick jobs (Section 5); the
/// Shop tab grows as the onboarding steps land.
final tabs = <ShellTab>[
  ShellTab(icon: AppIcons.home, label: (l) => l.home, builder: (_) => const PartnerHome()),
  ShellTab(icon: AppIcons.stitching, label: (l) => l.shop, builder: (_) => const ShopTab()),
  ShellTab(
    icon: AppIcons.profile,
    label: (l) => l.profile,
    builder: (_) => const ProfilePlaceholder(top: [CurrentShopGroup(), MyStaffGroup()]),
  ),
];

/// A tapped shop notification opens its chat or its request.
void openShopNotification(BuildContext context, AppNotification n) {
  if (n.threadId case final thread?) {
    final shop = n.partnerId ?? ProviderScope.containerOf(context).read(currentShopProvider)?.partnerId;
    return openChat(context, thread, partnerId: shop);
  }
  final order = n.orderId;
  if (order != null) openRequest(context, order);
}
