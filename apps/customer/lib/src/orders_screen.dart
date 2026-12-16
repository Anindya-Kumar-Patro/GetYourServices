import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/order_extras.dart';
import 'package:gys_customer/src/pay_screen.dart';
import 'package:gys_customer/src/results_screen.dart';
import 'package:gys_customer/src/shop_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The customer's orders, newest first. Refreshed when a request is sent.
final FutureProvider<Result<List<CustomerOrder>>> myOrdersProvider =
    FutureProvider.autoDispose<Result<List<CustomerOrder>>>((ref) async {
      if (ref.watch(currentUserIdProvider).value == null) return const Ok([]);
      return await ref.watch(bookingRepositoryProvider).myOrders();
    });

final FutureProviderFamily<Result<CustomerOrder?>, String> customerOrderProvider = FutureProvider.autoDispose
    .family<Result<CustomerOrder?>, String>((ref, id) => ref.watch(bookingRepositoryProvider).order(id));

String _title(AppLocalizations l, CustomerOrder o, String lang) {
  if (o.lines.isEmpty) return l.orderCode(o.code);
  final first = o.lines.first.nameFor(lang);
  return o.lines.length == 1 ? first : l.moreItems(first, o.lines.length - 1);
}

void _open(BuildContext context, String id) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrderScreen(orderId: id)));

/// Orders tab: active orders with their progress, then past ones. Step 6
/// adds the full order detail (timeline, photos, cancel, help).
class OrdersTab extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(nowProvider)();
    final f = GysFormat(l);
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));

    return switch (ref.watch(myOrdersProvider)) {
      AsyncData(value: Ok(value: final orders)) when orders.isEmpty => centered(
        EmptyState(title: l.emptyOrdersTitle, body: l.emptyOrdersBody),
      ),
      AsyncData(value: Ok(value: final orders)) => RefreshIndicator(
        onRefresh: () => ref.refresh(myOrdersProvider.future),
        child: LayoutBuilder(
          builder: (context, box) {
            final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
            final active = [
              for (final o in orders)
                if (o.status.isActive) o,
            ];
            final past = [
              for (final o in orders)
                if (!o.status.isActive) o,
            ];
            Widget heading(String text) => Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s24, bottom: AppSpacing.s12),
              child: Semantics(header: true, child: Text(text, style: t.h3)),
            );
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s40),
              children: [
                if (active.isNotEmpty) heading(l.ordersActive),
                for (final o in active) ...[
                  Builder(
                    builder: (context) {
                      final s = orderStatusView(l, o.status);
                      final ready = o.revisedReadyDate ?? o.readyDate;
                      return OrderCard(
                        title: _title(l, o, lang),
                        shopName: o.shopName,
                        statusLabel: s.label,
                        statusTone: s.tone,
                        readyLabel: ready == null ? l.orderCode(o.code) : f.readyByDate(ready, now: now),
                        revised: o.revisedReadyDate != null,
                        stepsDone: o.status.step ?? 0,
                        stepsTotal: OrderStatus.steps,
                        progressLabel: l.stepOfTotal(o.status.step ?? 0, OrderStatus.steps),
                        onTap: () => _open(context, o.id),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.s12),
                ],
                if (past.isNotEmpty) heading(l.ordersPast),
                for (final o in past) _PastOrderTile(order: o, title: _title(l, o, lang), now: now),
              ],
            );
          },
        ),
      ),
      AsyncData(value: Err()) || AsyncError() => centered(
        ErrorState(
          title: l.ordersLoadError,
          body: l.shopsLoadErrorBody,
          retryLabel: l.retry,
          onRetry: () => ref.invalidate(myOrdersProvider),
        ),
      ),
      _ => Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: SkeletonList(semanticLabel: l.orders),
      ),
    };
  }
}

class _PastOrderTile extends StatelessWidget {
  const new({required this.order, required this.title, required this.now});

  final CustomerOrder order;
  final String title;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final s = orderStatusView(l, order.status);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => _open(context, order.id),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(
                      '${order.shopName} · ${l.bookedOn(GysFormat(l).day(order.createdAt, now: now))}',
                      style: t.bodySm.copyWith(color: c.ink2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              StatusPill(label: s.label, tone: s.tone, icon: s.icon),
            ],
          ),
        ),
      ),
    );
  }
}

