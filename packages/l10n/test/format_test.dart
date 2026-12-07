import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

AppLocalizations _l(String code) => lookupAppLocalizations(Locale(code));

void main() {
  group('money', () {
    test('indian_grouping', () {
      expect(GysFormat.indianGrouping(0), '0');
      expect(GysFormat.indianGrouping(999), '999');
      expect(GysFormat.indianGrouping(1000), '1,000');
      expect(GysFormat.indianGrouping(123456), '1,23,456');
      expect(GysFormat.indianGrouping(12345678), '1,23,45,678');
      expect(GysFormat.indianGrouping(-100000), '-1,00,000');
    });

    test('rupees_from_paise', () {
      expect(GysFormat.rupees(45000), '₹450');
      expect(GysFormat.rupees(12345600), '₹1,23,456');
      expect(GysFormat.rupees(10000000), '₹1,00,000');
      expect(GysFormat.rupees(4550), '₹45.50');
      expect(GysFormat.rupees(45000, alwaysShowPaise: true), '₹450.00');
      expect(GysFormat.rupees(5), '₹0.05');
      expect(GysFormat.rupees(-45000), '−₹450');
    });

    test('from_price_in_each_language', () {
      expect(GysFormat(_l('en')).fromPrice(45000), 'from ₹450');
      expect(GysFormat(_l('or')).fromPrice(45000), '₹450ରୁ');
      expect(GysFormat(_l('hi')).fromPrice(45000), '₹450 से');
      expect(GysFormat(_l('en')).perKg(8000), '₹80/kg');
    });
  });

  group('dates in IST', () {
    // Tue 1 Dec 2026, 10:00 IST = 04:30 UTC.
    final now = DateTime.utc(2026, 12, 1, 4, 30);

    test('today_tomorrow_and_named_days', () {
      final en = GysFormat(_l('en'));
      expect(en.day(DateTime.utc(2026, 12, 1, 12), now: now), 'Today');
      expect(en.day(DateTime.utc(2026, 12, 2, 12), now: now), 'Tomorrow');
      expect(en.day(DateTime.utc(2026, 12, 12, 6), now: now), 'Sat, 12 Dec');
      expect(en.day(DateTime.utc(2027, 1, 5, 6), now: now), 'Tue, 5 Jan 2027');
      expect(en.readyBy(DateTime.utc(2026, 12, 12, 6), now: now), 'Ready by Sat, 12 Dec');
      expect(en.readyBy(DateTime.utc(2026, 12, 1, 12), now: now), 'Ready today');
      expect(en.readyBy(DateTime.utc(2026, 12, 2, 12), now: now), 'Ready tomorrow');
      expect(GysFormat(_l('hi')).readyBy(DateTime.utc(2026, 12, 2, 12), now: now), 'कल तैयार');
    });

    test('ist_day_boundary_not_device_zone', () {
      final en = GysFormat(_l('en'));
      // 19:00 UTC on 1 Dec is 00:30 IST on 2 Dec: tomorrow in India.
      expect(en.day(DateTime.utc(2026, 12, 1, 19), now: now), 'Tomorrow');
      // 18:29 UTC is 23:59 IST: still today.
      expect(en.day(DateTime.utc(2026, 12, 1, 18, 29), now: now), 'Today');
    });

    test('odia_and_hindi_day_names', () {
      final d = DateTime.utc(2026, 12, 12, 6);
      expect(GysFormat(_l('or')).day(d, now: now), 'ଶନି, 12 ଡିସେ.');
      expect(GysFormat(_l('hi')).day(d, now: now), 'शनि, 12 दिस.');
      expect(GysFormat(_l('or')).readyBy(d, now: now), 'ଶନି, 12 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ');
    });

    test('time_12_hour_ist_with_day_parts', () {
      final evening = DateTime.utc(2026, 12, 1, 12, 35); // 18:05 IST
      final morning = DateTime.utc(2026, 12, 1, 4, 50); // 10:20 IST
      final midnight = DateTime.utc(2026, 11, 30, 18, 30); // 00:00 IST
      expect(GysFormat(_l('en')).time(evening), '6:05 PM');
      expect(GysFormat(_l('en')).time(morning), '10:20 AM');
      expect(GysFormat(_l('en')).time(midnight), '12:00 AM');
      expect(GysFormat(_l('or')).time(evening), 'ସନ୍ଧ୍ୟା 6:05');
      expect(GysFormat(_l('hi')).time(morning), 'सुबह 10:20');
      expect(GysFormat(_l('hi')).time(midnight), 'रात 12:00');
    });

    test('local_time_input_converted_correctly', () {
      // A non-UTC DateTime is converted with toUtc first, whatever the zone.
      final local = DateTime.utc(2026, 12, 12, 6).toLocal();
      expect(GysFormat(_l('en')).day(local, now: now), 'Sat, 12 Dec');
    });
  });

  group('measurements', () {
    test('mm_to_display_rounds_to_tape_marks', () {
      expect(Measurements.toDisplay(864, MeasurementUnit.inch), 34);
      expect(Measurements.toDisplay(870, MeasurementUnit.inch), 34.25);
      expect(Measurements.toDisplay(876, MeasurementUnit.inch), 34.5);
      expect(Measurements.toDisplay(873, MeasurementUnit.cm), 87.5);
      expect(Measurements.toDisplay(871, MeasurementUnit.cm), 87);
    });

    test('display_to_mm_round_trip_is_stable', () {
      for (var mm = 200; mm <= 1600; mm++) {
        for (final u in MeasurementUnit.values) {
          final shown = Measurements.toDisplay(mm, u);
          final back = Measurements.toMm(shown, u);
          // Re-displaying the stored value never changes what was shown.
          expect(Measurements.toDisplay(back, u), shown, reason: '$mm mm in $u');
        }
      }
    });

    test('format_and_label', () {
      expect(Measurements.format(34), '34');
      expect(Measurements.format(34.5), '34.5');
      expect(Measurements.format(34.25), '34.25');
      expect(Measurements.display(870, MeasurementUnit.inch, _l('en')), '34.25 in');
      expect(Measurements.display(870, MeasurementUnit.cm, _l('hi')), '87 सेमी');
    });
  });

  group('strings', () {
    Map<String, dynamic> arb(String code) =>
        jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync()) as Map<String, dynamic>;

    test('every_key_in_every_language_and_machine_drafts_flagged', () {
      final en = arb('en').keys.where((k) => !k.startsWith('@')).toSet();
      expect(en.length, greaterThanOrEqualTo(40));
      for (final code in ['or', 'hi']) {
        final m = arb(code);
        final keys = m.keys.where((k) => !k.startsWith('@')).toSet();
        expect(keys, en, reason: 'app_$code.arb keys');
        for (final k in keys) {
          final meta = m['@$k'] as Map<String, dynamic>?;
          expect(meta?['description'], contains('TODO(l10n-review)'), reason: '$code:$k');
        }
      }
    });

    test('plurals', () {
      expect(_l('en').morePhotos(1), '1 more photo');
      expect(_l('en').morePhotos(3), '3 more photos');
      expect(_l('hi').morePhotos(3), '3 और फ़ोटो');
    });
  });

  testWidgets('locale_switch_updates_text_without_restart', (tester) async {
    Widget app(Locale locale) => MaterialApp(
      locale: locale,
      supportedLocales: GysLocales.supported,
      localizationsDelegates: GysLocales.delegates,
      home: Builder(builder: (context) => Text(context.l10n.bookVisit)),
    );
    await tester.pumpWidget(app(GysLocales.english));
    await tester.pumpAndSettle();
    expect(find.text('Book visit'), findsOneWidget);
    await tester.pumpWidget(app(GysLocales.odia));
    await tester.pumpAndSettle();
    expect(find.text('ଭିଜିଟ ବୁକ କରନ୍ତୁ'), findsOneWidget);
    // Material's own strings follow too.
    final material = MaterialLocalizations.of(tester.element(find.byType(Text)));
    expect(material.backButtonTooltip, isNot('Back'));
    await tester.pumpWidget(app(GysLocales.hindi));
    await tester.pumpAndSettle();
    expect(find.text('विज़िट बुक करें'), findsOneWidget);
  });

  test('clock_date_and_weekday', () {
    final en = GysFormat(_l('en'));
    expect(en.clock(10 * 60), '10:00 AM');
    expect(en.clock(20 * 60 + 30), '8:30 PM');
    expect(GysFormat(_l('or')).clock(18 * 60), 'ସନ୍ଧ୍ୟା 6:00');
    final now = DateTime.utc(2026, 12, 6, 20); // 7 Dec, 01:30 IST
    expect(en.date(DateTime.utc(2026, 12, 7), now: now), 'Today');
    expect(en.date(DateTime.utc(2026, 12, 11), now: now), 'Fri, 11 Dec');
    expect(en.readyByDate(DateTime.utc(2026, 12, 8), now: now), 'Ready tomorrow');
    expect(en.weekday(1), 'Mon');
    expect(GysFormat(_l('hi')).weekday(7), 'रवि');
  });
}
