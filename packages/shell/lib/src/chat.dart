import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily, ProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/notifications.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Picks one chat photo (camera or gallery), resized to 1600 px and
/// re-encoded, so a phone photo sends at a few hundred KB. Null when
/// cancelled. Tests replace it.
typedef ChatPhotoPicker = Future<Uint8List?> Function({required bool camera});

final chatPhotoPickerProvider = Provider<ChatPhotoPicker>(
  (ref) => ({required camera}) async {
    final f = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    return f == null ? null : await f.readAsBytes();
  },
);

/// The chats of the customer (null) or of a shop (its id), newest first.
/// Reloads on Realtime.
final FutureProviderFamily<Result<List<ChatThread>>, String?> chatThreadsProvider = FutureProvider.autoDispose
    .family<Result<List<ChatThread>>, String?>((ref, partnerId) async {
      if (ref.watch(currentUserIdProvider).value == null) return const Ok([]);
      final repo = ref.watch(chatRepositoryProvider);
      final sub = repo.threadChanges().listen((_) => ref.invalidateSelf());
      ref.onDispose(sub.cancel);
      return await repo.threads(partnerId: partnerId);
    });

final ProviderFamily<int, String?> unreadChatsProvider = Provider.autoDispose.family<int, String?>(
  (ref, partnerId) => switch (ref.watch(chatThreadsProvider(partnerId))) {
    AsyncData(value: Ok(:final value)) => value.where((t) => t.unread).length,
    _ => 0,
  },
);

/// Opens a chat page.
void openChat(BuildContext context, String threadId, {String? partnerId}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ChatScreen(threadId: threadId, partnerId: partnerId),
  ),
);

/// Opens (creating if needed) a chat via [open], then shows it; a toast if
/// it can't.
Future<void> openChatVia(BuildContext context, Future<Result<String>> Function() open, {String? partnerId}) async {
  final l = context.l10n;
  final r = await open();
  if (!context.mounted) return;
  switch (r) {
    case Ok(value: final id):
      openChat(context, id, partnerId: partnerId);
    case Err():
      AppToast.show(context, message: l.chatOpenFailed, tone: AppToastTone.error);
  }
}

String _preview(AppLocalizations l, ChatThread t, ChatSide side) {
  final text = t.lastHasPhoto && (t.lastBody == null || t.lastBody!.isEmpty) ? l.chatPhotoPreview : (t.lastBody ?? '');
  final mine = t.lastFromShop == (side == ChatSide.shop);
  return mine ? l.chatYouPrefix(text) : text;
}

/// A chats button with the unread count (Home headers, order pages).
class ChatsButton extends ConsumerWidget {
  const new({this.partnerId, super.key});

  final String? partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final unread = ref.watch(unreadChatsProvider(partnerId));
    return Semantics(
      container: true,
      button: true,
      label: unread == 0 ? l.chatsTitle : l.chatsUnread(unread),
      excludeSemantics: true,
      child: IconButton(
        constraints: const BoxConstraints(minWidth: AppSpacing.minTouch, minHeight: AppSpacing.minTouch),
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatListScreen(partnerId: partnerId))),
        icon: Badge(
          isLabelVisible: unread > 0,
          label: Text(unread > 9 ? '9+' : '$unread'),
          backgroundColor: c.primary,
          textColor: c.onPrimary,
          child: Icon(AppIcons.reply, color: c.ink),
        ),
      ),
    );
  }
}

/// The person's chats: the other side, what it's about, the last message,
/// unread marked with a dot and the word "New" (never colour alone).
class ChatListScreen extends ConsumerWidget {
  const new({this.partnerId, super.key});

