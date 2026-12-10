import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/src/app_failure.dart';
import 'package:gys_core/src/price_list.dart' show PricingModeDb;
import 'package:gys_core/src/result.dart';
import 'package:gys_core/src/shop_page.dart';
import 'package:gys_core/src/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _ist = Duration(hours: 5, minutes: 30);

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? _date(Object? v) {
  if (v is! String) return null;
  final p = v.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

DateTime? _instant(Object? v) => v is String ? DateTime.parse(v) : null;

/// The IST calendar day of [instant], as a UTC-flagged date.
DateTime istDay(DateTime instant) {
  final t = instant.toUtc().add(_ist);
  return DateTime.utc(t.year, t.month, t.day);
}

/// How the items reach the shop (`public.order_mode`, quick jobs).
enum HandOver {
  dropoff('dropoff'),
  pickup('pickup');

  new(this.wire);

  final String wire;
}

/// One line of a quick-job request: [qty] pieces, or [weightG] grams for a
/// per-kg service (the customer's estimate; the shop weighs on receipt).
@immutable
class BookingLine {
  const new({required this.service, this.qty = 1, this.weightG});

  final ServiceLine service;
  final int qty;
  final int? weightG;

  /// Null when the shop prices it on seeing the items.
  int? get estimatePaise {
    final p = service.pricePaise;
    if (p == null || service.mode == PricingMode.quoteOnly) return null;
    // Same rounding as the server: numeric → bigint rounds half away from 0.
    if (service.mode == PricingMode.perKg) return (p * (weightG ?? 1000) + 500) ~/ 1000;
    return p * qty;
  }

  Map<String, Object> toJson() => {
    'service_id': service.id,
    if (service.mode == PricingMode.perKg) 'weight_g': weightG ?? 1000 else 'qty': qty,
  };
}

/// What to pay the shop: items, less the app discount, plus the pickup fee.
/// Mirrors `private.bill_of()` so the estimate the customer sees is the
/// bill the shop sees.
@immutable
class Bill {
  const new({
    required this.itemsPaise,
    required this.discountPct,
    this.pickupFeePaise = 0,
    this.expressPct = 0,
    this.isFinal = false,
  });

  /// [expressPct] only when the customer chose express; [pickupFeePaise]
  /// only when they chose pickup.
  factory estimate(List<BookingLine> lines, {required int discountPct, int pickupFeePaise = 0, int expressPct = 0}) {
    int? sum = 0;
    for (final l in lines) {
      final e = l.estimatePaise;
      if (e == null) {
        sum = null;
        break;
      }
      sum = sum! + e;
    }
    return Bill(itemsPaise: sum, discountPct: discountPct, pickupFeePaise: pickupFeePaise, expressPct: expressPct);
  }

  /// Null when some item is priced by the shop on receipt.
  final int? itemsPaise;
  final int discountPct;
  final int pickupFeePaise;

  /// Express surcharge %, 0 when not express.
  final int expressPct;

  /// The shop's final amount (after counting / weighing), not the estimate.
  final bool isFinal;

  // Same rounding as Postgres round(): half away from zero (all amounts >= 0).
  static int _pct(int amount, int pct) => (amount * pct + 50) ~/ 100;

  int? get expressPaise {
    final items = itemsPaise;
    return items == null ? null : _pct(items, expressPct);
  }

  /// The app discount applies to the work (items + express), never to pickup.
  int? get discountPaise {
    final items = itemsPaise;
    return items == null ? null : _pct(items + expressPaise!, discountPct);
  }

  int? get totalPaise {
    final items = itemsPaise;
    return items == null ? null : items + expressPaise! - discountPaise! + pickupFeePaise;
  }
}

/// A time the customer drops off, or the shop comes to pick up.
@immutable
class TimeWindow {
  const new(this.start, this.end);

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) => other is TimeWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// One day the shop is open, with its hour-long windows.
@immutable
class BookingDay {
  const new(this.date, this.windows);

  /// IST calendar date.
  final DateTime date;
  final List<TimeWindow> windows;
}

/// Hour-long windows inside the shop's opening hours, on the next [days]
/// days it is open (leave skipped). The first window starts at least
/// [lead] from [now], so the shop has its reply hour first. A last window
/// shorter than an hour is kept if it has 30 minutes.
List<BookingDay> bookingDays(ShopProfile shop, DateTime now, {int days = 7, Duration lead = const Duration(hours: 1)}) {
  final earliest = now.toUtc().add(lead);
  final today = istDay(now);
  bool onLeave(DateTime d) => shop.holidays.any((h) => !d.isBefore(h.from) && !d.isAfter(h.to));
  final out = <BookingDay>[];
  for (var i = 0; i < 21 && out.length < days; i++) {
    final d = today.add(Duration(days: i));
    if (onLeave(d)) continue;
    final ranges = shop.hours.where((h) => h.weekday == d.weekday).toList()
      ..sort((a, b) => a.opensMinute.compareTo(b.opensMinute));
    final windows = <TimeWindow>[];
    for (final r in ranges) {
      for (var m = r.opensMinute; r.closesMinute - m >= 30; m += 60) {
        final start = d.add(Duration(minutes: m)).subtract(_ist);
        final end = d.add(Duration(minutes: m + 60 < r.closesMinute ? m + 60 : r.closesMinute)).subtract(_ist);
        if (!start.isBefore(earliest)) windows.add(TimeWindow(start, end));
      }
    }
    if (windows.isNotEmpty) out.add(BookingDay(d, windows));
  }
  return out;
}

/// What the customer sends.
@immutable
class BookingRequest {
  const new({
    required this.shopId,
    required this.lines,
    required this.handOver,
    required this.window,
    this.readyDate,
    this.notes,
    this.pickupAddress,
    this.express = false,
  });

  final String shopId;

  /// An earlier ready date for the shop's surcharge; [readyDate] is then set.
  final bool express;
  final List<BookingLine> lines;
  final HandOver handOver;
  final TimeWindow window;

  /// Null: the earliest date the shop can do (worked out by the server).
  final DateTime? readyDate;
  final String? notes;
  final String? pickupAddress;
}

/// `public.order_status`, the values a quick job can take (others read as
/// [other]).
enum OrderStatus {
  requested('requested'),
  accepted('accepted'),
  declined('declined'),
  expired('expired'),
  received('received'),
  inProgress('in_progress'),
  ready('ready'),
  delivered('delivered'),
  completed('completed'),
  noShow('no_show'),
  cancelledByCustomer('cancelled_by_customer'),
  cancelledByPartner('cancelled_by_partner'),
  disputed('disputed'),
  resolved('resolved'),
  other('other');

  new(this.wire);

  final String wire;

  static OrderStatus parse(Object? v) => values.firstWhere((s) => s.wire == v, orElse: () => other);

  /// Still going: shown under "Active".
  bool get isActive => switch (this) {
    requested || accepted || received || inProgress || ready || delivered || disputed => true,
    _ => false,
  };

  /// Quick-job progress: requested → accepted → received → in progress →
  /// ready → collected. Null for an order that stopped.
  int? get step => switch (this) {
    requested => 1,
    accepted => 2,
    received => 3,
    inProgress => 4,
    ready => 5,
    delivered || completed || disputed || resolved => 6,
    _ => null,
  };

  static const steps = 6;
}

@immutable
class OrderLine {
  const new({required this.names, required this.mode, required this.qty, this.weightG, this.unitPricePaise});

  /// The job's name per language (English only for a shop's own name).
  final Map<String, String> names;
  final PricingMode mode;
  final num qty;
  final int? weightG;
  final int? unitPricePaise;

  String nameFor(String lang) => names[lang] ?? names['en'] ?? names.values.firstOrNull ?? '';
}

/// An order as the customer sees it.
@immutable
class CustomerOrder {
  const new({
    required this.id,
    required this.code,
    required this.status,
    required this.shopId,
    required this.shopName,
    required this.handOver,
    required this.createdAt,
    required this.lines,
    required this.bill,
    this.slotStart,
    this.slotEnd,
    this.respondBy,
    this.readyDate,
    this.revisedReadyDate,
    this.pickupAddress,
    this.notes,
    this.statusNote,
    this.customerName,
    this.categoryId,
  });

  factory fromJson(Map<String, dynamic> j) {
    final amountFinal = (j['amount_final_paise'] as num?)?.toInt();
    return CustomerOrder(
      id: j['id'] as String,
      code: j['code'] as String,
      status: OrderStatus.parse(j['status']),
      shopId: j['partner_id'] as String,
      shopName: (j['partners'] as Map?)?['shop_name'] as String? ?? '',
      handOver: j['mode'] == 'pickup' ? HandOver.pickup : HandOver.dropoff,
      createdAt: DateTime.parse(j['created_at'] as String),
      slotStart: _instant(j['slot_start']),
      slotEnd: _instant(j['slot_end']),
      respondBy: _instant(j['respond_by']),
      readyDate: _date(j['promised_ready_date']),
      revisedReadyDate: _date(j['revised_ready_date']),
      pickupAddress: j['pickup_address'] as String?,
      notes: j['notes'] as String?,
      statusNote: j['status_note'] as String?,
      customerName: j['customer_name'] as String?,
      categoryId: (j['category_id'] as num?)?.toInt(),
      bill: Bill(
        itemsPaise: amountFinal ?? (j['amount_estimated_paise'] as num?)?.toInt(),
        discountPct: (j['discount_pct'] as num?)?.toInt() ?? 0,
        pickupFeePaise: (j['pickup_fee_paise'] as num?)?.toInt() ?? 0,
        expressPct: (j['express_pct'] as num?)?.toInt() ?? 0,
        isFinal: amountFinal != null,
      ),
      lines: [
        for (final i in (j['order_items'] as List? ?? const []).cast<Map<String, dynamic>>())
          OrderLine(
            names: _lineNames(i),
            mode: PricingModeDb.parse(i['pricing_mode'] as String? ?? ''),
            qty: i['qty'] as num? ?? 1,
            weightG: (i['weight_g'] as num?)?.toInt(),
            unitPricePaise: (i['unit_price_paise'] as num?)?.toInt(),
          ),
      ],
    );
  }

  final String id;

  /// BBS-2612-0042.
  final String code;
  final OrderStatus status;
  final String shopId;
  final String shopName;
  final HandOver handOver;
  final DateTime createdAt;
  final DateTime? slotStart;
  final DateTime? slotEnd;

  /// The shop answers by then (opening-hours clock), or the request expires.
  final DateTime? respondBy;
  final DateTime? readyDate;
  final DateTime? revisedReadyDate;
  final String? pickupAddress;
  final String? notes;

  /// Why the shop declined, or why it was cancelled: a [CancelReason] or
  /// [DeclineReason] code, or someone's own words.
  final String? statusNote;

  /// The customer's name as the shop sees it (snapshot when booked).
  final String? customerName;

  /// The kind of work: used to find similar shops.
  final int? categoryId;
  final List<OrderLine> lines;
  final Bill bill;
}

/// The admin list's name in every language, unless the shop named the job
/// itself (then its own name, as typed).
Map<String, String> _lineNames(Map<String, dynamic> item) {
  final label = item['label'] as String? ?? '';
  final names = ((item['garment_types'] as Map?)?['name'] as Map?)?.map((k, v) => MapEntry(k as String, v as String));
  return names != null && names['en'] == label ? names : {'en': label};
}

abstract interface class BookingRepository {
  /// The first date the shop can have [serviceId] ready when the items reach
  /// it on [from] (capacity and leave counted); null if fully booked.
  Future<Result<DateTime?>> earliestReady(String serviceId, DateTime from, {num qty = 1});

  /// Sends the request; returns the new order's id. [BookingRefused] when
  /// the server says no for a reason the customer can act on.
  Future<Result<String>> request(BookingRequest r);

  /// Null when the order does not exist or is not the customer's.
  Future<Result<CustomerOrder?>> order(String id);

  /// The customer's orders, newest first.
  Future<Result<List<CustomerOrder>>> myOrders({int limit = 50});

  /// Cancels a request before the shop has the items, with a reason the
  /// shop sees: a [CancelReason] code or the customer's own words.
  Future<Result<void>> cancel(String orderId, String reason);
}

/// Why a customer cancels. Stored as the wire code in `status_note`; both
/// apps show it in their own language. Anything else is the customer's
/// own words.
enum CancelReason {
  changedMind('changed_mind'),
  bookedElsewhere('booked_elsewhere'),
  wrongDetails('wrong_details'),
  timeDoesNotSuit('time_does_not_suit');

  new(this.wire);

  final String wire;

  static CancelReason? parse(String? v) => values.where((r) => r.wire == v).firstOrNull;
}

class SupabaseBookingRepository implements BookingRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 15);
  static const _orderColumns =
      'id, code, status, mode, partner_id, created_at, slot_start, slot_end, respond_by, promised_ready_date, '
      'revised_ready_date, amount_estimated_paise, amount_final_paise, discount_pct, pickup_fee_paise, express_pct, '
      'pickup_address, notes, status_note, customer_name, category_id, partners(shop_name), '
      'order_items(label, qty, weight_g, unit_price_paise, pricing_mode, garment_types(name))';

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  @override
  Future<Result<DateTime?>> earliestReady(String serviceId, DateTime from, {num qty = 1}) => _guard(() async {
    final v = await _client.rpc<String?>(
      'earliest_ready_date',
      params: {'p_service': serviceId, 'p_from': _isoDate(from), 'p_qty': qty},
    );
    return _date(v);
  });

  @override
  Future<Result<String>> request(BookingRequest r) => _guard(() async {
    final notes = r.notes?.trim();
    final address = r.pickupAddress?.trim();
    return await _client.rpc<String>(
      'create_order_request',
      params: {
        'p_partner': r.shopId,
        'p_items': [for (final l in r.lines) l.toJson()],
        'p_mode': r.handOver.wire,
        'p_slot_start': r.window.start.toUtc().toIso8601String(),
        'p_slot_end': r.window.end.toUtc().toIso8601String(),
        if (r.readyDate != null) 'p_ready_date': _isoDate(r.readyDate!),
        if (notes != null && notes.isNotEmpty) 'p_notes': notes,
        if (r.handOver == HandOver.pickup) 'p_pickup_address': address,
        if (r.express) 'p_express': true,
      },
    );
  });

  @override
  Future<Result<CustomerOrder?>> order(String id) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const Err(UnauthorizedFailure());
    return await _guard(() async {
      final j = await _client.from('orders').select(_orderColumns).eq('id', id).eq('customer_id', uid).maybeSingle();
      return j == null ? null : CustomerOrder.fromJson(j);
    });
  }

  @override
  Future<Result<List<CustomerOrder>>> myOrders({int limit = 50}) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const Err(UnauthorizedFailure());
    return await _guard(() async {
      final rows = await _client
          .from('orders')
          .select(_orderColumns)
          .eq('customer_id', uid)
          .order('created_at', ascending: false)
          .limit(limit);
      return [for (final r in rows) CustomerOrder.fromJson(r)];
    });
  }

  @override
  Future<Result<void>> cancel(String orderId, String reason) => _guard(
    () => _client.rpc<void>(
      'transition_order',
      params: {'p_order': orderId, 'p_to': OrderStatus.cancelledByCustomer.wire, 'p_note': reason.trim()},
    ),
  );
}

