import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The server-side switches every app reads at start-up
/// (`public.app_config`, a single row, readable by anyone, writable by no
/// app user).
@immutable
class RemoteAppConfig {
  const new({required this.minVersion, required this.maintenanceMode, this.visibleVerticals = const ['beauty']});

  factory fromRow(Map<String, dynamic> row) => RemoteAppConfig(
    minVersion: row['min_version'] as String,
    maintenanceMode: row['maintenance_mode'] as bool,
    visibleVerticals: (row['visible_verticals'] as List?)?.cast<String>() ?? const ['beauty'],
  );

  /// Oldest app version allowed to run, "major.minor.patch".
  final String minVersion;
  final bool maintenanceMode;

  /// What the apps show: `beauty` (salons, parlours) and/or `clothing`
  /// (tailors, laundries; hidden for now, code kept).
  final List<String> visibleVerticals;
}

class RemoteAppConfigRepository {
  const new(this._client, {this.timeout = const Duration(seconds: 6)});

  final SupabaseClient _client;
  final Duration timeout;

  Future<Result<RemoteAppConfig>> fetch() async {
    try {
      final row = await _client
          .from('app_config')
          .select('min_version, maintenance_mode, visible_verticals')
          .eq('id', 1)
          .single()
          .timeout(timeout);
      return Ok(RemoteAppConfig.fromRow(row));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }
}

final remoteAppConfigRepositoryProvider = Provider<RemoteAppConfigRepository>(
  (ref) => RemoteAppConfigRepository(ref.watch(supabaseClientProvider)),
);

/// Compares "1.2.10" with "1.10.0" numerically. Missing parts count as 0;
/// anything after "+" or "-" (build numbers, pre-release tags) is ignored.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v.split(RegExp('[+-]')).first.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}