  /// Set in the partner app: this shop's chats.
  final String? partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final side = partnerId == null ? ChatSide.customer : ChatSide.shop;
    final result = ref.watch(chatThreadsProvider(partnerId));
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));
    return Scaffold(
      appBar: AppBar(title: Text(l.chatsTitle)),
      body: switch (result) {
        AsyncData(value: Ok(value: final list)) when list.isEmpty => centered(
          EmptyState(
            title: l.chatsEmptyTitle,
            body: side == ChatSide.customer ? l.chatsEmptyBodyCustomer : l.chatsEmptyBodyShop,
          ),
        ),
        AsyncData(value: Ok(value: final list)) => RefreshIndicator(
          onRefresh: () => ref.refresh(chatThreadsProvider(partnerId).future),
          child: LayoutBuilder(
            builder: (context, box) {
              final side0 = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(0.0, double.infinity);
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: side0),
                itemCount: list.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: c.border),
                itemBuilder: (context, i) {
                  final th = list[i];
                  final about = th.orderCode == null ? l.chatQuestion : l.chatAboutOrder(th.orderCode!);
                  return Semantics(
                    button: true,
                    child: InkWell(
                      onTap: () => openChat(context, th.id, partnerId: partnerId),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(th.otherName(side), style: th.unread ? t.title : t.bodyLg),
                                  Text(about, style: t.bodySm.copyWith(color: c.ink2)),
                                  const SizedBox(height: AppSpacing.s4),
                                  Text(
                                    _preview(l, th, side),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.body.copyWith(color: th.unread ? c.ink : c.ink2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (th.lastMessageAt case final at?)
                                  Text(f.day(at), style: t.bodySm.copyWith(color: c.ink2)),
                                if (th.unread) ...[
                                  const SizedBox(height: AppSpacing.s4),
                                  StatusPill(label: l.chatUnread, tone: StatusTone.info, icon: AppIcons.bell),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        AsyncData(value: Err()) || AsyncError() => centered(
          ErrorState(
            title: l.chatsLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(chatThreadsProvider(partnerId)),
          ),
        ),
        _ => Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SkeletonList(semanticLabel: l.chatsTitle),
        ),
      },
    );
  }
}

/// One conversation. Text and photos; shop messages carry the staff
/// member's EMP ID; the other side's messages can be reported (long press);
/// the chat can be blocked from the menu. Phone numbers never appear.
class ChatScreen extends ConsumerStatefulWidget {
  const new({required this.threadId, this.partnerId, super.key});

  final String threadId;

  /// Set in the partner app (the shop side).
  final String? partnerId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  ChatThread? _thread;
  List<ChatMessage>? _messages;
  bool _failed = false;
  bool _sending = false;
  StreamSubscription<void>? _sub;

  ChatSide get _side => widget.partnerId == null ? ChatSide.customer : ChatSide.shop;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _sub = ref.read(chatRepositoryProvider).messageChanges(widget.threadId).listen((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(chatRepositoryProvider);
    final results = await Future.wait([
      repo.thread(widget.threadId, partnerId: widget.partnerId),
      repo.messages(widget.threadId),
    ]);
    if (!mounted) return;
    final th = results[0];
    final ms = results[1];
    setState(() {
      if (th case Ok(value: final ChatThread v)) _thread = v;
      if (ms case Ok(value: final List<ChatMessage> v)) _messages = v;
      _failed = th is Err || ms is Err;
    });
    // Seen: clears the unread mark and this chat's notifications.
    await repo.markRead(widget.threadId);
    ref
      ..invalidate(chatThreadsProvider(widget.partnerId))
      ..invalidate(notificationsProvider);
  }

  Future<void> _send({Uint8List? photo}) async {
    final l = context.l10n;
    final body = _text.text.trim();
    if (body.isEmpty && photo == null) return;
    setState(() => _sending = true);
    final r = await ref.read(chatRepositoryProvider).send(widget.threadId, body: body, photo: photo);
    if (!mounted) return;
    setState(() => _sending = false);
    switch (r) {
      case Ok():
        _text.clear();
        await _load();
      case Err(:final failure):
        final problem = ChatSendFailure.of(failure);
        AppToast.show(
          context,
          message: switch (problem) {
            ChatProblem.tooFast => l.chatTooFast,
            ChatProblem.closed => l.chatClosed,
            ChatProblem.blocked => l.chatBlockedByOther,
            _ => l.chatSendFailed,
          },
          tone: AppToastTone.error,
        );
        if (problem != null) await _load();
    }
  }

  Future<void> _photo() async {
    final l = context.l10n;
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.camera),
              title: Text(l.chatTakePhoto),
              onTap: () => Navigator.of(context).pop(true),
            ),
            ListTile(
              leading: const Icon(AppIcons.image),
              title: Text(l.chatChoosePhoto),
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (camera == null || !mounted) return;
    final bytes = await ref.read(chatPhotoPickerProvider)(camera: camera);
    if (bytes == null || !mounted) return;
    await _send(photo: bytes);
  }

  Future<void> _toggleBlock() async {
    final l = context.l10n;
    final th = _thread;
    if (th == null) return;
    final block = !th.blockedByMe;
    if (block) {
      final ok = await AppDialog.show(
        context,
        AppDialog(
          title: l.chatBlockTitle,
          body: l.chatBlockBody,
          confirmLabel: l.chatBlock,
          cancelLabel: l.cancel,
          destructive: true,
        ),
      );
      if (!ok || !mounted) return;
    }
    final r = await ref.read(chatRepositoryProvider).setBlocked(widget.threadId, blocked: block);
    if (!mounted) return;
    if (r is Err) AppToast.show(context, message: l.requestActionFailed, tone: AppToastTone.error);
    await _load();
  }

  Future<void> _report(ChatMessage m) async {
    final l = context.l10n;
    final picked = await showModalBottomSheet<(ChatReportReason, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ReportSheet(),
    );
    if (picked == null || !mounted) return;
    final r = await ref.read(chatRepositoryProvider).report(m.id, picked.$1, note: picked.$2);
    if (!mounted) return;
    AppToast.show(
      context,
      message: switch (r) {
        Ok() => l.chatReported,
        Err(failure: ConflictFailure()) => l.chatReportedAlready,
        Err() => l.chatReportFailed,
      },
      tone: r is Ok ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final th = _thread;
    final messages = _messages;
    final notice = switch (th) {
      null => null,
      ChatThread(isOpen: false) => l.chatClosed,
      ChatThread(blockedByMe: true) => l.chatBlockedByMe,
      ChatThread(blockedByOther: true) => l.chatBlockedByOther,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: th == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(th.otherName(_side), style: t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    th.orderCode == null ? l.chatQuestion : l.chatAboutOrder(th.orderCode!),
                    style: t.bodySm.copyWith(color: c.ink2),
                  ),
                ],
              ),
        actions: [
          if (th != null && th.isOpen)
            PopupMenuButton<void>(
              tooltip: l.chatMenu,
              icon: const Icon(AppIcons.moreVertical),
              itemBuilder: (_) => [
                PopupMenuItem<void>(
                  onTap: () => unawaited(_toggleBlock()),
                  child: Text(th.blockedByMe ? l.chatUnblock : l.chatBlock),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: switch ((messages, _failed)) {
              (null, true) => Center(
                child: ErrorState(
                  title: l.chatLoadError,
                  body: l.shopsLoadErrorBody,
                  retryLabel: l.retry,
                  onRetry: () => unawaited(_load()),
                ),
              ),
              (null, false) => const Center(child: CircularProgressIndicator()),
              (final List<ChatMessage> list, _) => LayoutBuilder(
                builder: (context, box) {
                  final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(
                    AppSpacing.screen,
                    double.infinity,
                  );
                  // Newest at the bottom, the list starts there.
                  return ListView.builder(
                    reverse: true,
                    padding: EdgeInsets.fromLTRB(side, AppSpacing.s12, side, AppSpacing.s12),
                    itemCount: list.length + 1,
                    itemBuilder: (context, i) {
                      if (i == list.length) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s16),
                          child: Text(
                            l.chatPrivacy,
                            textAlign: TextAlign.center,
                            style: t.bodySm.copyWith(color: c.ink2),
                          ),
                        );
                      }
                      final m = list[list.length - 1 - i];
                      final mineSide = m.fromShop == (_side == ChatSide.shop);
                      return _Bubble(
                        message: m,
                        mine: mineSide,
                        onReport: mineSide ? null : () => unawaited(_report(m)),
                      );
                    },
                  );
                },
              ),
            },
          ),
          if (notice != null)
            Container(
              width: double.infinity,
              color: c.surfaceSunken,
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Icon(AppIcons.info, size: 20, color: c.ink2),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(child: Text(notice, style: t.body)),
                    if (th?.blockedByMe ?? false)
                      AppButton(
                        label: l.chatUnblock,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => unawaited(_toggleBlock()),
                      ),
                  ],
                ),
              ),
            )
          else if (th != null)
            _Composer(controller: _text, sending: _sending, onSend: () => unawaited(_send()), onPhoto: _photo),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const new({required this.controller, required this.sending, required this.onSend, required this.onPhoto});

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s8, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppIconButton(icon: AppIcons.addPhoto, tooltip: l.chatAddPhoto, onPressed: sending ? null : onPhoto),
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: l.chatHint, counterText: ''),
                ),
              ),
              const SizedBox(width: AppSpacing.s4),
              AppIconButton(icon: AppIcons.send, tooltip: l.chatSend, onPressed: sending ? null : onSend),
            ],
          ),
        ),
      ),
    );
  }
}

