import 'dart:async';

import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/media_picker.dart';
import 'package:gys_partner/src/requests.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Orders past the request: waiting for items, in progress, ready.
final FutureProviderFamily<Result<List<CustomerOrder>>, String> shopActiveOrdersProvider = FutureProvider.autoDispose
    .family<Result<List<CustomerOrder>>, String>((ref, partnerId) async {
      ref.watch(notificationsProvider(NotificationAudience.shop));
      return await ref.watch(shopOrdersRepositoryProvider).active(partnerId);
    });

final FutureProviderFamily<Result<List<OrderEvent>>, String> orderEventsProvider = FutureProvider.autoDispose
    .family<Result<List<OrderEvent>>, String>((ref, id) => ref.watch(shopOrdersRepositoryProvider).events(id));

final FutureProviderFamily<Result<List<OrderPhoto>>, String> orderPhotosProvider = FutureProvider.autoDispose
    .family<Result<List<OrderPhoto>>, String>((ref, id) => ref.watch(shopOrdersRepositoryProvider).photos(id));

/// Reload everything that shows [orderId] after a change.
void refreshOrder(WidgetRef ref, String orderId) {
  ref
    ..invalidate(shopOrderProvider(orderId))
    ..invalidate(orderEventsProvider(orderId))
    ..invalidate(orderPhotosProvider(orderId));
  final shop = ref.read(currentShopProvider);
  if (shop != null) {
    ref
      ..invalidate(shopRequestsProvider(shop.partnerId))
      ..invalidate(shopActiveOrdersProvider(shop.partnerId));
  }
}

/// Home: waiting for items, in progress, ready to collect.
class ActiveOrdersSection extends ConsumerWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(partnerNowProvider)();
    final list = switch (ref.watch(shopActiveOrdersProvider(partnerId))) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <CustomerOrder>[],
    };
    if (list.isEmpty) return const SizedBox.shrink();
    Widget group(String title, Iterable<CustomerOrder> orders) {
      final items = orders.toList();
      if (items.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: t.h3)),
            const SizedBox(height: AppSpacing.s12),
            for (final o in items) ...[
              Builder(
                builder: (context) {
                  final s = orderStatusView(l, o.status);
                  final ready = o.revisedReadyDate ?? o.readyDate;
                  return OrderCard(
                    title: [for (final line in o.lines) orderLineText(l, line, lang)].join(', '),
                    shopName: '${o.customerName ?? ''} · ${l.orderCode(o.code)}',
                    statusLabel: s.label,
                    statusTone: o.approvalPending ? StatusTone.warning : s.tone,
                    readyLabel: ready == null ? '' : f.readyByDate(ready, now: now),
                    revised: o.revisedReadyDate != null,
                    stepsDone: o.status.step ?? 0,
                    stepsTotal: OrderStatus.steps,
                    progressLabel: l.stepOfTotal(o.status.step ?? 0, OrderStatus.steps),
                    onTap: () => openRequest(context, o.id),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group(l.toReceiveTitle, list.where((o) => o.status == OrderStatus.accepted)),
        group(
          l.inProgressTitle,
          list.where((o) => o.status == OrderStatus.received || o.status == OrderStatus.inProgress),
        ),
        group(l.readyToCollectTitle, list.where((o) => o.status == OrderStatus.ready)),
      ],
    );
  }
}

/// The counter: count or weigh each line, tag it, price what the shop
/// prices on seeing it, photos (including damage), then save. More than
/// 15 % over the estimate needs a reason and the customer's approval.
class ReceiveScreen extends ConsumerStatefulWidget {
  const new({required this.order, super.key});

  final CustomerOrder order;

