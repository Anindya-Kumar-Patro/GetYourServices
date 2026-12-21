import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/mode.dart';
import 'package:gys_shell/src/notifications.dart';
import 'package:gys_shell/src/session.dart';
import 'package:material_ui/material_ui.dart';

/// Profile's first group in the one Dwaartak app: switch between customer
/// and shop mode. Customer mode with no shop offers "Register your shop"
/// (which opens shop mode's start: register, or join with a code). Hidden in
/// a single-role app, and in customer form on a shared shop phone.
class ModeSwitchGroup extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(dualModeProvider)) return const SizedBox.shrink();
    final l = context.l10n;
    final mode = ref.watch(appModeProvider);
    // Unread notifications waiting in the other mode, in words on the tile.
    final waiting = ref.watch(
      unreadNotificationsProvider(mode == AppRole.partner ? NotificationAudience.customer : NotificationAudience.shop),
    );
    final waitingText = waiting > 0 ? l.modeUnread(waiting) : null;
    if (mode == AppRole.partner) {
      if (ref.watch(authRepositoryProvider).sharedDeviceSession) return const SizedBox.shrink();
      return SettingsGroup(
        children: [
          SettingsTile(
            icon: AppIcons.switchMode,
            title: l.switchToCustomer,
            subtitle: l.switchToCustomerSub,
            value: waitingText,
            onTap: () => switchMode(context, ref, AppRole.customer),
          ),
        ],
      );
    }
    final shops = ref.watch(membershipsProvider).value?.valueOrNull ?? const <ShopMembership>[];
    return SettingsGroup(
      children: [
        if (shops.isEmpty)
          SettingsTile(
            icon: AppIcons.shop,
            title: l.registerYourShop,
            subtitle: l.registerYourShopSub,
            onTap: () => switchMode(context, ref, AppRole.partner),
          )
        else
          SettingsTile(
            icon: AppIcons.switchMode,
            title: l.switchToShop,
            subtitle: shops.length == 1 ? shops.single.shopName : l.switchToShopMany(shops.length),
            value: waitingText,
            onTap: () => switchMode(context, ref, AppRole.partner),
          ),
      ],
    );
  }
}

/// Switches mode and says which one opened (the whole app changes under the
/// person's finger, so it's confirmed in words).
void switchMode(BuildContext context, WidgetRef ref, AppRole to) {
  final l = context.l10n;
  unawaited(ref.read(appModeProvider.notifier).set(to));
  AppToast.show(context, message: to == AppRole.partner ? l.modeSwitchedShop : l.modeSwitchedCustomer);
}

/// Shop mode's start, picker and join pages in the one app: the way back to
/// customer mode (someone who tapped "Register your shop" by mistake).
class BackToCustomerButton extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(dualModeProvider) || ref.watch(authRepositoryProvider).sharedDeviceSession) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s16),
      child: AppButton(
        label: context.l10n.backToCustomer,
        icon: AppIcons.back,
        variant: AppButtonVariant.ghost,
        expand: true,
        onPressed: () => switchMode(context, ref, AppRole.customer),
      ),
    );
  }
}
