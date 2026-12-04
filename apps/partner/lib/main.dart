import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart' show AppRole;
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
      child: GysShellApp(title: 'DwaarTak Pro', packageName: 'in.dwaartak.pro', tabs: tabs, role: AppRole.partner),
    ),
  );
}

final tabs = <ShellTab>[
  ShellTab(icon: AppIcons.home, label: (l) => l.home, builder: (_) => const PartnerHomePlaceholder()),
  ShellTab(icon: AppIcons.orders, label: (l) => l.orders, builder: null),
  ShellTab(icon: AppIcons.stitching, label: (l) => l.shop, builder: null),
  ShellTab(icon: AppIcons.profile, label: (l) => l.profile, builder: (_) => const ProfilePlaceholder()),
];

/// Section 1 home: no requests yet.
class PartnerHomePlaceholder extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(title: l.partnerHomeTitle, body: l.partnerHomeBody),
      ),
    );
  }
}
