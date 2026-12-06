import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('svg path reader handles relative, absolute and smooth curves', () {
    final square = svgPath('M0 0h10v10H0z');
    expect(square.getBounds(), const Rect.fromLTRB(0, 0, 10, 10));
    // A relative cubic followed by a smooth one: ends where expected.
    final wave = svgPath('M0 5c2-5 3-5 5 0s3 5 5 0');
    expect(wave.getBounds().right, closeTo(10, 0.001));
    expect(wave.getBounds().left, 0);
  });

  testWidgets('Google logo fills its 48-unit box at any size', (tester) async {
    await tester.pumpWidget(const Center(child: GoogleLogo(size: 24)));
    expect(tester.getSize(find.byType(CustomPaint).last), const Size.square(24));
    expect(tester.takeException(), isNull);
  });
}
