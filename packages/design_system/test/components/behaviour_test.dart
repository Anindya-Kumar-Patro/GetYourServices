import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light(const Locale('en')),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(20), child: child),
  ),
);

void main() {
  group('OtpField', () {
    Future<(TextEditingController, List<String>)> pump(WidgetTester tester) async {
      final controller = TextEditingController();
      final completed = <String>[];
      await tester.pumpWidget(
        _app(OtpField(semanticLabel: 'Code', controller: controller, onCompleted: completed.add)),
      );
      return (controller, completed);
    }

    testWidgets('otp_paste_six_digits fills every box and completes', (tester) async {
      final (c, done) = await pump(tester);
      await tester.enterText(find.byType(TextField), '482913');
      expect(c.text, '482913');
      expect(done, ['482913']);
      await tester.pump();
      for (final d in '482913'.split('')) {
        expect(find.text(d), findsOneWidget);
      }
    });

    testWidgets('otp_paste_with_spaces keeps only digits', (tester) async {
      final (c, done) = await pump(tester);
      await tester.enterText(find.byType(TextField), '48 29 13');
      expect(c.text, '482913');
      expect(done, ['482913']);
    });

    testWidgets('otp_non_digits_ignored and capped at length', (tester) async {
      final (c, done) = await pump(tester);
      await tester.enterText(find.byType(TextField), 'Your code is 4829-1377');
      expect(c.text, '482913');
      expect(done, hasLength(1));
      await tester.enterText(find.byType(TextField), 'abc');
      expect(c.text, '');
    });

    testWidgets('otp_backspace_on_empty_box_moves_back', (tester) async {
      final (c, _) = await pump(tester);
      await tester.showKeyboard(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '482');
      // The caret is on box 4 (empty). Backspace removes the digit in box 3.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(c.text, '48');
    });

    testWidgets('otp_sms_autofill_off', (tester) async {
      await pump(tester);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autofillHints, isEmpty);
      expect(field.enableSuggestions, isFalse);
    });
  });

  testWidgets('measurement_out_of_range_shows_error', (tester) async {
    double? last;
    await tester.pumpWidget(
      _app(
        MeasurementField(
          label: 'Bust',
          unitLabel: 'in',
          min: 24,
          max: 60,
          rangeError: 'Usually 24–60 in. Check the tape.',
          onChanged: (v) => last = v,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '340');
    await tester.pump();
    expect(find.text('Usually 24–60 in. Check the tape.'), findsOneWidget);
    expect(last, 340);
    await tester.enterText(find.byType(TextField), '34.5');
    await tester.pump();
    expect(find.text('Usually 24–60 in. Check the tape.'), findsNothing);
    expect(last, 34.5);
    // Extra decimals and letters are refused by the formatter.
    await tester.enterText(find.byType(TextField), '34.55x');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '34.5');
  });

  testWidgets('quantity_stepper_disables_at_bounds', (tester) async {
    var value = 1;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => QuantityStepper(
            value: value,
            min: 1,
            max: 2,
            label: 'Blouses',
            decreaseLabel: 'Remove one',
            increaseLabel: 'Add one',
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    IconButton btn(String tip) =>
        tester.widget<IconButton>(find.ancestor(of: find.byTooltip(tip), matching: find.byType(IconButton)).first);
    expect(btn('Remove one').onPressed, isNull);
    await tester.tap(find.byTooltip('Add one'));
    await tester.pump();
    expect(value, 2);
    expect(btn('Add one').onPressed, isNull);
    expect(btn('Remove one').onPressed, isNotNull);
  });

  testWidgets('kg_input_steps_and_clamps_typed_value', (tester) async {
    var kg = 2.5;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => KgInput(
            value: kg,
            label: 'Approximate weight',
            decreaseLabel: 'Less',
            increaseLabel: 'More',
            max: 10,
            onChanged: (v) => setState(() => kg = v),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('More'));
    await tester.pump();
    expect(kg, 3);
    expect(find.text('3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(kg, 10);
  });

  testWidgets('area_picker_search_filters_and_shows_no_results', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _app(
        AreaPickerSheet(
          areas: const [
            AreaOption(id: 'sn', name: 'Saheed Nagar', detail: '751007', keywords: ['ସହିଦ ନଗର']),
            AreaOption(id: 'np', name: 'Nayapalli', detail: '751012'),
          ],
          title: 'Your area',
          searchHint: 'Search area or PIN',
          noResultsLabel: 'No area matches.',
          closeLabel: 'Close',
          onSelected: (id) => picked = id,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'ସହିଦ');
    await tester.pump();
    expect(find.text('Saheed Nagar'), findsOneWidget);
    expect(find.text('Nayapalli'), findsNothing);
    await tester.enterText(find.byType(TextField), '751012');
    await tester.pump();
    await tester.tap(find.text('Nayapalli'));
    expect(picked, 'np');
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No area matches.'), findsOneWidget);
  });

  testWidgets('rating_input_sets_whole_stars_with_labels', (tester) async {
    var rating = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => RatingStars.input(
            value: rating,
            semanticLabel: 'Your rating',
            starLabels: const ['1 star', '2 stars', '3 stars', '4 stars', '5 stars'],
            onChanged: (v) => setState(() => rating = v),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('4 stars'));
    await tester.pump();
    expect(rating, 4);
    expect(tester.getSemantics(find.bySemanticsLabel('4 stars')).flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('status_pill_reads_as_status', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const StatusPill(label: 'Ready', tone: StatusTone.success)));
    expect(find.bySemanticsLabel('Status: Ready'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('photo_viewer_drag_down_dismisses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(const Locale('en')),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => PhotoViewer.open(
                  context,
                  photos: const [
                    AppPhoto(semanticLabel: 'Photo 1'),
                    AppPhoto(semanticLabel: 'Photo 2'),
                  ],
                  heroTagPrefix: 'p',
                  closeLabel: 'Close photos',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewer), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    // A short drag springs back.
    await tester.drag(find.byType(PageView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewer), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewer), findsNothing);
  });

  testWidgets('photo_viewer_swipe_changes_counter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(const Locale('en')),
        home: const PhotoViewer(
          photos: [
            AppPhoto(semanticLabel: 'Photo 1'),
            AppPhoto(semanticLabel: 'Photo 2'),
          ],
          heroTagPrefix: 'p',
          closeLabel: 'Close photos',
        ),
      ),
    );
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('skeleton_static_with_reduced_motion', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(const SkeletonList(semanticLabel: 'Loading shops')),
      ),
    );
    // No repeating animation: settles immediately.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('settings_toggle_whole_row_flips_switch', (tester) async {
    var on = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => SettingsTile.toggle(
            title: 'Order updates on WhatsApp',
            switchValue: on,
            onSwitch: (v) => setState(() => on = v),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Order updates on WhatsApp'));
    await tester.pump();
    expect(on, isTrue);
  });

  test('avatar initials take the first two words', () {
    expect(AppAvatar.initialsOf('Sample Ladies Tailors'), 'SL');
    expect(AppAvatar.initialsOf('  priya '), 'p');
    expect(AppAvatar.initialsOf(''), '');
  });
}
