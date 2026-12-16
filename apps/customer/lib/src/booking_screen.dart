import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/addresses_screen.dart';
import 'package:gys_customer/src/discovery.dart';
import 'package:gys_customer/src/orders_screen.dart';
import 'package:gys_customer/src/shop_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Book a quick job (Flow B): what needs doing, drop off or pickup, when,
/// the ready date and the estimate, then send the request (spec §6).
class BookingScreen extends ConsumerStatefulWidget {
  const new({required this.shop, super.key});

  final ShopProfile shop;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  ShopProfile get shop => widget.shop;

  /// Kinds of work the shop takes in the app, in price-list order.
  late final List<int> _categories = shop.bookable.map((s) => s.categoryId).toSet().toList();
  late int _category = _categories.first;

  /// Pieces per service; per-kg services in [_kg] instead.
  final _qty = <String, int>{};
  final _kg = <String, double>{};

  HandOver _handOver = HandOver.dropoff;
  final _address = TextEditingController();
  final _notes = TextEditingController();

  late List<BookingDay> _days;
  int _day = 0;
  TimeWindow? _window;

  /// The shop's earliest ready date for these items and this day.
  DateTime? _earliest;
  bool _fullyBooked = false;

  /// A later date the customer chose; null = the earliest.
  DateTime? _ready;
  int _readyCall = 0;
  Timer? _debounce;

  /// Express: an earlier date for the shop's surcharge, only if chosen.
  bool _express = false;
  DateTime? _expressDate;

  /// The saved address picked for pickup; null = typing a new one.
  String? _addressId;
  bool _saveAddress = false;
  AddressKind _saveKind = AddressKind.home;
  final _addressName = TextEditingController();

  /// The exact pickup spot (from a saved address or "Use my current location").
  double? _lat;
  double? _lng;

