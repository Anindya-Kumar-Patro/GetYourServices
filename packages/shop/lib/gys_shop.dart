/// Shop mode of the Dwaartak app: Home (requests and orders), the Shop tab
/// (details, prices, photos, staff), Profile, and registering a shop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show AppNotification;
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/home.dart';
import 'package:gys_shop/src/my_staff.dart';
import 'package:gys_shop/src/requests.dart';
import 'package:gys_shop/src/shop_tab.dart';
import 'package:material_ui/material_ui.dart';

export 'src/register_shop.dart' show RegisterShopScreen;

/// Home · Shop · Profile in shop mode.
final shopTabs = <ShellTab>[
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
