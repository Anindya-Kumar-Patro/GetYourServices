import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/app.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Dwaartak Admin (web). Run:
///   flutter run -d chrome --dart-define-from-file=../../.env.dev
void main() {
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const ProviderScope(child: AdminApp()));
}
