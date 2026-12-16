import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

ServiceLine _svc(PricingMode mode, int? price, {String id = 'x'}) =>
    ServiceLine(id: id, categoryId: 3, names: const {'en': 'X'}, mode: mode, pricePaise: price, turnaroundDays: 1);

void main() {
  group('Bill', () {
    test('items, less the discount, plus pickup: same rounding as the server', () {
      // 3 kg x Rs 80 = Rs 240, less 10 % = Rs 216, + Rs 30 pickup = Rs 246 (bookings_chat.test.sql).
      final b = Bill.estimate(
        [BookingLine(service: _svc(PricingMode.perKg, 8000), weightG: 3000)],
        discountPct: 10,
        pickupFeePaise: 3000,
      );
      expect(b.itemsPaise, 24000);
      expect(b.discountPaise, 2400);
      expect(b.totalPaise, 24600);
    });

    test('rounds half a paisa up, like round() in Postgres', () {
      // 3 x Rs 0.05 = 15 paise; 10 % = 1.5 → 2.
      final b = Bill.estimate([BookingLine(service: _svc(PricingMode.perPiece, 5), qty: 3)], discountPct: 10);
      expect(b.discountPaise, 2);
      expect(b.totalPaise, 13);
      // 2.5 kg x 33 paise = 82.5 → 83.
      expect(BookingLine(service: _svc(PricingMode.perKg, 33), weightG: 2500).estimatePaise, 83);
    });

    test('express only when chosen; the discount covers it, never pickup', () {
      final lines = [BookingLine(service: _svc(PricingMode.perKg, 8000), weightG: 2000)];
      // Same as express_addresses.test.sql: 160 + 80 express - 24 discount + 30 pickup = 246.
      final b = Bill.estimate(lines, discountPct: 10, pickupFeePaise: 3000, expressPct: 50);
      expect(b.expressPaise, 8000);
      expect(b.discountPaise, 2400);
      expect(b.totalPaise, 24600);
      final plain = Bill.estimate(lines, discountPct: 10);
      expect(plain.expressPaise, 0);
      expect(plain.totalPaise, 14400);
    });

    test('an item priced by the shop leaves the total open', () {
      final b = Bill.estimate([
        BookingLine(service: _svc(PricingMode.fixed, 8000), qty: 2),
        BookingLine(service: _svc(PricingMode.quoteOnly, null)),
      ], discountPct: 10);
      expect(b.itemsPaise, isNull);
      expect(b.totalPaise, isNull);
    });

    test('per-kg lines send grams, others a count', () {
      expect(BookingLine(service: _svc(PricingMode.perKg, 8000, id: 'a'), weightG: 2500).toJson(), {
        'service_id': 'a',
        'weight_g': 2500,
      });
      expect(BookingLine(service: _svc(PricingMode.perPiece, 6000, id: 'b'), qty: 3).toJson(), {
        'service_id': 'b',
        'qty': 3,
      });
    });
  });

  group('PayInfo.upiLink', () {
    test('the shop, the amount in rupees with paise, INR and the order code', () {
      const p = PayInfo(totalPaise: 24650, payeeName: 'Olga Laundry', upiId: 'olgalaundry@okaxis');
      final u = p.upiLink('BBS-2612-0042')!;
      expect(u.scheme, 'upi');
      expect(u.host, 'pay');
      expect(u.queryParameters, {
        'pa': 'olgalaundry@okaxis',
        'pn': 'Olga Laundry',
        'am': '246.50',
        'cu': 'INR',
        'tn': 'Dwaartak BBS-2612-0042',
      });
    });

    test('no link without a UPI ID or an amount', () {
      expect(const PayInfo(totalPaise: 100, payeeName: 'X').upiLink('C'), isNull);
      expect(const PayInfo(totalPaise: null, payeeName: 'X', upiId: 'a@b').upiLink('C'), isNull);
    });
  });

  group('bookingDays', () {
    final shop = FakeShopRepository.sampleProfile; // Mon-Sat 10:00-20:30, leave 24-26 Dec

    test('hour windows inside opening hours, the first an hour away', () {
      // Monday 7 Dec 2026, 11:20 IST.
      final days = bookingDays(shop, DateTime.utc(2026, 12, 7, 5, 50));
      expect(days.first.date, DateTime.utc(2026, 12, 7));
      // Windows start on the hour from opening (10:00); 13:00 is the first an hour after 11:20.
      expect(_wall(days.first.windows.first.start), (13, 0));
      // The last window is 20:00-20:30 (30 minutes is enough).
      final last = days.first.windows.last;
      expect(_wall(last.start), (20, 0));
      expect(_wall(last.end), (20, 30));
      // Sunday is closed, so 7 open days run to Monday 14 Dec.
      expect(days.map((d) => d.date.day), [7, 8, 9, 10, 11, 12, 14]);
    });

    test('leave days are skipped', () {
      final days = bookingDays(shop, DateTime.utc(2026, 12, 23, 3));
      expect(days.map((d) => d.date.day), isNot(contains(24)));
      expect(days.map((d) => d.date.day).take(2), [23, 28]);
    });

    test('after closing, today has no windows', () {
      final days = bookingDays(shop, DateTime.utc(2026, 12, 7, 15)); // 20:30 IST
      expect(days.first.date, DateTime.utc(2026, 12, 8));
      expect(_wall(days.first.windows.first.start), (10, 0));
    });
  });

  group('BookingRefused', () {
    test('maps the server messages the customer can act on', () {
      AppFailure f(String m) => AppFailure.from(PostgrestException(message: m, code: 'P0001'));
      expect(f('this shop is not taking requests right now'), const BookingRefused(BookingProblem.shopUnavailable));
      expect(f('the earliest ready date is 2026-12-12'), const BookingRefused(BookingProblem.readyDateMoved));
      expect(f('this shop is fully booked for the next 6 months'), const BookingRefused(BookingProblem.fullyBooked));
      expect(f('the visit time has passed'), const BookingRefused(BookingProblem.timePassed));
      expect(f('express is not available for every item'), const BookingRefused(BookingProblem.noExpress));
      expect(f('something else'), isA<ServerFailure>());
    });
  });

  group('CustomerOrder.fromJson', () {
    test('reads the bill, items and times', () {
      final o = CustomerOrder.fromJson(const {
        'id': 'o1',
        'code': 'BBS-2612-0042',
        'status': 'requested',
        'mode': 'pickup',
        'partner_id': 's1',
        'created_at': '2026-12-07T05:30:00Z',
        'slot_start': '2026-12-08T04:30:00+00:00',
        'slot_end': '2026-12-08T05:30:00+00:00',
        'respond_by': '2026-12-07T06:30:00+00:00',
        'promised_ready_date': '2026-12-10',
        'amount_estimated_paise': 24000,
        'amount_final_paise': null,
        'discount_pct': 10,
        'pickup_fee_paise': 3000,
        'pickup_address': 'Flat 4B',
        'partners': {'shop_name': 'Olga Laundry'},
        'order_items': [
          {
            'label': 'Wash & fold',
            'qty': 1,
            'weight_g': 3000,
            'unit_price_paise': 8000,
            'pricing_mode': 'per_kg',
            'garment_types': {
              'name': {'en': 'Wash & fold', 'hi': 'धुलाई'},
            },
          },
          {'label': 'Pico special', 'qty': 2, 'pricing_mode': 'per_piece', 'garment_types': null},
        ],
      });
      expect(o.status, OrderStatus.requested);
      expect(o.handOver, HandOver.pickup);
      expect(o.shopName, 'Olga Laundry');
      expect(o.bill.totalPaise, 24600);
      expect(o.bill.isFinal, isFalse);
      expect(o.readyDate, DateTime.utc(2026, 12, 10));
      expect(o.lines.first.nameFor('hi'), 'धुलाई');
      expect(o.lines.last.nameFor('hi'), 'Pico special');
    });

    test('cancel reasons round-trip; free text is not a code', () {
      expect(CancelReason.parse('booked_elsewhere'), CancelReason.bookedElsewhere);
      expect(CancelReason.parse('Going out of town'), isNull);
    });

    test('unknown statuses do not crash', () {
      expect(OrderStatus.parse('quoted'), OrderStatus.other);
      expect(OrderStatus.requested.step, 1);
      expect(OrderStatus.expired.step, isNull);
    });
  });
}

/// IST wall clock (hour, minute) of an instant.
(int, int) _wall(DateTime instant) {
  final t = instant.toUtc().add(const Duration(hours: 5, minutes: 30));
  return (t.hour, t.minute);
}
