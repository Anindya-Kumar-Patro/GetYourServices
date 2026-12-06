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
      'from_price_paise': 6000,
      'rating_avg': 4.8,
      'rating_count': 126,
      'reply_rate_pct': null,
      'reply_p50_minutes': null,
      'on_time_pct': 96,
      'women_tailors_verified': true,
      'open_now': false,
      'accepting_requests': true,
    });
    expect(s.areaFor('or'), 'ପଟିଆ');
    expect(s.areaFor('hi'), 'Patia');
    expect(s.categoryIds, [1, 2]);
    expect(s.replyRatePct, isNull);
    expect(s.ratingAvg, 4.8);
    expect(s.openNow, isFalse);
  });
}
