import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 2.1 relative luminance.
double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

typedef _Pair = ({String name, Color fg, Color bg, double min});

/// Every text/background pairing the components use, plus non-text UI.
/// 4.5 : 1 for text; 3 : 1 only for icons, borders and ≥ 24 px text.
List<_Pair> _pairs(AppColors c) => [
  for (final (n, bg) in [('bg', c.bg), ('surface', c.surface), ('surfaceSunken', c.surfaceSunken)]) ...[
    (name: 'ink on $n', fg: c.ink, bg: bg, min: 4.5),
    (name: 'ink2 on $n', fg: c.ink2, bg: bg, min: 4.5),
    (name: 'ink3 on $n', fg: c.ink3, bg: bg, min: 4.5),
    (name: 'primary on $n', fg: c.primary, bg: bg, min: 4.5),
    (name: 'accentText on $n', fg: c.accentText, bg: bg, min: 4.5),
    (name: 'info on $n', fg: c.info, bg: bg, min: 4.5),
    (name: 'success on $n', fg: c.success, bg: bg, min: 4.5),
    (name: 'warning on $n', fg: c.warning, bg: bg, min: 4.5),
    (name: 'error on $n', fg: c.error, bg: bg, min: 4.5),
    (name: 'accent icon on $n', fg: c.accent, bg: bg, min: 3),
    (name: 'ink3 outline on $n', fg: c.ink3, bg: bg, min: 3),
  ],
  (name: 'onPrimary on primary', fg: c.onPrimary, bg: c.primary, min: 4.5),
  (name: 'primary on primarySoft', fg: c.primary, bg: c.primarySoft, min: 4.5),
  (name: 'ink on primarySoft', fg: c.ink, bg: c.primarySoft, min: 4.5),
  (name: 'ink2 on primarySoft', fg: c.ink2, bg: c.primarySoft, min: 4.5),
  (name: 'ink on accentSoft', fg: c.ink, bg: c.accentSoft, min: 4.5),
  (name: 'info on infoSoft', fg: c.info, bg: c.infoSoft, min: 4.5),
  (name: 'success on successSoft', fg: c.success, bg: c.successSoft, min: 4.5),
  (name: 'warning on warningSoft', fg: c.warning, bg: c.warningSoft, min: 4.5),
  (name: 'error on errorSoft', fg: c.error, bg: c.errorSoft, min: 4.5),
  (name: 'bg on ink (snackbar)', fg: c.bg, bg: c.ink, min: 4.5),
];

void main() {
  for (final (theme, colors) in [('light', AppColors.light), ('dark', AppColors.dark)]) {
    group('contrast · $theme', () {
      for (final p in _pairs(colors)) {
        test(p.name, () {
          final r = contrast(p.fg, p.bg);
          expect(r, greaterThanOrEqualTo(p.min), reason: '${p.name} is ${r.toStringAsFixed(2)} : 1');
        });
      }
    });
  }

  test('accentText on accentSoft is a known failing pair, never used', () {
    // 4.37 : 1 in light. Badges on accentSoft use ink text + gold icon.
    expect(contrast(AppColors.light.accentText, AppColors.light.accentSoft), lessThan(4.5));
  });

  test('canvas is never pure black or pure white', () {
    for (final c in [AppColors.light, AppColors.dark]) {
      expect(c.bg, isNot(const Color(0xFF000000)));
      expect(c.bg, isNot(const Color(0xFFFFFFFF)));
    }
  });
}
