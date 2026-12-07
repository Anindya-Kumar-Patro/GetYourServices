import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// At 150 %+ text, side-by-side layouts stack so text wraps between words
/// (audit 2026-12-08, on a phone at 200 %).
Future<void> _pump(WidgetTester tester, Widget child, {required double scale}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(const Locale('en')),
    home: MediaQuery(
      data: MediaQueryData(size: const Size(390, 844), textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child),
      ),
    ),
  ),
);

void main() {
  const card = PartnerCard(
    name: 'Sambalpuri Saree Ghar',
    area: 'Chandrasekharpur · 3.8 km',
    availabilityLabel: 'Closed now',
  );

  testWidgets('large_text_partner_card_stacks: photo above the details', (tester) async {
    await _pump(tester, card, scale: 2);
    final photo = tester.getRect(find.byType(PhotoPlaceholder));
    final name = tester.getRect(find.text('Sambalpuri Saree Ghar'));
    expect(name.top, greaterThan(photo.bottom));
    expect(name.left, photo.left);
  });

  testWidgets('normal_text_partner_card_side_by_side', (tester) async {
    await _pump(tester, card, scale: 1);
    final photo = tester.getRect(find.byType(PhotoPlaceholder));
    final name = tester.getRect(find.text('Sambalpuri Saree Ghar'));
    expect(name.left, greaterThan(photo.right));
  });

  testWidgets('large_text_price_row_stacks: price under the name', (tester) async {
    await _pump(tester, const ServicePriceRow(name: 'Hand embroidery', priceLabel: 'from ₹1,105'), scale: 2);
    final name = tester.getRect(find.text('Hand embroidery'));
    final price = tester.getRect(find.text('from ₹1,105'));
    expect(price.top, greaterThanOrEqualTo(name.bottom));
  });

  testWidgets('large_text_status_pill_wraps instead of cutting off', (tester) async {
    await _pump(
      tester,
      const StatusPill(label: 'Closed · opens Mon, 14 Dec, 10:00 AM', tone: StatusTone.neutral),
      scale: 2,
    );
    final text = tester.widget<Text>(find.text('Closed · opens Mon, 14 Dec, 10:00 AM'));
    expect(text.maxLines, 3);
    expect(tester.takeException(), isNull);
  });
}