/// One order: where it stands, when, what, and the estimate. Right after
/// booking it says "Request sent" and shows the shop's reply deadline.
/// Refreshes every 30 s while the shop has not answered (push arrives in
/// step 3).
class OrderScreen extends ConsumerStatefulWidget {
  const new({required this.orderId, this.justSent = false, super.key});

  final String orderId;
  final bool justSent;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      final o = ref.read(customerOrderProvider(widget.orderId)).value?.valueOrNull;
      if (o?.status == OrderStatus.requested) {
        ref
          ..invalidate(customerOrderProvider(widget.orderId))
          ..invalidate(myOrdersProvider);
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));
    final result = ref.watch(customerOrderProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (result) {
          AsyncData(value: Ok(value: final o?)) => l.orderCode(o.code),
          _ => '',
        }),
      ),
      body: switch (result) {
        AsyncData(value: Ok(value: final o?)) => RefreshIndicator(
          onRefresh: () {
            ref
              ..invalidate(customerOrderEventsProvider(widget.orderId))
              ..invalidate(customerOrderPhotosProvider(widget.orderId))
              ..invalidate(orderIssuesProvider(widget.orderId));
            return ref.refresh(customerOrderProvider(widget.orderId).future);
          },
          child: _OrderBody(order: o, justSent: widget.justSent),
        ),
        AsyncData(value: Ok(value: null)) => centered(EmptyState(title: l.orderLoadError, body: l.orderNotFound)),
        AsyncData(value: Err()) || AsyncError() => centered(
          ErrorState(
            title: l.orderLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(customerOrderProvider(widget.orderId)),
          ),
        ),
        _ => Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SkeletonList(semanticLabel: l.orders),
        ),
      },
    );
  }
}

class _OrderBody extends ConsumerWidget {
  const new({required this.order, required this.justSent});

  final CustomerOrder order;
  final bool justSent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = GysFormat(l);
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(nowProvider)();
    final o = order;
    final s = orderStatusView(l, o.status);
    final ready = o.revisedReadyDate ?? o.readyDate;
    final slot = o.slotStart;
    final slotText = slot == null
        ? null
        : o.slotEnd == null
        ? f.dayTime(slot, now: now)
        : '${f.day(slot, now: now)} · ${l.timeWindow(f.time(slot), f.time(o.slotEnd!))}';