/// Why a shop declines a request. Stored as the code; anything else is the
/// shop's own words.
enum DeclineReason {
  tooBusy('too_busy'),
  notOffered('not_offered'),
  outsideArea('outside_area'),
  timeUnavailable('time_unavailable');

  new(this.wire);

  final String wire;

  static DeclineReason? parse(String? v) => values.where((r) => r.wire == v).firstOrNull;
}

/// The shop's side of orders (partner app). Row-level security limits it to
/// the shops the person works at.
abstract interface class ShopOrdersRepository {
  /// Requests waiting for an answer, the one closing soonest first.
  Future<Result<List<CustomerOrder>>> requests(String partnerId);

  Future<Result<CustomerOrder?>> order(String id);

  Future<Result<void>> accept(String orderId);

  /// [reason]: a [DeclineReason] code or the shop's own words (2+ letters).
  Future<Result<void>> decline(String orderId, String reason);
}

class SupabaseShopOrdersRepository implements ShopOrdersRepository {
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
  Future<Result<List<CustomerOrder>>> requests(String partnerId) => _guard(() async {
    final rows = await _client
        .from('orders')
        .select(SupabaseBookingRepository._orderColumns)
        .eq('partner_id', partnerId)
        .eq('status', OrderStatus.requested.wire)
        .order('respond_by', ascending: true)
        .limit(100);
    return [for (final r in rows) CustomerOrder.fromJson(r)];
  });

  @override
  Future<Result<CustomerOrder?>> order(String id) => _guard(() async {
    final j = await _client.from('orders').select(SupabaseBookingRepository._orderColumns).eq('id', id).maybeSingle();
    return j == null ? null : CustomerOrder.fromJson(j);
  });

  Future<Result<void>> _move(String id, OrderStatus to, [String? note]) => _guard(
    () => _client.rpc<void>('transition_order', params: {'p_order': id, 'p_to': to.wire, 'p_note': ?note?.trim()}),
  );

  @override
  Future<Result<void>> accept(String orderId) => _move(orderId, OrderStatus.accepted);

  @override
  Future<Result<void>> decline(String orderId, String reason) => _move(orderId, OrderStatus.declined, reason);
}

final shopOrdersRepositoryProvider = Provider<ShopOrdersRepository>(
  (ref) => SupabaseShopOrdersRepository(ref.watch(supabaseClientProvider)),
);

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => SupabaseBookingRepository(ref.watch(supabaseClientProvider)),
);