  bool _sending = false;
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    _days = bookingDays(shop, ref.read(nowProvider)());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _address.dispose();
    _addressName.dispose();
    _notes.dispose();
    super.dispose();
  }

  List<ServiceLine> get _services => [
    for (final s in shop.bookable)
      if (s.categoryId == _category) s,
  ];

  List<BookingLine> get _lines => [
    for (final s in _services)
      if (_kg[s.id] case final kg?)
        BookingLine(service: s, weightG: (kg * 1000).round())
      else if ((_qty[s.id] ?? 0) > 0)
        BookingLine(service: s, qty: _qty[s.id]!),
  ];

  bool get _addressOk => _address.text.trim().length >= 5;

  bool get _savingNewAddress => _handOver == HandOver.pickup && _addressId == null && _saveAddress;

  bool get _addressNameOk => _saveKind != AddressKind.other || _addressName.text.trim().isNotEmpty;

  /// The day the items reach the shop.
  DateTime? get _arrival => _window == null ? null : istDay(_window!.start);

  /// Express can be chosen: the shop offers it for every picked item, and
  /// there is a date before the earliest normal one.
  bool get _expressOffered {
    final lines = _lines;
    final earliest = _earliest;
    final arrival = _arrival;
    return shop.express &&
        lines.isNotEmpty &&
        lines.every((l) => l.service.expressAllowed) &&
        earliest != null &&
        arrival != null &&
        earliest.isAfter(arrival);
  }

  bool get _expressOn => _express && _expressOffered;

  /// The express date: chosen, or the day after the items arrive (never on
  /// or after the earliest normal date).
  DateTime? get _expressReady {
    final arrival = _arrival;
    final earliest = _earliest;
    if (arrival == null || earliest == null) return null;
    final chosen = _expressDate;
    if (chosen != null && !chosen.isBefore(arrival) && chosen.isBefore(earliest)) return chosen;
    final next = arrival.add(const Duration(days: 1));
    return next.isBefore(earliest) ? next : arrival;
  }

  void _changed() {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => unawaited(_refreshEarliest()));
  }

  /// Asks the server for the earliest ready date of every line on the
  /// chosen day; keeps the latest. Ignores answers that arrive late.
  Future<void> _refreshEarliest() async {
    final lines = _lines;
    final window = _window;
    final call = ++_readyCall;
    if (lines.isEmpty || window == null) {
      setState(() {
        _earliest = null;
        _fullyBooked = false;
      });
      return;
    }
    final repo = ref.read(bookingRepositoryProvider);
    final from = istDay(window.start);
    final results = await Future.wait([
      for (final l in lines)
        repo.earliestReady(l.service.id, from, qty: l.service.mode == PricingMode.perKg ? 1 : l.qty),
    ]);
    if (!mounted || call != _readyCall) return;
    DateTime? latest;
    var full = false;
    var failed = false;
    for (final r in results) {
      switch (r) {
        case Ok(value: final d?):
          if (latest == null || d.isAfter(latest)) latest = d;
        case Ok(value: null):
          full = true;
        case Err():
          failed = true;
      }
    }
    setState(() {
      _fullyBooked = full;
      // On a network error the server still works out the date on sending.
      _earliest = full || failed ? null : latest;
      final r = _ready;
      if (r != null && (latest == null || r.isBefore(latest))) _ready = null;
    });
  }

  Future<void> _pickExpressDate() async {
    final arrival = _arrival;
    final earliest = _earliest;
    if (arrival == null || earliest == null) return;
    final picked = await showDatePicker(
      context: context,
      firstDate: arrival,
      lastDate: earliest.subtract(const Duration(days: 1)),
      initialDate: _expressReady ?? arrival,
    );
    if (picked == null || !mounted) return;
    setState(() => _expressDate = DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _pickDate() async {
    final earliest = _earliest;
    if (earliest == null) return;
    final picked = await showDatePicker(
      context: context,
      firstDate: earliest,
      lastDate: earliest.add(const Duration(days: 60)),
      initialDate: _ready ?? earliest,
    );
    if (picked == null || !mounted) return;
    final d = DateTime.utc(picked.year, picked.month, picked.day);
    setState(() => _ready = d == earliest ? null : d);
  }

  Future<void> _send() async {
    final l = context.l10n;
    final lines = _lines;
    final window = _window;
    if (lines.isEmpty ||
        window == null ||
        (_handOver == HandOver.pickup && !_addressOk) ||
        (_savingNewAddress && !_addressNameOk)) {
      setState(() => _showErrors = true);
      AppToast.show(context, message: l.fixToSend, tone: AppToastTone.error);
      return;
    }
    setState(() => _sending = true);
    final result = await ref
        .read(bookingRepositoryProvider)
        .request(
          BookingRequest(
            shopId: shop.id,
            lines: lines,
            handOver: _handOver,
            window: window,
            readyDate: _expressOn ? _expressReady : _ready,
            express: _expressOn,
            notes: _notes.text,
            pickupAddress: _handOver == HandOver.pickup ? _address.text : null,
            pickupLat: _handOver == HandOver.pickup ? _lat : null,
            pickupLng: _handOver == HandOver.pickup ? _lng : null,
          ),
        );
    // Keep a new pickup address if asked; the request is what matters, so a
    // failed save only says so.
    if (result is Ok && _savingNewAddress) {
      final saved = await ref
          .read(addressRepositoryProvider)
          .add(kind: _saveKind, address: _address.text, name: _addressName.text, lat: _lat, lng: _lng);
      ref.invalidate(savedAddressesProvider);
      if (saved is Err && mounted) {
        AppToast.show(context, message: l.addressSaveFailed, tone: AppToastTone.error);
      }
    }
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok(value: final id):
        // An earlier "check the highlighted parts" must not cover the next
        // screen (an address-save failure toast is shown after this).
        if (!_savingNewAddress) ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ref.invalidate(myOrdersProvider);
        Navigator.of(context)
            .pushReplacement(MaterialPageRoute<void>(builder: (_) => OrderScreen(orderId: id, justSent: true)));
      case Err(failure: final f):
        final message = switch (f) {
          BookingRefused(problem: BookingProblem.shopUnavailable) => l.bookShopUnavailable,
          BookingRefused(problem: BookingProblem.serviceUnavailable) => l.bookServiceUnavailable,
          BookingRefused(problem: BookingProblem.readyDateMoved) => l.bookReadyMoved,
          BookingRefused(problem: BookingProblem.timePassed) => l.bookTimePassed,
          BookingRefused(problem: BookingProblem.fullyBooked) => l.bookFullyBooked,
          BookingRefused(problem: BookingProblem.noPickup) => l.bookNoPickup,
          BookingRefused(problem: BookingProblem.noExpress) => l.bookNoExpress,
          _ => l.bookFailed,
        };
        AppToast.show(context, message: message, tone: AppToastTone.error);
        switch (f) {
          case BookingRefused(problem: BookingProblem.readyDateMoved):
            setState(() => _ready = null);
            unawaited(_refreshEarliest());
          case BookingRefused(problem: BookingProblem.timePassed):
            setState(() {
              _days = bookingDays(shop, ref.read(nowProvider)());
              _day = 0;
              _window = null;
            });
          case BookingRefused(problem: BookingProblem.shopUnavailable || BookingProblem.serviceUnavailable):
            ref.invalidate(shopProfileProvider(shop.id));
          default:
            break;
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = GysFormat(l);
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(nowProvider)();
    final cats = switch (ref.watch(categoriesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <CategoryItem>[],
    };
    String catName(int id) => cats.where((x) => x.id == id).firstOrNull?.nameFor(lang) ?? '';

    final lines = _lines;
    final pickupFee = _handOver == HandOver.pickup ? shop.pickupFeePaise ?? 0 : 0;
    final bill = Bill.estimate(
      lines,
      discountPct: shop.appDiscountPct,
      pickupFeePaise: pickupFee,
      expressPct: _expressOn ? shop.expressSurchargePct ?? 0 : 0,
    );
    final saved = switch (ref.watch(savedAddressesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <SavedAddress>[],
    };
    final day = _days.isEmpty ? null : _days[_day.clamp(0, _days.length - 1)];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section, bottom: AppSpacing.s12),
      child: Semantics(header: true, child: Text(text, style: t.h3)),
    );
    Widget error(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: AppFieldError(text),
    );

    final readyDate = _ready ?? _earliest;

    return Scaffold(
      appBar: AppBar(title: Text(l.newRequestTitle)),
      bottomNavigationBar: _SendBar(
        totalLabel: lines.isEmpty ? null : l.billTotal,
        total: lines.isEmpty ? null : (bill.totalPaise == null ? l.billSetByShop : GysFormat.rupees(bill.totalPaise!)),
        sendLabel: l.sendRequest,
        sending: _sending,
        onSend: _sending ? null : _send,
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
            children: [
              Text(shop.name, style: t.h2),
              Text('${shop.areaFor(lang)}, ${shop.cityFor(lang)}', style: t.body.copyWith(color: c.ink2)),

              // ------------------------------------------------------ items
              heading(l.whatNeedsDoing),
              if (_categories.length > 1) ...[
                Text(l.oneKindNote, style: t.bodySm.copyWith(color: c.ink2)),
                const SizedBox(height: AppSpacing.s8),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final id in _categories)
                      AppChip(
                        label: catName(id),
                        selected: id == _category,
                        onSelected: (_) {
                          if (id == _category) return;
                          _category = id;
                          _qty.clear();
                          _kg.clear();
                          _changed();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
              ],
              for (final s in _services)
                _ServiceRow(
                  service: s,
                  name: s.nameFor(lang),
                  price: servicePrice(l, s),
                  qty: _qty[s.id] ?? 0,
                  kg: _kg[s.id],
                  onQty: (v) {
                    _qty[s.id] = v;
                    _changed();
                  },
                  onKg: (v) {
                    if (v == null) {
                      _kg.remove(s.id);
                    } else {
                      _kg[s.id] = v;
                    }
                    _changed();
                  },
                ),
              if (_showErrors && lines.isEmpty) error(l.addItemsError),

              // ------------------------------------------------------ hand-over
              if (shop.pickup) ...[
                heading(l.handOverTitle),
                _ChoiceTile(
                  icon: AppIcons.shop,
                  title: l.dropOffOption,
                  detail: shop.address,
                  selected: _handOver == HandOver.dropoff,
                  onTap: () => setState(() => _handOver = HandOver.dropoff),
                ),
                const SizedBox(height: AppSpacing.s8),
                _ChoiceTile(
                  icon: AppIcons.pickup,
                  title: l.pickupOption,
                  detail: switch ((shop.pickupFeePaise ?? 0, shop.pickupRadiusKm)) {
                    (0, final km?) => l.freeWithinKm(km),
                    (0, null) => l.pickupFree,
                    (final fee, final km?) => l.feeWithinKm(l.pickupFeeLabel(GysFormat.rupees(fee)), km),
                    (final fee, null) => l.pickupFeeLabel(GysFormat.rupees(fee)),
                  },
                  selected: _handOver == HandOver.pickup,
                  onTap: () => setState(() => _handOver = HandOver.pickup),
                ),
                if (_handOver == HandOver.pickup) ...[
                  const SizedBox(height: AppSpacing.s16),
                  if (saved.isNotEmpty) ...[
                    Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      children: [
                        for (final a in saved)
                          AppChip(
                            label: addressTitle(l, a),
                            icon: a.kind == AddressKind.home ? AppIcons.home : AppIcons.pin,
                            selected: _addressId == a.id,
                            onSelected: (_) => setState(() {
                              _addressId = a.id;
                              _address.text = a.address;
                              _lat = a.lat;
                              _lng = a.lng;
                            }),
                          ),
                        AppChip(
                          label: l.newAddress,
                          icon: AppIcons.plus,
                          selected: _addressId == null,
                          onSelected: (_) => setState(() {
                            if (_addressId != null) {
                              _address.clear();
                              _lat = null;
                              _lng = null;
                            }
                            _addressId = null;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                  ],
                  AppTextField(
                    label: l.pickupAddressLabel,
                    hint: l.pickupAddressHint,
                    helper: l.pickupAddressHelper,
                    controller: _address,
                    maxLength: 300,
                    maxLines: 3,
                    keyboardType: TextInputType.streetAddress,
                    error: _showErrors && !_addressOk ? l.pickupAddressError : null,
                    // Editing a saved address makes it a one-off for this order.
                    onChanged: (_) => setState(() => _addressId = null),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  SpotPicker(
                    lat: _lat,
                    lng: _lng,
                    onChanged: (lat, lng) => setState(() {
                      _lat = lat;
                      _lng = lng;
                    }),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  if (_addressId == null && saved.length < maxSavedAddresses) ...[
                    SettingsGroup(
                      children: [
                        SettingsTile.toggle(
                          icon: AppIcons.heart,
                          title: l.saveThisAddress,
                          switchValue: _saveAddress,
                          onSwitch: (v) => setState(() => _saveAddress = v),
                        ),
                      ],
                    ),
                    if (_saveAddress) ...[
                      const SizedBox(height: AppSpacing.s12),
                      AddressKindChips(value: _saveKind, onChanged: (k) => setState(() => _saveKind = k)),
                      if (_saveKind == AddressKind.other) ...[
                        const SizedBox(height: AppSpacing.s12),
                        AppTextField(
                          label: l.addressNameLabel,
                          hint: l.addressNameHint,
                          controller: _addressName,
                          maxLength: 30,
                          error: _showErrors && !_addressNameOk ? l.addressNameError : null,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ],
                  ],
                ],
              ],

              // ------------------------------------------------------ when
              heading(_handOver == HandOver.pickup ? l.whenPickup : l.whenDropOff),
              if (day == null)
                Text(l.noOpenTimes, style: t.body.copyWith(color: c.ink2))
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      for (var i = 0; i < _days.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.s8),
                        AppChip(
                          label: f.date(_days[i].date, now: now),
                          selected: i == _day,
                          onSelected: (_) {
                            if (i == _day) return;
                            _day = i;
                            _window = null;
                            _changed();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final w in day.windows)
                      AppChip(
                        label: l.timeWindow(f.time(w.start), f.time(w.end)),
                        selected: w == _window,
                        onSelected: (_) {
                          _window = w;
                          _changed();
                        },
                      ),
                  ],
                ),
                if (_showErrors && _window == null) error(l.chooseTimeError),
              ],

              // ------------------------------------------------------ ready date
              heading(l.readyTitle),
              if (_fullyBooked)
                Text(l.bookFullyBooked, style: t.body.copyWith(color: c.ink2))
              else if (lines.isEmpty || _window == null)
                Text(l.readyPickItems, style: t.body.copyWith(color: c.ink2))
              else if (readyDate == null)
                const LinearProgressIndicator()
              else if (_expressOn) ...[
                Row(
                  children: [
                    Expanded(
                      child: ReadyDateBadge(label: f.readyByDate(_expressReady!, now: now)),
                    ),
                    AppButton(
                      label: l.changeDate,
                      icon: AppIcons.calendar,
                      variant: AppButtonVariant.ghost,
                      onPressed: _pickExpressDate,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(l.expressNote, style: t.bodySm.copyWith(color: c.ink2)),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: ReadyDateBadge(label: f.readyByDate(readyDate, now: now)),
                    ),
                    AppButton(
                      label: l.changeDate,
                      icon: AppIcons.calendar,
                      variant: AppButtonVariant.ghost,
                      onPressed: _pickDate,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  _ready == null ? l.readyEarliestNote : l.readyLaterNote(f.date(_earliest!, now: now)),
                  style: t.bodySm.copyWith(color: c.ink2),
                ),
              ],

              if (_expressOffered) ...[
                const SizedBox(height: AppSpacing.s12),
                SettingsGroup(
                  children: [
                    SettingsTile.toggle(
                      icon: AppIcons.dateRevised,
                      title: l.expressOption,
                      subtitle: l.expressDetail(shop.expressSurchargePct ?? 0),
                      switchValue: _express,
                      onSwitch: (v) => setState(() => _express = v),
                    ),
                  ],
                ),
              ],

              // ------------------------------------------------------ notes
              const SizedBox(height: AppSpacing.section),
              AppTextField(label: l.notesLabel, hint: l.notesHint, controller: _notes, maxLength: 1000, maxLines: 3),

              // ------------------------------------------------------ estimate
              heading(l.estimateTitle),
              BillSummary(bill: bill, showPickup: _handOver == HandOver.pickup),
            ],
          );
        },
      ),
    );
  }
}

/// A service with its price, and a count (− 2 +) or, for per-kg, an
/// approximate weight.
class _ServiceRow extends StatelessWidget {
  const new({
    required this.service,
    required this.name,
    required this.price,
    required this.qty,
    required this.kg,
    required this.onQty,
    required this.onKg,
  });

  final ServiceLine service;
  final String name;
  final String price;
  final int qty;
  final double? kg;
  final ValueChanged<int> onQty;
  final ValueChanged<double?> onKg;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final perKg = service.mode == PricingMode.perKg;
    final weight = kg;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: t.title),
                    Text(price, style: t.body.copyWith(color: c.ink2)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              if (!perKg)
                QuantityStepper(
                  value: qty,
                  max: 20,
                  label: name,
                  decreaseLabel: l.removeOne,
                  increaseLabel: l.addOne,
                  onChanged: onQty,
                )
              else if (weight == null)
                AppButton(
                  label: l.addToRequest,
                  icon: AppIcons.plus,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => onKg(2),
                )
              else
                AppIconButton(icon: AppIcons.delete, tooltip: l.removeFromRequest(name), onPressed: () => onKg(null)),
            ],
          ),
          if (perKg && weight != null) ...[
            const SizedBox(height: AppSpacing.s8),
            KgInput(
              value: weight,
              max: 20,
              label: l.approxWeight,
              decreaseLabel: l.removeOne,
              increaseLabel: l.addOne,
              unitLabel: l.kgUnit,
              helper: l.weighedAtShop,
              onChanged: onKg,
            ),
          ],
        ],
      ),
    );
  }
}

/// One of two choices (drop off / pickup): a radio row with a detail line.
class _ChoiceTile extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Row(
              children: [
                Icon(icon, size: 24, color: selected ? c.primary : c.ink2),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.title),
                      Text(detail, style: t.bodySm.copyWith(color: c.ink2)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Icon(
                  selected ? AppIcons.checkCircle : AppIcons.radioOff,
                  size: 24,
                  color: selected ? c.primary : c.ink3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Total and the one primary action, pinned above the keyboard / nav bar.
class _SendBar extends StatelessWidget {
  const new({
    required this.totalLabel,
    required this.total,
    required this.sendLabel,
    required this.sending,
    required this.onSend,
  });

  final String? totalLabel;
  final String? total;
  final String sendLabel;
  final bool sending;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s12, AppSpacing.screen, AppSpacing.s12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (totalLabel != null && total != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(totalLabel!, style: t.body.copyWith(color: c.ink2)),
                          ),
                          Text(total!, style: AppTypography.tabular(t.title)),
                        ],
                      ),
                    ),
                  AppButton(label: sendLabel, icon: AppIcons.send, expand: true, loading: sending, onPressed: onSend),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
