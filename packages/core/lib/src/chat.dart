import 'dart:async';
import 'dart:math' show Random;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/shop_media.dart' show maxPhotoBytes, sniffMime;
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime? _instant(Object? v) => v is String ? DateTime.parse(v) : null;

/// Which side the reader is on.
enum ChatSide { customer, shop }

/// One chat in a list (`my_chat_threads`).
@immutable
class ChatThread {
  const new({
    required this.id,
    required this.partnerId,
    required this.shopName,
    required this.customerName,
    this.orderId,
    this.orderCode,
    this.lastMessageAt,
    this.lastBody,
    this.lastHasPhoto = false,
    this.lastFromShop = false,
    this.unread = false,
    this.blockedByMe = false,
    this.blockedByOther = false,
    this.isOpen = true,
  });

  factory fromJson(Map<String, dynamic> j) => ChatThread(
    id: j['id'] as String,
    partnerId: j['partner_id'] as String,
    shopName: j['shop_name'] as String? ?? '',
    customerName: j['customer_name'] as String? ?? '',
    orderId: j['order_id'] as String?,
    orderCode: j['order_code'] as String?,
    lastMessageAt: _instant(j['last_message_at']),
    lastBody: j['last_body'] as String?,
    lastHasPhoto: j['last_has_photo'] as bool? ?? false,
    lastFromShop: j['last_sender_role'] == 'shop',
    unread: j['unread'] as bool? ?? false,
    blockedByMe: j['blocked_by_me'] as bool? ?? false,
    blockedByOther: j['blocked_by_other'] as bool? ?? false,
    isOpen: j['is_open'] as bool? ?? true,
  );

  final String id;
  final String partnerId;
  final String shopName;
  final String customerName;

  /// Null for "Ask the shop" (before booking).
  final String? orderId;
  final String? orderCode;
  final DateTime? lastMessageAt;
  final String? lastBody;
  final bool lastHasPhoto;
  final bool lastFromShop;
  final bool unread;
  final bool blockedByMe;
  final bool blockedByOther;

  /// Order chats close 7 days after the order ends.
  final bool isOpen;

  bool get canWrite => isOpen && !blockedByMe && !blockedByOther;

  /// The other side's name for [side].
  String otherName(ChatSide side) => side == ChatSide.customer ? shopName : customerName;
}

@immutable
class ChatMessage {
  const new({
    required this.id,
    required this.fromShop,
    required this.createdAt,
    this.body,
    this.photoPath,
    this.employeeCode,
    this.mine = false,
  });

  factory fromJson(Map<String, dynamic> j, {String? me}) => ChatMessage(
    id: j['id'] as String,
    fromShop: j['sender_role'] == 'shop',
    body: j['body'] as String?,
    photoPath: j['photo_path'] as String?,
    employeeCode: j['employee_code'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
    mine: me != null && j['sender_id'] == me,
  );

  final String id;
  final bool fromShop;
  final String? body;

  /// In the private `chat-photos` bucket; shown through a short-lived link.
  final String? photoPath;

  /// Shop messages: the staff member's EMP ID (EMP-03).
  final String? employeeCode;
  final DateTime createdAt;

  /// Sent by the signed-in person (a shop's other staff are not "mine").
  final bool mine;
}

/// Why a message is reported (`chat_reports.reason`).
enum ChatReportReason {
  abusive('abusive'),
  spam('spam'),
  unsafe('unsafe'),
  other('other');

  new(this.wire);

  final String wire;
}

/// Why sending was refused, for messages the person can act on.
enum ChatProblem { closed, blocked, tooFast, tooLong }

ChatProblem? _chatProblem(String message) => switch (message) {
  'this chat has closed' => ChatProblem.closed,
  'this chat is blocked' => ChatProblem.blocked,
  'too many messages: wait a minute' => ChatProblem.tooFast,
  'a message can be up to 2000 characters' => ChatProblem.tooLong,
  _ => null,
};

abstract interface class ChatRepository {
  /// The customer's chats, or the shop's when [partnerId] is given.
  Future<Result<List<ChatThread>>> threads({String? partnerId});

  /// One chat (also before its first message).
  Future<Result<ChatThread?>> thread(String threadId, {String? partnerId});

  /// "Ask the shop": the customer's one chat with a shop.
  Future<Result<String>> openShopChat(String partnerId);

  /// The order's chat (customer, or shop staff who answer requests).
  Future<Result<String>> openOrderChat(String orderId);

  /// Oldest first; the newest [limit].
  Future<Result<List<ChatMessage>>> messages(String threadId, {int limit = 200});

  /// Fires when a message arrives in [threadId] (Realtime).
  Stream<void> messageChanges(String threadId);

  /// Fires when any of the person's chats change (new message, read).
  Stream<void> threadChanges();

  /// Text and/or a photo (uploaded first). When refused for a reason the
  /// person can act on, [ChatSendFailure.of] gives the [ChatProblem].
  Future<Result<void>> send(String threadId, {String? body, Uint8List? photo});

  Future<Result<void>> markRead(String threadId);

  Future<Result<void>> setBlocked(String threadId, {required bool blocked});

