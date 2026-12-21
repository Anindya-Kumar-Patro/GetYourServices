import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show AppNotification;
import 'package:gys_customer/src/addresses_screen.dart';
import 'package:gys_customer/src/favourites.dart';
import 'package:gys_customer/src/home_screen.dart';
import 'package:gys_customer/src/orders_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/gys_shop.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Run:  flutter run --flavor dev --dart-define-from-file=../../.env.dev
void main() {
  // Keep only the Lucide glyphs we use in release builds.
  LucideIcons.forceCompileTimeTreeShaking();
  // The website's "Sign in as partner" opens /app/?mode=shop (and the old
  // /pro/ address forwards there); "?mode=customer" opens customer mode.
  AppModeController.linkMode = modeFromLink(Uri.base);
  runApp(
    ProviderScope(
      child: GysShellApp(
        title: 'Dwaartak',
        packageName: 'in.dwaartak.app',
        tabs: tabs,
        openNotification: openCustomerNotification,
        // One app for customers and shops (docs/sections/SECTION_5_MERGE.md):
        // Profile switches between the two.
        shopTabs: shopTabs,
        openShopNotification: openShopNotification,
        registerShop: (_) => const RegisterShopScreen(),
      ),
    ),
  );
}

// Search lives in the home search bar (decided 2026-12-06), not a tab.
final tabs = <ShellTab>[
  ShellTab(icon: AppIcons.home, label: (l) => l.home, builder: (_) => const CustomerHome()),
  ShellTab(icon: AppIcons.orders, label: (l) => l.orders, builder: (_) => const OrdersTab()),
  ShellTab(
    icon: AppIcons.profile,
    label: (l) => l.profile,
    builder: (_) => const ProfilePlaceholder(top: [SavedShopsGroup(), SavedAddressesGroup()]),
  ),
];

/// A tapped notification opens its chat or its order.
void openCustomerNotification(BuildContext context, AppNotification n) {
  if (n.threadId case final thread?) return openChat(context, thread);
  final order = n.orderId;
  if (order != null) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(orderId: order)));
  }
}
