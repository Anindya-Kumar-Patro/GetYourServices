import 'package:gys_l10n/src/generated/app_localizations.dart';

enum MeasurementUnit {
  inch,
  cm;

  /// "in" / "ଇଞ୍ଚ" / "इंच".
  String label(AppLocalizations l10n) => switch (this) {
    inch => l10n.unitIn,
    cm => l10n.unitCm,
  };
}

/// Body measurements are stored as integer millimetres and shown in the
/// unit the customer picked. Display values are rounded to what a tape is
/// read to (¼ inch, ½ cm); the stored mm only changes when the customer
/// edits the number, so switching units back and forth never drifts.
abstract final class Measurements {
  static const double mmPerInch = 25.4;

  /// 864 mm → 34.0 in; 870 mm → 34.25 in; 870 mm → 87.0 cm.
  static double toDisplay(int mm, MeasurementUnit unit) => switch (unit) {
    MeasurementUnit.inch => (mm / mmPerInch * 4).round() / 4,
    MeasurementUnit.cm => (mm / 10 * 2).round() / 2,
  };

  /// What the customer typed, back to stored millimetres.
  static int toMm(double value, MeasurementUnit unit) => switch (unit) {
    MeasurementUnit.inch => (value * mmPerInch).round(),
    MeasurementUnit.cm => (value * 10).round(),
  };

  /// 34.0 → "34", 34.5 → "34.5", 34.25 → "34.25".
  static String format(double value) {
    final s = value.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// [mm] shown in [unit] with its label: "34.25 in".
  static String display(int mm, MeasurementUnit unit, AppLocalizations l10n) =>
      '${format(toDisplay(mm, unit))} ${unit.label(l10n)}';
}