  /// [ConflictFailure] when already reported.
  Future<Result<void>> report(String messageId, ChatReportReason reason, {String? note});

  /// A link to a chat photo, valid for an hour.
  Future<Result<String>> photoUrl(String path);
}

/// A send the server refused for a reason the person can act on.
final class ChatSendFailure {
  const new _();

  /// The [ChatProblem] behind [f], if any.
  static ChatProblem? of(AppFailure f) => switch (f) {
    ValidationFailure(field: final field?) when field.startsWith('chat:') =>
      ChatProblem.values.where((p) => 'chat:${p.name}' == field).firstOrNull,
    _ => null,
  };
}

class SupabaseChatRepository implements ChatRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 20);
  static const _bucket = 'chat-photos';

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on PostgrestException catch (e) {
      if (e.code == 'P0001') {
        final p = _chatProblem(e.message);
        if (p != null) return Err(ValidationFailure(field: 'chat:${p.name}', debugMessage: 'chat refused'));
        if (e.message == 'you have already reported this message') {
          return const Err(ConflictFailure(debugMessage: 'already reported'));
        }
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<List<ChatThread>>> threads({String? partnerId}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('my_chat_threads', params: {'p_partner': partnerId});
    return [for (final r in rows.cast<Map<String, dynamic>>()) ChatThread.fromJson(r)];
  });

  @override
  Future<Result<ChatThread?>> thread(String threadId, {String? partnerId}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'my_chat_threads',
      params: {'p_partner': partnerId, 'p_thread': threadId},
    );
    return rows.isEmpty ? null : ChatThread.fromJson(rows.first as Map<String, dynamic>);
  });

  @override
  Future<Result<String>> openShopChat(String partnerId) =>
      _guard(() => _client.rpc<String>('open_shop_chat', params: {'p_partner': partnerId}));

  @override
  Future<Result<String>> openOrderChat(String orderId) =>
      _guard(() => _client.rpc<String>('open_order_chat', params: {'p_order': orderId}));

  @override
  Future<Result<List<ChatMessage>>> messages(String threadId, {int limit = 200}) => _guard(() async {
    final me = _client.auth.currentUser?.id;
    final rows = await _client
        .from('chat_messages')
        .select('id, sender_id, sender_role, employee_code, body, photo_path, created_at')
        .eq('thread_id', threadId)
        .order('created_at', ascending: false)
        .limit(limit);
    return [for (final r in rows.reversed) ChatMessage.fromJson(r, me: me)];
  });

  Stream<void> _changes(String name, String table, PostgresChangeFilter? filter) {
    late final RealtimeChannel channel;
    final out = StreamController<void>.broadcast(onCancel: () => unawaited(_client.removeChannel(channel)));
    channel = _client
        .channel(name)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: filter,
          callback: (_) => out.add(null),
        )
        .subscribe();
    return out.stream;
  }

  @override
  Stream<void> messageChanges(String threadId) => _changes(
    'chat:$threadId',
    'chat_messages',
    PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'thread_id', value: threadId),
  );

  @override
  Stream<void> threadChanges() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const Stream.empty();
    // Row-level security limits Realtime to the person's own chats.
    return _changes('chats:$uid', 'chat_threads', null);
  }

  @override
  Future<Result<void>> send(String threadId, {String? body, Uint8List? photo}) async {
    String? path;
    if (photo != null) {
      final mime = sniffMime(photo);
      if (mime == null || mime == 'application/pdf') return const Err(FileRefused(FileProblem.wrongType));
      if (photo.length > maxPhotoBytes) return const Err(FileRefused(FileProblem.tooBig));
      final ext = switch (mime) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
      final r = Random.secure();
      final name = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      path = '$threadId/$name.$ext';
      final up = await _guard(
        () => _client.storage.from(_bucket).uploadBinary(path!, photo, fileOptions: FileOptions(contentType: mime)),
      );
      if (up case Err(:final failure)) return Err(failure);
    }
    final text = body?.trim();
    return await _guard(
      () => _client.rpc<String>(
        'send_chat_message',
        params: {'p_thread': threadId, if (text != null && text.isNotEmpty) 'p_body': text, 'p_photo_path': ?path},
      ),
    );
  }

  @override
  Future<Result<void>> markRead(String threadId) =>
      _guard(() => _client.rpc<void>('mark_chat_read', params: {'p_thread': threadId}));

  @override
  Future<Result<void>> setBlocked(String threadId, {required bool blocked}) =>
      _guard(() => _client.rpc<void>('set_chat_blocked', params: {'p_thread': threadId, 'p_blocked': blocked}));

  @override
  Future<Result<void>> report(String messageId, ChatReportReason reason, {String? note}) {
    final n = note?.trim();
    return _guard(
      () => _client.rpc<String>(
        'report_chat_message',
        params: {'p_message': messageId, 'p_reason': reason.wire, if (n != null && n.isNotEmpty) 'p_note': n},
      ),
    );
  }

  @override
  Future<Result<String>> photoUrl(String path) =>
      _guard(() => _client.storage.from(_bucket).createSignedUrl(path, 3600));
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => SupabaseChatRepository(ref.watch(supabaseClientProvider)),
);
