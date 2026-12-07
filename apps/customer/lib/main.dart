import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_customer/src/favourites.dart';
import 'package:gys_customer/src/home_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Run:  flutter run --flavor dev --dart-define-from-file=../../.env.dev
void main() {
  // Keep only the Lucide glyphs we use in release builds.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(
    ProviderScope(
      child: GysShellApp(title: 'Dwaartak', packageName: 'in.dwaartak.app', tabs: tabs),
    ),
  );
}

// Search lives in the home search bar (decided 2026-12-06), not a tab.
final tabs = <ShellTab>[
  ShellTab(icon: AppIcons.home, label: (l) => l.home, builder: (_) => const CustomerHome()),
  ShellTab(icon: AppIcons.orders, label: (l) => l.orders, builder: (_) => const OrdersPlaceholder()),
  ShellTab(
    icon: AppIcons.profile,
    label: (l) => l.profile,
    builder: (_) => const ProfilePlaceholder(top: [SavedShopsGroup()]),
  ),
];

class OrdersPlaceholder extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(title: l.emptyOrdersTitle, body: l.emptyOrdersBody),
      ),
    );
  }
}