  @override
  ConsumerState<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends ConsumerState<ReceiveScreen> {
  CustomerOrder get o => widget.order;
  late final Map<String, num> _qty = {for (final l in o.lines) l.id: l.qty};
  late final Map<String, double> _kg = {for (final l in o.lines) l.id: (l.weightG ?? 1000) / 1000};
  late final Map<String, TextEditingController> _tag = {
    for (final l in o.lines) l.id: TextEditingController(text: l.tagNo ?? ''),
  };
  late final Map<String, TextEditingController> _price = {
    for (final l in o.lines)
      if (_priced(l)) l.id: TextEditingController(text: l.unitPricePaise == null ? '' : '${l.unitPricePaise! ~/ 100}'),
  };
  final _note = TextEditingController();
  bool _busy = false;
  bool _tried = false;

  static bool _priced(OrderLine l) => l.mode == PricingMode.quoteOnly || l.mode == PricingMode.from;

  @override
  void dispose() {
    for (final c in [..._tag.values, ..._price.values, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _unit(OrderLine l) {
    if (!_priced(l)) return l.unitPricePaise;
    final v = int.tryParse(_price[l.id]!.text.trim());
    return v == null ? null : v * 100;
  }

  OrderLine _line(OrderLine l) => OrderLine(
    id: l.id,
    names: l.names,
    mode: l.mode,
    qty: _qty[l.id]!,
    weightG: l.mode == PricingMode.perKg ? (_kg[l.id]! * 1000).round() : l.weightG,
    unitPricePaise: _unit(l),
  );

  int? get _total {
    var sum = 0;
    for (final l in o.lines) {
      final a = _line(l).amountPaise;
      if (a == null) return null;
      sum += a;
    }
    return sum;
  }

  bool get _over {
    final total = _total;
    final est = o.estimatePaise;
    return total != null && est != null && total * 100 > est * 115;
  }

  Future<void> _addPhotos(OrderPhotoStage stage) async {
    final l = context.l10n;
    final picked = await ref.read(mediaPickerProvider).photos(camera: true);
    if (picked.isEmpty || !mounted) return;
    final repo = ref.read(shopOrdersRepositoryProvider);
    for (final bytes in picked) {
      final r = await repo.addPhoto(o.id, stage, bytes);
      if (r is Err && mounted) AppToast.show(context, message: l.photoAddFailed, tone: AppToastTone.error);
    }
    ref.invalidate(orderPhotosProvider(o.id));
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (_total == null || (_over && _note.text.trim().length < 2)) return;
    setState(() => _busy = true);
    final r = await ref.read(shopOrdersRepositoryProvider).receive(o.id, [
      for (final line in o.lines)
        ReceiveLine(
          id: line.id,
          qty: line.mode == PricingMode.perKg ? null : _qty[line.id],
          weightG: line.mode == PricingMode.perKg ? (_kg[line.id]! * 1000).round() : null,
          tagNo: _tag[line.id]!.text.trim(),
          unitPricePaise: _priced(line) ? _unit(line) : null,
        ),
    ], note: _over ? _note.text : null);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok(value: final outcome):
        refreshOrder(ref, o.id);
        AppToast.show(
          context,
          message: outcome == ReceiveOutcome.received ? l.receivedToast : l.approvalSentToast,
          tone: AppToastTone.success,
        );
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.requestActionFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final total = _total;
    final photos = switch (ref.watch(orderPhotosProvider(o.id))) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <OrderPhoto>[],
    };

    return Scaffold(
      appBar: AppBar(title: Text(l.receiveItems)),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s12, AppSpacing.screen, AppSpacing.s12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l.finalAmountLabel, style: t.body.copyWith(color: c.ink2)),
                    ),
                    Text(
                      total == null ? l.billSetByShop : GysFormat.rupees(total),
                      style: AppTypography.tabular(t.title),
                    ),
                  ],
                ),
                if (o.estimatePaise case final est?)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(l.estimateWas(GysFormat.rupees(est)), style: t.bodySm.copyWith(color: c.ink2)),
                  ),
                const SizedBox(height: AppSpacing.s8),
                AppButton(
                  label: l.saveAndReceive,
                  icon: AppIcons.check,
                  expand: true,
                  loading: _busy,
                  onPressed: _busy ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
            children: [
              Text(l.receiveIntro, style: t.body.copyWith(color: c.ink2)),
              for (final line in o.lines)
                Container(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.border)),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(line.nameFor(lang), style: t.title),
                      const SizedBox(height: AppSpacing.s8),
                      if (line.mode == PricingMode.perKg)
                        KgInput(
                          value: _kg[line.id]!,
                          max: 100,
                          step: 0.1,
                          min: 0.1,
                          label: l.actualWeight,
                          decreaseLabel: l.removeOne,
                          increaseLabel: l.addOne,
                          unitLabel: l.kgUnit,
                          onChanged: (v) => setState(() => _kg[line.id] = v),
                        )
                      else
                        Row(
                          children: [
                            Expanded(child: Text(l.piecesLabel, style: t.body)),
                            QuantityStepper(
                              value: _qty[line.id]!.round(),
                              min: 1,
                              max: 100,
                              label: line.nameFor(lang),
                              decreaseLabel: l.removeOne,
                              increaseLabel: l.addOne,
                              onChanged: (v) => setState(() => _qty[line.id] = v),
                            ),
                          ],
                        ),
                      if (_priced(line)) ...[
                        const SizedBox(height: AppSpacing.s12),
                        AppTextField(
                          label: l.priceEachLabel,
                          controller: _price[line.id],
                          prefixText: '₹ ',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          error: _tried && _unit(line) == null ? l.priceMissing : null,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.s12),
                      AppTextField(
                        label: l.tagNoLabel,
                        controller: _tag[line.id],
                        maxLength: 20,
                        inputFormatters: [LengthLimitingTextInputFormatter(20)],
                      ),
                    ],
                  ),
                ),
              if (_over) ...[
                const SizedBox(height: AppSpacing.s16),
                AppOfferBanner(icon: AppIcons.alert, title: l.overEstimateWarning, tone: BannerTone.warning),
                const SizedBox(height: AppSpacing.s12),
                AppTextField(
                  label: l.overReasonLabel,
                  hint: l.overReasonHint,
                  controller: _note,
                  maxLength: 300,
                  maxLines: 2,
                  error: _tried && _note.text.trim().length < 2 ? l.reasonRequiredError : null,
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: AppSpacing.section),
              Semantics(header: true, child: Text(l.itemPhotos, style: t.h3)),
              const SizedBox(height: AppSpacing.s8),
              Text(l.photosNote, style: t.bodySm.copyWith(color: c.ink2)),
              if (photos.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(l.photosCount(photos.length), style: t.body),
              ],
              const SizedBox(height: AppSpacing.s12),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  AppButton(
                    label: l.itemPhotos,
                    icon: AppIcons.camera,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => unawaited(_addPhotos(OrderPhotoStage.received)),
                  ),
                  AppButton(
                    label: l.damagePhoto,
                    icon: AppIcons.alert,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => unawaited(_addPhotos(OrderPhotoStage.damage)),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Picks a later ready date and a reason the customer reads.
Future<void> showReviseDateSheet(BuildContext context, WidgetRef ref, CustomerOrder o) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _ReviseSheet(order: o),
);

class _ReviseSheet extends ConsumerStatefulWidget {
  const new({required this.order});

  final CustomerOrder order;

  @override
  ConsumerState<_ReviseSheet> createState() => _ReviseSheetState();
}

class _ReviseSheetState extends ConsumerState<_ReviseSheet> {
  late DateTime _date = (widget.order.revisedReadyDate ?? widget.order.readyDate ?? DateTime.now()).add(
    const Duration(days: 1),
  );
  final _reason = TextEditingController();
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (_reason.text.trim().length < 2) return;
    setState(() => _busy = true);
    final r = await ref.read(shopOrdersRepositoryProvider).reviseReadyDate(widget.order.id, _date, _reason.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Ok) {
      refreshOrder(ref, widget.order.id);
      Navigator.of(context).pop();
      AppToast.show(context, message: l.revisedToast, tone: AppToastTone.success);
    } else {
      AppToast.show(context, message: l.requestActionFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final now = ref.watch(partnerNowProvider)();
    final today = istDay(now);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: l.newReadyDateTitle,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(label: l.saveNewDate, expand: true, loading: _busy, onPressed: _busy ? null : _save),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ReadyDateBadge(label: GysFormat(l).readyByDate(_date, now: now)),
                ),
                AppButton(
                  label: l.changeDate,
                  icon: AppIcons.calendar,
                  variant: AppButtonVariant.ghost,
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: today,
                      lastDate: today.add(const Duration(days: 90)),
                      initialDate: _date.isBefore(today) ? today : _date,
                    );
                    if (picked != null) setState(() => _date = DateTime.utc(picked.year, picked.month, picked.day));
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            AppTextField(
              label: l.reviseReasonLabel,
              hint: l.reviseReasonHint,
              controller: _reason,
              maxLength: 300,
              maxLines: 2,
              error: _tried && _reason.text.trim().length < 2 ? l.reasonRequiredError : null,
              onChanged: (_) => setState(() {}),
            ),
            Text(l.reviseNote, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}

/// The last staff status change, if the owner can still undo it.
OrderEvent? undoableChange(List<OrderEvent> events, CustomerOrder o, DateTime now) {
  final last = events.where((e) => e.kind == 'status').lastOrNull;
  if (last == null || last.actorRole != 'shop' || last.toStatus != o.status || last.fromStatus == null) return null;
  return now.difference(last.createdAt) <= const Duration(minutes: 30) ? last : null;
}

Future<void> showUndoSheet(BuildContext context, WidgetRef ref, CustomerOrder o, OrderEvent last) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _UndoSheet(order: o, last: last),
    );

class _UndoSheet extends ConsumerStatefulWidget {
  const new({required this.order, required this.last});

  final CustomerOrder order;
  final OrderEvent last;

  @override
  ConsumerState<_UndoSheet> createState() => _UndoSheetState();
}

class _UndoSheetState extends ConsumerState<_UndoSheet> {
  final _reason = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: l.undoTitle,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(
          label: l.undoLastChange,
          expand: true,
          onPressed: () async {
            setState(() => _tried = true);
            if (_reason.text.trim().length < 2) return;
            final r = await ref.read(shopOrdersRepositoryProvider).undoLastChange(widget.order.id, _reason.text);
            if (!context.mounted) return;
            refreshOrder(ref, widget.order.id);
            Navigator.of(context).pop();
            AppToast.show(
              context,
              message: r is Ok ? l.undoneToast : l.requestActionFailed,
              tone: r is Ok ? AppToastTone.success : AppToastTone.error,
            );
          },
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.undoBody(orderStatusView(l, widget.last.fromStatus!).label), style: t.body.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s12),
            AppTextField(
              label: l.undoReasonLabel,
              controller: _reason,
              maxLength: 300,
              error: _tried && _reason.text.trim().length < 2 ? l.reasonRequiredError : null,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}

/// What happened, oldest first, with who did it (EMP ID).
class OrderHistory extends ConsumerWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final now = ref.watch(partnerNowProvider)();
    final events = switch (ref.watch(orderEventsProvider(orderId))) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <OrderEvent>[],
    };
    String what(OrderEvent e) => switch (e.kind) {
      'created' => l.eventCreated,
      'date_revised' => l.eventDateRevised(e.note ?? ''),
      'amount' => l.eventAmount,
      'revert' => l.eventRevert(e.note ?? ''),
      _ => e.toStatus == null ? l.statusUpdated : orderStatusView(l, e.toStatus!).label,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in events)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    f.dayTime(e.createdAt, now: now),
                    style: t.bodySm.copyWith(color: c.ink2),
                  ),
                ),
                Expanded(
                  child: Text(e.employeeCode == null ? what(e) : l.eventBy(what(e), e.employeeCode!), style: t.body),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The items leave the shop: the amount collected (the bill's total to
/// start with) and cash / UPI / other.
Future<void> showHandOverSheet(BuildContext context, WidgetRef ref, CustomerOrder o) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _HandOverSheet(order: o),
);

class _HandOverSheet extends ConsumerStatefulWidget {
  const new({required this.order});

  final CustomerOrder order;

  @override
  ConsumerState<_HandOverSheet> createState() => _HandOverSheetState();
}

class _HandOverSheetState extends ConsumerState<_HandOverSheet> {
  late final _amount = TextEditingController(text: _rupees(widget.order.bill.totalPaise));
  PaymentMode _mode = PaymentMode.cash;
  bool _tried = false;
  bool _busy = false;

  static String _rupees(int? paise) {
    if (paise == null) return '';
    return paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);
  }

  /// "246" or "246.50" → paise; null when not a valid amount.
  int? get _paise {
    final v = double.tryParse(_amount.text.trim());
    if (v == null || v < 0 || v > 1000000) return null;
    return (v * 100).round();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final paise = _paise;
    if (paise == null) return;
    setState(() => _busy = true);
    final r = await ref.read(shopOrdersRepositoryProvider).handOver(widget.order.id, paise, _mode);
    if (!mounted) return;
    setState(() => _busy = false);
    refreshOrder(ref, widget.order.id);
    Navigator.of(context).pop();
    AppToast.show(
      context,
      message: r is Ok ? l.handedOverToast : l.requestActionFailed,
      tone: r is Ok ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final bill = widget.order.bill.totalPaise;
    final paise = _paise;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheet(
        title: l.handOverSheetTitle,
        closeLabel: l.cancel,
        scrollable: true,
        action: AppButton(label: l.handOverSave, expand: true, loading: _busy, onPressed: _busy ? null : _save),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: l.amountCollected,
              controller: _amount,
              prefixText: '₹ ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
                LengthLimitingTextInputFormatter(9),
              ],
              error: _tried && paise == null ? l.amountError : null,
              helper: bill != null && paise != null && paise != bill ? l.amountDiffers(GysFormat.rupees(bill)) : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text(l.paidBy, style: t.label),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final m in PaymentMode.values)
                  AppChip(
                    label: paymentModeText(l, m),
                    selected: _mode == m,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(l.handOverNote, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}
