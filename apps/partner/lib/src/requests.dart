import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The current time; tests pin it so reply timers are stable.
final partnerNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Requests waiting for this shop's answer, closing soonest first. Reloads
/// when a notification arrives (a new request, a cancel).
final FutureProviderFamily<Result<List<CustomerOrder>>, String> shopRequestsProvider = FutureProvider.autoDispose
    .family<Result<List<CustomerOrder>>, String>((ref, partnerId) async {
      ref.watch(notificationsProvider(NotificationAudience.shop));
      return await ref.watch(shopOrdersRepositoryProvider).requests(partnerId);
    });

final FutureProviderFamily<Result<CustomerOrder?>, String> shopOrderProvider = FutureProvider.autoDispose
    .family<Result<CustomerOrder?>, String>((ref, id) => ref.watch(shopOrdersRepositoryProvider).order(id));

/// "Reply within 42 min", "Reply by Tomorrow · 10:30 AM", "Closing now".
String replyLabel(AppLocalizations l, DateTime? by, DateTime now) {
  if (by == null) return '';
  final left = by.difference(now);
  if (left.inMinutes < 1) return l.replyClosingNow;
  if (left.inMinutes < 60) return l.replyWithinMinutes(left.inMinutes);
  return l.replyByWhen(GysFormat(l).dayTime(by, now: now));
}

String _items(AppLocalizations l, CustomerOrder o, String lang) =>
    [for (final line in o.lines) orderLineText(l, line, lang)].join(', ');

String? _slot(AppLocalizations l, CustomerOrder o, DateTime now) {
  final start = o.slotStart;
  if (start == null) return null;
  final f = GysFormat(l);
  final when = o.slotEnd == null
      ? f.dayTime(start, now: now)
      : '${f.day(start, now: now)} · ${l.timeWindow(f.time(start), f.time(o.slotEnd!))}';
  return o.handOver == HandOver.pickup ? l.pickupAt(when) : l.dropOffAt(when);
}

void openRequest(BuildContext context, String orderId) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RequestScreen(orderId: orderId)));

/// Home: the requests to answer, each with its reply timer.
class NewRequestsSection extends ConsumerStatefulWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  ConsumerState<NewRequestsSection> createState() => _NewRequestsSectionState();
}

class _NewRequestsSectionState extends ConsumerState<NewRequestsSection> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Timers count down; the list itself reloads on Realtime and every
    // minute (a request that expired drops off).
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) ref.invalidate(shopRequestsProvider(widget.partnerId));
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(partnerNowProvider)();
    final result = ref.watch(shopRequestsProvider(widget.partnerId));
    return switch (result) {
      AsyncData(value: Ok(value: final list)) when list.isEmpty => EmptyState(
        title: l.partnerHomeTitle,
        body: l.partnerHomeBody,
      ),
      AsyncData(value: Ok(value: final list)) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(l.newRequestsTitle, style: t.h3)),
          const SizedBox(height: AppSpacing.s12),
          for (final o in list) ...[
            _RequestCard(
              title: _items(l, o, lang),
              code: l.orderCode(o.code),
              customer: o.customerName ?? '',
              slot: _slot(l, o, now),
              timer: replyLabel(l, o.respondBy, now),
              urgent: o.respondBy != null && o.respondBy!.difference(now).inMinutes < 15,
              onTap: () => openRequest(context, o.id),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
        ],
      ),
      AsyncData(value: Err()) || AsyncError() => ErrorState(
        title: l.ordersLoadError,
        body: l.shopsLoadErrorBody,
        retryLabel: l.retry,
        onRetry: () => ref.invalidate(shopRequestsProvider(widget.partnerId)),
      ),
      _ => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s8),
        child: LinearProgressIndicator(color: c.primary, backgroundColor: c.surfaceSunken),
      ),
    };
  }
}

class _RequestCard extends StatelessWidget {
  const new({
    required this.title,
    required this.code,
    required this.customer,
    required this.slot,
    required this.timer,
    required this.urgent,
    required this.onTap,
  });