    final (String headline, List<String> body) = switch (o.status) {
      OrderStatus.requested => (
        l.waitingForShop(o.shopName),
        [if (o.respondBy case final by?) l.replyByTime(f.dayTime(by, now: now)), l.replyExpiryNote],
      ),
      OrderStatus.accepted => (l.shopAccepted(o.shopName), const <String>[]),
      OrderStatus.declined => (
        l.shopDeclined(o.shopName),
        [if (o.statusNote case final r? when r.trim().isNotEmpty) l.declineReason(reasonText(l, r))],
      ),
      OrderStatus.expired => (s.label, [l.requestExpiredBody]),
      OrderStatus.disputed => (s.label, [l.disputedBody]),
      _ => (s.label, [if (o.statusNote case final r? when r.trim().isNotEmpty) l.declineReason(reasonText(l, r))]),
    };

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section, bottom: AppSpacing.s12),
      child: Semantics(header: true, child: Text(text, style: t.h3)),
    );
    Widget fact(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InlineIcon(icon, size: 18, color: c.ink2),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(child: Text(text, style: t.body)),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
          children: [
            if (justSent) ...[
              Row(
                children: [
                  Icon(AppIcons.checkCircle, color: c.success, size: 24),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(l.requestSent, style: t.title.copyWith(color: c.success)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusPill(label: s.label, tone: s.tone, icon: s.icon),
            ),
            const SizedBox(height: AppSpacing.s12),
            Semantics(header: true, child: Text(headline, style: t.h2)),
            for (final b in body) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(b, style: t.bodyLg.copyWith(color: c.ink2)),
            ],

            if (o.approvalPending) ...[const SizedBox(height: AppSpacing.s16), _ApproveCard(order: o)],
            if (o.status == OrderStatus.delivered) ...[
              const SizedBox(height: AppSpacing.s16),
              _CollectedCard(order: o),
            ],

            // ---------------------------------------------------------- when
            const SizedBox(height: AppSpacing.s16),
            if (slotText != null)
              fact(
                o.handOver == HandOver.pickup ? AppIcons.pickup : AppIcons.shop,
                o.handOver == HandOver.pickup ? l.pickupAt(slotText) : l.dropOffAt(slotText),
              ),
            if (o.pickupAddress case final a?) fact(AppIcons.pin, a),
            if (ready != null) fact(AppIcons.calendar, f.readyByDate(ready, now: now)),

            // ---------------------------------------------------------- progress
            heading(l.progressTitle),
            OrderProgress(order: o),

            // ---------------------------------------------------------- items
            heading(l.orderItemsTitle),
            for (final line in o.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                child: Text(orderLineText(l, line, lang), style: t.bodyLg),
              ),
            if (o.notes case final n? when n.trim().isNotEmpty) fact(AppIcons.notes, n),
            OrderPhotosSection(orderId: o.id),

            // ---------------------------------------------------------- bill
            heading(o.bill.isFinal ? l.billTitle : l.estimateTitle),
            BillSummary(bill: o.bill, showPickup: o.handOver == HandOver.pickup),
            if (o.amountPaidPaise case final paid?)
              fact(AppIcons.checkCircle, l.paidLine(GysFormat.rupees(paid), paymentModeText(l, o.paymentMode))),
            if (const {
              OrderStatus.received,
              OrderStatus.inProgress,
              OrderStatus.ready,
              OrderStatus.delivered,
            }.contains(o.status)) ...[
              const SizedBox(height: AppSpacing.s12),
              AppButton(
                label: l.billTitle,
                icon: AppIcons.orders,
                variant: o.status == OrderStatus.ready ? AppButtonVariant.primary : AppButtonVariant.secondary,
                expand: true,
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WhatToPayScreen(order: o))),
              ),
            ],

            OrderIssueCard(orderId: o.id),
            const SizedBox(height: AppSpacing.section),
            AppButton(
              label: l.chatWithShop,
              icon: AppIcons.reply,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => openChatVia(context, () => ref.read(chatRepositoryProvider).openOrderChat(o.id)),
            ),
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: l.getHelp,
              icon: AppIcons.info,
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed: () => unawaited(showHelpSheet(context, ref, o)),
            ),
            // Declined or no reply: similar shops for the same kind of work.
            if (o.status == OrderStatus.declined || o.status == OrderStatus.expired) ...[
              const SizedBox(height: AppSpacing.section),
              AppButton(
                label: l.findAnotherShop,
                icon: AppIcons.search,
                expand: true,
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => ResultsScreen(categoryId: o.categoryId))),
              ),
            ],
            // Free to cancel until the shop has the items (spec §11).
            if (o.status == OrderStatus.requested || o.status == OrderStatus.accepted) ...[
              const SizedBox(height: AppSpacing.section),
              AppButton(
                label: l.cancelRequest,
                icon: AppIcons.close,
                variant: AppButtonVariant.ghost,
                expand: true,
                onPressed: () => unawaited(showCancelSheet(context, ref, o.id)),
              ),
            ],
            if (justSent) ...[
              const SizedBox(height: AppSpacing.s8),
              AppButton(
                label: l.doneAction,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Why the customer cancels: a reason from the list or their own words.
Future<void> showCancelSheet(BuildContext context, WidgetRef ref, String orderId) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _CancelSheet(orderId: orderId),
);

class _CancelSheet extends ConsumerStatefulWidget {
  const new({required this.orderId});

  final String orderId;

  @override
  ConsumerState<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<_CancelSheet> {
  /// A listed reason, or null with [_other] for the customer's own words.
  CancelReason? _reason;
  bool _other = false;
  final _text = TextEditingController();
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String? get _note => _other ? (_text.text.trim().length >= 2 ? _text.text.trim() : null) : _reason?.wire;

  Future<void> _cancel() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final note = _note;
    if (note == null) return;
    setState(() => _busy = true);
    final r = await ref.read(bookingRepositoryProvider).cancel(widget.orderId, note);
    if (!mounted) return;
    setState(() => _busy = false);
    ref
      ..invalidate(customerOrderProvider(widget.orderId))
      ..invalidate(myOrdersProvider);
    if (r is Ok) {
      Navigator.of(context).pop();
      AppToast.show(context, message: l.requestCancelled, tone: AppToastTone.success);
    } else {
      AppToast.show(context, message: l.cancelFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    Widget option(String label, {required bool selected, required VoidCallback onTap}) => Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Row(
            children: [
              Icon(selected ? AppIcons.checkCircle : AppIcons.radioOff, size: 24, color: selected ? c.primary : c.ink3),
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: Text(label, style: t.bodyLg)),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: l.cancelWhyTitle,
        closeLabel: l.keepOrder,
        scrollable: true,
        action: AppButton(label: l.cancelRequest, expand: true, loading: _busy, onPressed: _cancel),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.cancelFreeNote, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            for (final r in CancelReason.values)
              option(
                reasonText(l, r.wire),
                selected: !_other && _reason == r,
                onTap: () => setState(() {
                  _reason = r;
                  _other = false;
                }),
              ),
            option(l.cancelOther, selected: _other, onTap: () => setState(() => _other = true)),
            if (_other) ...[
              const SizedBox(height: AppSpacing.s8),
              AppTextField(
                label: l.cancelOther,
                hint: l.cancelOtherHint,
                controller: _text,
                maxLength: 300,
                maxLines: 2,
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (_tried && _note == null) ...[const SizedBox(height: AppSpacing.s8), AppFieldError(l.cancelReasonError)],
          ],
        ),
      ),
    );
  }
}

/// The shop's final amount is more than 15 % above the estimate: approve it
/// (the shop starts), or cancel for free.
class _ApproveCard extends ConsumerStatefulWidget {
  const new({required this.order});

  final CustomerOrder order;

  @override
  ConsumerState<_ApproveCard> createState() => _ApproveCardState();
}

class _ApproveCardState extends ConsumerState<_ApproveCard> {
  bool _busy = false;

  Future<void> _approve() async {
    final l = context.l10n;
    setState(() => _busy = true);
    final r = await ref.read(bookingRepositoryProvider).approveFinalAmount(widget.order.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ref
      ..invalidate(customerOrderProvider(widget.order.id))
      ..invalidate(myOrdersProvider);
    AppToast.show(
      context,
      message: r is Ok ? l.approvedToast : l.approveFailed,
      tone: r is Ok ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final o = widget.order;
    final total = GysFormat.rupees(o.bill.totalPaise ?? 0);
    final estimate = Bill(
      itemsPaise: o.estimatePaise,
      discountPct: o.bill.discountPct,
      pickupFeePaise: o.bill.pickupFeePaise,
      expressPct: o.bill.expressPct,
    ).totalPaise;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.warningSoft, borderRadius: AppRadius.mdAll),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(AppIcons.alert, size: 20, color: c.warning),
                const SizedBox(width: AppSpacing.s8),
                Expanded(child: Text(l.approveAmountTitle, style: t.title)),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(l.approveAmountBody(total, estimate == null ? '' : GysFormat.rupees(estimate)), style: t.body),
            if (o.finalAmountNote case final n? when n.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s4),
              Text(l.approveReason(n), style: t.body),
            ],
            const SizedBox(height: AppSpacing.s8),
            Text(l.approveAmountNote, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s12),
            AppButton(label: l.approveAction(total), expand: true, loading: _busy, onPressed: _busy ? null : _approve),
          ],
        ),
      ),
    );
  }
}

