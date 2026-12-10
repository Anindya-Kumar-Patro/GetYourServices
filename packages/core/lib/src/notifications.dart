import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Which app a notification belongs to (`notifications.audience`).
enum NotificationAudience {
  customer('customer'),
  shop('shop');

  new(this.wire);

  final String wire;
}

/// One entry in the in-app list. [kind] picks the text; [params] holds
/// codes and names only (order code, shop name, customer name).
@immutable
class AppNotification {
  const new({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.params = const {},
    this.orderId,
    this.threadId,
    this.partnerId,
    this.readAt,
  });

  factory fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    kind: j['kind'] as String,
    params: (j['params'] as Map?)?.cast<String, dynamic>() ?? const {},
    orderId: j['order_id'] as String?,
    threadId: j['thread_id'] as String?,
    partnerId: j['partner_id'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
    readAt: j['read_at'] == null ? null : DateTime.parse(j['read_at'] as String),
  );

  final String id;
  final String kind;
  final Map<String, dynamic> params;
  final String? orderId;
  final String? threadId;
  final String? partnerId;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get unread => readAt == null;

  String param(String key) => params[key] is String ? params[key] as String : '';
}

abstract interface class NotificationsRepository {
  /// Newest first.
  Future<Result<List<AppNotification>>> list(NotificationAudience audience, {int limit = 50});

  /// Fires when a notification for the signed-in person arrives or changes
  /// (Realtime). The caller reloads.
  Stream<void> changes();

  /// Marks [ids] read, or every unread one when null.
  Future<Result<void>> markRead([List<String>? ids]);

  /// This device's push token for [app] (`customer` / `partner`) on
  /// [platform] (`android` / `web`).
  Future<Result<void>> registerPushToken(String token, {required String app, required String platform});

  Future<Result<void>> unregisterPushToken(String token);
}

class SupabaseNotificationsRepository implements NotificationsRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<List<AppNotification>>> list(NotificationAudience audience, {int limit = 50}) => _guard(() async {
    final rows = await _client
        .from('notifications')
        .select('id, kind, params, order_id, thread_id, partner_id, created_at, read_at')
        .eq('audience', audience.wire)
        .order('created_at', ascending: false)
        .limit(limit);
    return [for (final r in rows) AppNotification.fromJson(r)];
  });

  @override
  Stream<void> changes() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const Stream.empty();
    late final RealtimeChannel channel;
    final out = StreamController<void>.broadcast(onCancel: () => unawaited(_client.removeChannel(channel)));
    channel = _client
        .channel('notifications:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: uid),
          callback: (_) => out.add(null),
        )
        .subscribe();
    return out.stream;
  }

  @override
  Future<Result<void>> markRead([List<String>? ids]) =>
      _guard(() => _client.rpc<void>('mark_notifications_read', params: {'p_ids': ids}));

  @override
  Future<Result<void>> registerPushToken(String token, {required String app, required String platform}) => _guard(
    () => _client.rpc<void>('register_push_token', params: {'p_token': token, 'p_app': app, 'p_platform': platform}),
  );

  @override
  Future<Result<void>> unregisterPushToken(String token) =>
      _guard(() => _client.rpc<void>('unregister_push_token', params: {'p_token': token}));
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => SupabaseNotificationsRepository(ref.watch(supabaseClientProvider)),
);
