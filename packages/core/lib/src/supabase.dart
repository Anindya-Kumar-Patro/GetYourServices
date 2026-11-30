import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_config.dart';
import 'package:gys_core/src/log.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Call once in `main()` before `runApp`, with the validated config.
Future<void> initSupabase(AppConfig config) async {
  await Supabase.initialize(
    url: config.supabaseUrl.toString(),
    publishableKey: config.supabasePublishableKey,
    debug: false, // Supabase's own debug logs can print request bodies.
  );
  Log.info('supabase ready', {'flavor': config.flavor.name});
}

/// The one Supabase client. Override in tests.
final supabaseClientProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);