/// A message: mine on the end side in a soft rose bubble, theirs on the
/// start side; shop messages show the staff EMP ID with the time.
class _Bubble extends ConsumerWidget {
  const new({required this.message, required this.mine, this.onReport});

  final ChatMessage message;
  final bool mine;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final m = message;
    final meta = [f.time(m.createdAt), if (m.fromShop && m.employeeCode != null) m.employeeCode!].join(' · ');
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: mine ? c.primarySoft : c.surface,
          borderRadius: AppRadius.mdAll,
          border: mine ? null : Border.all(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s12, AppSpacing.s8, AppSpacing.s12, AppSpacing.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.photoPath case final p?) ...[
                _ChatPhoto(path: p),
                if (m.body != null) const SizedBox(height: AppSpacing.s8),
              ],
              if (m.body case final b?) Text(b, style: t.bodyLg),
              const SizedBox(height: AppSpacing.s2),
              Text(meta, style: t.caption.copyWith(color: c.ink2)),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: onReport == null
            ? bubble
            : Semantics(
                customSemanticsActions: {CustomSemanticsAction(label: l.chatReport): onReport!},
                child: GestureDetector(onLongPress: () => unawaited(_menu(context)), child: bubble),
              ),
      ),
    );
  }

  Future<void> _menu(BuildContext context) async {
    final l = context.l10n;
    final report = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: ListTile(
          leading: const Icon(AppIcons.alert),
          title: Text(l.chatReport),
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (report ?? false) onReport?.call();
  }
}