  final String title;
  final String code;
  final String customer;
  final String? slot;
  final String timer;
  final bool urgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      button: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.card),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(
                        label: timer,
                        tone: urgent ? StatusTone.warning : StatusTone.info,
                        icon: AppIcons.clock,
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(title, style: t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text('$customer · $code', style: t.bodySm.copyWith(color: c.ink2)),
                      if (slot != null) Text(slot!, style: t.bodySm.copyWith(color: c.ink2)),
                    ],
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 20, color: c.ink3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One request: what, when, where (pickup address), notes, the estimate,
/// then Accept (the one maroon action) or Decline with a reason.
class RequestScreen extends ConsumerStatefulWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  bool _busy = false;

  void _done(String message) {
    final shop = ref.read(currentShopProvider);
    if (shop != null) ref.invalidate(shopRequestsProvider(shop.partnerId));
    ref.invalidate(shopOrderProvider(widget.orderId));
    AppToast.show(context, message: message, tone: AppToastTone.success);
    Navigator.of(context).maybePop();
  }

  void _failed(AppFailure f) {
    final l = context.l10n;
    // Someone else answered, or it expired meanwhile.
    final gone = f is ServerFailure || f is ForbiddenFailure;
    ref.invalidate(shopOrderProvider(widget.orderId));
    AppToast.show(context, message: gone ? l.requestGone : l.requestActionFailed, tone: AppToastTone.error);
  }

  Future<void> _accept() async {
    final l = context.l10n;
    setState(() => _busy = true);
    final r = await ref.read(shopOrdersRepositoryProvider).accept(widget.orderId);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        _done(l.requestAcceptedToast);
      case Err(:final failure):
        _failed(failure);
    }
  }

  Future<void> _decline() async {
    final l = context.l10n;
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _DeclineSheet(),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    final r = await ref.read(shopOrdersRepositoryProvider).decline(widget.orderId, reason);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        _done(l.requestDeclinedToast);
      case Err(:final failure):
        _failed(failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(partnerNowProvider)();
    final result = ref.watch(shopOrderProvider(widget.orderId));
    final order = result.value?.valueOrNull;
    final open = order?.status == OrderStatus.requested;
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));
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

    return Scaffold(
      appBar: AppBar(title: Text(order == null ? '' : l.orderCode(order.code))),
      bottomNavigationBar: !open
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.s12,
                    AppSpacing.screen,
                    AppSpacing.s12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: l.declineRequest,
                          variant: AppButtonVariant.secondary,
                          expand: true,
                          onPressed: _busy ? null : _decline,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: AppButton(
                          label: l.acceptRequest,
                          icon: AppIcons.check,
                          expand: true,
                          loading: _busy,
                          onPressed: _busy ? null : _accept,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: switch (result) {
        AsyncData(value: Ok(value: final o?)) => LayoutBuilder(
          builder: (context, box) {
            final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
            final s = orderStatusView(l, o.status);
            final ready = o.revisedReadyDate ?? o.readyDate;
            return ListView(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: open
                      ? StatusPill(label: replyLabel(l, o.respondBy, now), tone: StatusTone.info, icon: AppIcons.clock)
                      : StatusPill(label: s.label, tone: s.tone, icon: s.icon),
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(_items(l, o, lang), style: t.h2),
                if (o.customerName case final n?) fact(AppIcons.user, l.customerNamed(n)),
                if (_slot(l, o, now) case final slot?)
                  fact(o.handOver == HandOver.pickup ? AppIcons.pickup : AppIcons.shop, slot),
                if (o.pickupAddress case final a?) fact(AppIcons.pin, a),
                if (ready != null) fact(AppIcons.calendar, f.readyByDate(ready, now: now)),
                if (o.bill.expressPct > 0) fact(AppIcons.dateRevised, l.billExpress(o.bill.expressPct)),
                const SizedBox(height: AppSpacing.s16),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: l.chatWithCustomer,
                    icon: AppIcons.reply,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => openChatVia(
                      context,
                      () => ref.read(chatRepositoryProvider).openOrderChat(o.id),
                      partnerId: o.shopId,
                    ),
                  ),
                ),
                if (o.notes case final n? when n.trim().isNotEmpty) ...[
                  heading(l.customerNotesTitle),
                  Text(n, style: t.bodyLg),
                ],
                heading(l.orderItemsTitle),
                for (final line in o.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                    child: Text(orderLineText(l, line, lang), style: t.bodyLg),
                  ),
                heading(o.bill.isFinal ? l.billTitle : l.estimateTitle),
                BillSummary(bill: o.bill, showPickup: o.handOver == HandOver.pickup),
                if (o.statusNote case final r? when r.trim().isNotEmpty)
                  fact(AppIcons.info, l.declineReason(reasonText(l, r))),
              ],
            );
          },
        ),
        AsyncData(value: Ok(value: null)) => centered(EmptyState(title: l.orderLoadError, body: l.orderNotFound)),
        AsyncData(value: Err()) || AsyncError() => centered(
          ErrorState(
            title: l.orderLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopOrderProvider(widget.orderId)),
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

/// Why the shop can't take it: a listed reason or its own words. Pops with
/// the reason to send.
class _DeclineSheet extends StatefulWidget {
  const new();

  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<_DeclineSheet> {
  DeclineReason? _reason;
  bool _other = false;
  final _text = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String? get _note => _other ? (_text.text.trim().length >= 2 ? _text.text.trim() : null) : _reason?.wire;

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
        title: l.declineWhyTitle,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(
          label: l.declineRequest,
          expand: true,
          onPressed: () {
            setState(() => _tried = true);
            final note = _note;
            if (note != null) Navigator.of(context).pop(note);
          },
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.declineNote, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            for (final r in DeclineReason.values)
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
                hint: l.declineOtherHint,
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
