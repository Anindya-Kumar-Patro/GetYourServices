import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/gate.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart' show deviceLocale;
import 'package:material_ui/material_ui.dart';

/// The admin website: browser language (English when not Odia or Hindi),
/// light or dark like the computer.
class AdminApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = deviceLocale(context);
    return MaterialApp(
      title: 'Dwaartak Admin',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: GysLocales.supported,
      localizationsDelegates: GysLocales.delegates,
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      home: const AdminGate(),
    );
  }
}
