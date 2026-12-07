import 'package:flutter_test/flutter_test.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_core/testing.dart';

void main() {
  group('nearest area', () {
    const areas = FakeAccountRepository.areaList; // Patia, Saheed Nagar

    test('snaps a fix to the closest area centre', () {
      // KIIT Square, Patia.
      expect(nearestArea(areas, 20.3530, 85.8180)?.slug, 'patia');
      // Near Ram Mandir, Saheed Nagar.
      expect(nearestArea(areas, 20.2880, 85.8430)?.slug, 'saheed-nagar');
    });

    test('outside the city (beyond 8 km) is no area', () {
      // Cuttack.
      expect(nearestArea(areas, 20.4625, 85.8830), isNull);
    });

    test('areas without a centre are skipped', () {
      expect(
        nearestArea(
          const [
            AreaItem(id: 9, slug: 'x', names: {'en': 'X'}),
          ],
          20.35,
          85.82,
        ),
        isNull,
      );
    });
  });

  test('distance matches the database formula (Patia to Saheed Nagar about 8 km)', () {
    expect(distanceMetres(20.3545, 85.8195, 20.2896, 85.8447), closeTo(7685, 60));
  });

  test('discover_shops rows parse, with nulls for shops without enough history', () {
    final s = ShopSummary.fromRow(const {
      'id': 'a',
      'slug': 'seed-1',
      'shop_name': 'Maa Tarini Tailors',
      'area_name': {'en': 'Patia', 'or': 'ପଟିଆ'},
      'distance_m': 300,
      'category_ids': [1, 2],
      'rating_avg': 4.8,
      'rating_count': 126,
      'reply_rate_pct': null,
      'reply_p50_minutes': null,
      'on_time_pct': 96,
      'women_tailors_verified': true,
      'open_now': false,
      'accepting_requests': true,
      'pickup': true,
    });
    expect(s.areaFor('or'), 'ପଟିଆ');
    expect(s.areaFor('hi'), 'Patia');
    expect(s.categoryIds, [1, 2]);
    expect(s.replyRatePct, isNull);
    expect(s.ratingAvg, 4.8);
    expect(s.openNow, isFalse);
    expect(s.pickup, isTrue);
    expect(s.homeMeasurement, isFalse);
  });

  group('ShopFilters', () {
    test('only what is on goes to the server; the default sort is left out', () {
      expect(ShopFilters.none.toParams(), isEmpty);
      expect(const ShopFilters(sort: ShopSort.onTime, pickup: true, minRating: 4).toParams(), {
        'p_sort': 'on_time',
        'p_pickup': true,
        'p_min_rating': 4.0,
      });
    });

    test('count, clear and equality', () {
      const f = ShopFilters(sort: ShopSort.rating, openNow: true, minRating: 4.5);
      expect(f.count, 2);
      expect(f.cleared, const ShopFilters(sort: ShopSort.rating));
      expect(f.cleared.count, 0);
      expect(f.copyWith(minRating: () => null).minRating, isNull);
      expect(f.copyWith(express: true).count, 3);
    });

    test('matches applies every filter (AND)', () {
      const open = ShopSummary(
        id: 'x',
        slug: 'x',
        name: 'X',
        areaNames: {'en': 'Patia'},
        distanceMetres: 0,
        categoryIds: [1],
        openNow: true,
        acceptingRequests: true,
        ratingAvg: 4.2,
        pickup: true,
      );
      expect(const ShopFilters(openNow: true, pickup: true).matches(open), isTrue);
      expect(const ShopFilters(minRating: 4.5).matches(open), isFalse);
      expect(const ShopFilters(express: true).matches(open), isFalse);
      expect(
        const ShopFilters(openNow: true).matches(
          const ShopSummary(
            id: 'y',
            slug: 'y',
            name: 'Y',
            areaNames: {'en': 'Patia'},
            distanceMetres: 0,
            categoryIds: [1],
            openNow: true,
            acceptingRequests: false,
          ),
        ),
        isFalse,
        reason: 'paused shops are not "open now"',
      );
    });
  });

  test('shop_profile parses, including dates, hours and quote-only services', () {
    final p = ShopProfile.fromJson(const {
      'id': 'a',
      'shop_name': 'Maa Tarini Tailors',
      'area_name': {'en': 'Patia', 'or': 'ପଟିଆ'},
      'city_name': {'en': 'Bhubaneswar'},
      'address': 'Plot 214, Patia',
      'lat': 20.3515,
      'lng': 85.8231,
      'phone': null,
      'languages': ['or', 'en'],
      'serves': ['women'],
      'home_measurement': true,
      'home_measurement_fee_paise': 10000,
      'accepting_requests': true,
      'rating_avg': 4.0,
      'rating_count': 1,
      'category_ids': [1],
      'hours': [
        {'weekday': 1, 'opens': '10:00:00', 'closes': '20:30:00'},
      ],
      'holidays': [
        {'from': '2026-12-24', 'to': '2026-12-26', 'note': null},
      ],
      'services': [
        {
          'id': 's',
          'category_id': 1,
          'name': {'en': 'Lehenga'},
          'pricing_mode': 'quote_only',
          'price_paise': null,
          'turnaround_days': 12,
          'express_allowed': false,
          'earliest_ready': '2026-12-19',
        },
      ],
      'items': <Object>[],
      'rating_bars': [0, 1, 0, 0, 0],
      'reviews': [
        {
          'id': 'r',
          'rating': 4,
          'body': 'Good fit',
          'reviewer_name': 'Deepak',
          'photo_count': 0,
          'created_at': '2026-12-06T16:58:48.658816+00:00',
          'partner_reply': 'Thanks',
        },
      ],
    });
    expect(p.areaFor('or'), 'ପଟିଆ');
    expect(p.cityFor('hi'), 'Bhubaneswar');
    expect(p.hours.single.closesMinute, 20 * 60 + 30);
    expect(p.holidays.single.to, DateTime.utc(2026, 12, 26));
    expect(p.services.single.mode, PricingMode.quoteOnly);
    expect(p.services.single.earliestReady, DateTime.utc(2026, 12, 19));
    expect(p.visibleReviewCount, 1);
    expect(p.reviews.single.reply, 'Thanks');
    expect(p.phone, isNull);
  });

  test('report reasons match the database', () {
    expect(ShopReportReason.values.map((r) => r.wire), [
      'closed_or_moved',
      'wrong_details',
      'rude_or_unsafe',
      'fake_or_stolen',
      'other',
    ]);
  });
}