final FutureProviderFamily<Result<String>, String> _photoUrlProvider = FutureProvider.autoDispose
    .family<Result<String>, String>((ref, path) => ref.watch(chatRepositoryProvider).photoUrl(path));

class _ChatPhoto extends ConsumerWidget {
  const new({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    Widget placeholder(String? text) => Container(
      width: 220,
      height: 160,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadius.smAll),
      child: text == null ? const CircularProgressIndicator() : Text(text, style: t.bodySm.copyWith(color: c.ink2)),
    );
    return switch (ref.watch(_photoUrlProvider(path))) {
      AsyncData(value: Ok(value: final url)) => ClipRRect(
        borderRadius: AppRadius.smAll,
        child: Image.network(
          url,
          width: 220,
          fit: BoxFit.cover,
          semanticLabel: l.chatPhotoPreview,
          errorBuilder: (_, _, _) => placeholder(l.chatPhotoUnavailable),
        ),
      ),
      AsyncData() || AsyncError() => placeholder(l.chatPhotoUnavailable),
      _ => placeholder(null),
    };
  }
}

/// Why a message is reported; "something else" needs a note.
class _ReportSheet extends StatefulWidget {
  const new();

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ChatReportReason? _reason;
  final _note = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _ok => _reason != null && (_reason != ChatReportReason.other || _note.text.trim().length >= 2);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    String label(ChatReportReason r) => switch (r) {
      ChatReportReason.abusive => l.chatReportAbusive,
      ChatReportReason.spam => l.chatReportSpam,
      ChatReportReason.unsafe => l.chatReportUnsafe,
      ChatReportReason.other => l.chatReportOther,
    };
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: l.chatReportTitle,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(
          label: l.chatReportSend,
          expand: true,
          onPressed: () {
            setState(() => _tried = true);
            if (_ok) Navigator.of(context).pop((_reason!, _note.text.trim().isEmpty ? null : _note.text.trim()));
          },
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.chatReportNote, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            for (final r in ChatReportReason.values)
              Semantics(
                selected: _reason == r,
                inMutuallyExclusiveGroup: true,
                button: true,
                child: InkWell(
                  onTap: () => setState(() => _reason = r),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                    child: Row(
                      children: [
                        Icon(
                          _reason == r ? AppIcons.checkCircle : AppIcons.radioOff,
                          size: 24,
                          color: _reason == r ? c.primary : c.ink3,
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(child: Text(label(r), style: t.bodyLg)),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.s8),
            AppTextField(
              label: l.chatReportOther,
              hint: l.chatReportNoteHint,
              controller: _note,
              maxLength: 500,
              maxLines: 2,
              error: _tried && _reason == ChatReportReason.other && !_ok ? l.chatReportNoteError : null,
              onChanged: (_) => setState(() {}),
            ),
            if (_tried && _reason == null) ...[
              const SizedBox(height: AppSpacing.s8),
              AppFieldError(l.cancelReasonError),
            ],
          ],
        ),
      ),
    );
  }
}
