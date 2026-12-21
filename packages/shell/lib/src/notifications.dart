import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily, ProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/src/session.dart';
import 'package:material_ui/material_ui.dart';

/// What tapping a notification (in the list or a push) opens. Each app
/// gives its own (an order page, a request page).
typedef NotificationOpener = void Function(BuildContext context, AppNotification notification);

final notificationOpenerProvider = Provider<NotificationOpener?>((ref) => null);

/// The app's audience: the partner app shows shop notifications. A widget
/// call, because the role is overridden in the shell's own scope.
NotificationAudience audienceOf(WidgetRef ref) =>
    ref.watch(appRoleProvider) == AppRole.partner ? NotificationAudience.shop : NotificationAudience.customer;

/// The signed-in person's notifications for one app, newest first. Reloads
/// when Realtime says something changed. Keyed by audience because the app
/// role is set in the shell's own scope (widgets read it, providers can't).
final FutureProviderFamily<Result<List<AppNotification>>, NotificationAudience> notificationsProvider = FutureProvider
    .autoDispose
    .family<Result<List<AppNotification>>, NotificationAudience>((ref, audience) async {
      if (ref.watch(currentUserIdProvider).value == null) return const Ok([]);
      final repo = ref.watch(notificationsRepositoryProvider);
      final sub = repo.changes().listen((_) => ref.invalidateSelf());
      ref.onDispose(sub.cancel);
      return await repo.list(audience);
    });

final ProviderFamily<int, NotificationAudience> unreadNotificationsProvider = Provider.autoDispose
    .family<int, NotificationAudience>(
      (ref, audience) => switch (ref.watch(notificationsProvider(audience))) {
        AsyncData(value: Ok(:final value)) => value.where((n) => n.unread).length,
        _ => 0,
      },
    );

/// The line shown for a notification, in the reader's language.
String notificationText(AppLocalizations l, AppNotification n) => switch (n.kind) {
  'new_request' => l.notifNewRequest(n.param('order_code')),
  'request_accepted' => l.notifRequestAccepted(n.param('shop_name')),
  'request_declined' => l.notifRequestDeclined(n.param('shop_name')),
  'request_expired' => l.notifRequestExpired(n.param('shop_name')),
  'request_missed' => l.notifRequestMissed(n.param('order_code')),
  'request_cancelled' => l.notifRequestCancelled(n.param('order_code')),
  'order_cancelled_by_shop' => l.notifOrderCancelledByShop(n.param('shop_name'), n.param('order_code')),
  'items_received' => l.notifItemsReceived(n.param('shop_name')),
  'order_ready' => l.notifOrderReady(n.param('order_code')),
  'approve_amount' => l.notifApproveAmount(n.param('order_code')),
  'amount_approved' => l.notifAmountApproved(n.param('order_code')),
  'ready_date_revised' => l.notifReadyDateRevised(n.param('shop_name'), n.param('order_code')),
  'chat_message' => l.notifChatMessage(
    n.param('shop_name').isNotEmpty ? n.param('shop_name') : n.param('customer_name'),
  ),
  _ => l.notifOther,
};

IconData _icon(String kind) => switch (kind) {
  'new_request' => AppIcons.bell,
  'request_accepted' || 'order_ready' => AppIcons.checkCircle,
  'request_declined' || 'order_cancelled_by_shop' || 'request_cancelled' => AppIcons.close,
  'request_expired' || 'request_missed' => AppIcons.clock,
  'items_received' => AppIcons.shop,
  'approve_amount' => AppIcons.alert,
  'amount_approved' => AppIcons.checkCircle,
  'ready_date_revised' => AppIcons.dateRevised,
  'chat_message' => AppIcons.reply,
  _ => AppIcons.info,
};

Future<void> _open(BuildContext context, WidgetRef ref, AppNotification n) async {
  if (n.unread) {
    unawaited(
      ref.read(notificationsRepositoryProvider).markRead([n.id]).then((_) => ref.invalidate(notificationsProvider)),
    );
  }
  ref.read(notificationOpenerProvider)?.call(context, n);
}

/// A bell with the unread count; opens [NotificationsScreen].
class NotificationBell extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final unread = ref.watch(unreadNotificationsProvider(audienceOf(ref)));
    return Semantics(
      container: true,
      button: true,
      label: unread == 0 ? l.notificationsTitle : l.notificationsUnread(unread),
      excludeSemantics: true,
      child: IconButton(
        constraints: const BoxConstraints(minWidth: AppSpacing.minTouch, minHeight: AppSpacing.minTouch),
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotificationsScreen())),
        icon: Badge(
          isLabelVisible: unread > 0,
          label: Text(unread > 9 ? '9+' : '$unread'),
          backgroundColor: c.primary,
          textColor: c.onPrimary,
          child: Icon(AppIcons.bell, color: c.ink),
        ),
      ),
    );
  }
}

class NotificationsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final audience = audienceOf(ref);
    final result = ref.watch(notificationsProvider(audience));
    final unread = ref.watch(unreadNotificationsProvider(audience));
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));

    return Scaffold(
      appBar: AppBar(
        title: Text(l.notificationsTitle),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () async {
                await ref.read(notificationsRepositoryProvider).markRead();
                ref.invalidate(notificationsProvider);
              },
              child: Text(l.markAllRead),
            ),
          const SizedBox(width: AppSpacing.s4),
        ],
      ),
      body: switch (result) {
        AsyncData(value: Ok(value: final items)) when items.isEmpty => centered(
          EmptyState(title: l.notificationsEmptyTitle, body: l.notificationsEmptyBody),
        ),
        AsyncData(value: Ok(value: final items)) => RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider(audience).future),
          child: LayoutBuilder(
            builder: (context, box) {
              final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(0.0, double.infinity);
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: side),
                itemCount: items.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: c.border),
                itemBuilder: (context, i) {
                  final n = items[i];
                  return Semantics(
                    button: true,
                    child: InkWell(
                      onTap: () => unawaited(_open(context, ref, n)),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(_icon(n.kind), size: 24, color: n.unread ? c.primary : c.ink3),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      notificationText(l, n),
                                      style: (n.unread ? t.title : t.body).copyWith(color: c.ink),
                                    ),
                                    Text(f.dayTime(n.createdAt), style: t.bodySm.copyWith(color: c.ink2)),
                                  ],
                                ),
                              ),
                              // Unread in words too, never weight or colour alone.
                              if (n.unread) ...[
                                const SizedBox(width: AppSpacing.s8),
                                StatusPill(label: l.chatUnread, tone: StatusTone.info, icon: AppIcons.bell),
                              ],
                            ],
                          ),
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
            title: l.notificationsLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(notificationsProvider),
          ),
        ),
        _ => Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SkeletonList(semanticLabel: l.notificationsTitle),
        ),
      },
    );
  }
}