/// Collected: confirm (the order completes) or say something's wrong (the
/// order waits for Dwaartak). Closes by itself 3 days after collection.
class _CollectedCard extends ConsumerStatefulWidget {
  const new({required this.order});

  final CustomerOrder order;

  @override
  ConsumerState<_CollectedCard> createState() => _CollectedCardState();
}

class _CollectedCardState extends ConsumerState<_CollectedCard> {
  bool _busy = false;

  Future<void> _confirm() async {
    final l = context.l10n;
    setState(() => _busy = true);
    final r = await ref.read(bookingRepositoryProvider).confirmCollected(widget.order.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ref
      ..invalidate(customerOrderProvider(widget.order.id))
      ..invalidate(myOrdersProvider);
    AppToast.show(
      context,
      message: r is Ok ? l.confirmedToast : l.requestActionFailed,
      tone: r is Ok ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: c.successSoft, borderRadius: AppRadius.mdAll),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.collectedTitle, style: t.title),
            const SizedBox(height: AppSpacing.s4),
            Text(l.collectedBody, style: t.body.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s12),
            AppButton(
              label: l.confirmCollected,
              icon: AppIcons.check,
              expand: true,
              loading: _busy,
              onPressed: _busy ? null : _confirm,
            ),
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: l.collectedProblem,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () async {
                await Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => ReportProblemScreen(orderId: widget.order.id)));
                ref
                  ..invalidate(customerOrderProvider(widget.order.id))
                  ..invalidate(myOrdersProvider);
              },
            ),
          ],
        ),
      ),
    );
  }
}
