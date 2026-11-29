import 'package:material_ui/material_ui.dart';

/// Colour tokens. Values come from docs/sections/SECTION_1.md §1.2.
///
/// Light values are pinned by the brief. Derived values (status soft tints,
/// dark ink3, dark status colours, dark soft tints) are verified in
/// `test/design/contrast_test.dart` and recorded in docs/DECISIONS.md.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const new({
    required this.bg,
    required this.surface,
    required this.surfaceSunken,
    required this.border,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.info,
    required this.infoSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.shadow,
    required this.scrim,
  });

  /// Warm ivory canvas.
  final Color bg;

  /// Cards, sheets, inputs.
  final Color surface;

  /// Grouped list backgrounds, skeleton base.
  final Color surfaceSunken;

  /// Hairline dividers and input borders. Decorative only.
  final Color border;

  /// Primary text and headings.
  final Color ink;

  /// Secondary text and labels.
  final Color ink2;

  /// Tertiary text, placeholders, timestamps.
  final Color ink3;

  /// Sambalpuri maroon: primary buttons, active tabs, key links, selected chips.
  final Color primary;

  /// Text and icons on [primary].
  final Color onPrimary;

  /// Selected chip background, maroon-tinted surfaces.
  final Color primarySoft;

  /// Kansa gold. Decorative only: stars, motifs, badge icons. Never body text.
  final Color accent;

  /// Gold when it must be text.
  final Color accentText;

  /// Badge backgrounds, highlight banners. Use [ink] text on it.
  final Color accentSoft;

  /// Ikat indigo: info, "in progress".
  final Color info;
  final Color infoSoft;

  /// Ready, completed, verified.
  final Color success;
  final Color successSoft;

  /// Due soon, revised date.
  final Color warning;
  final Color warningSoft;

  /// Errors, overdue, destructive.
  final Color error;
  final Color errorSoft;

  /// Colour of the single soft shadow token.
  final Color shadow;

  /// Modal barrier.
  final Color scrim;

  static const AppColors light = AppColors(
    bg: Color(0xFFFAF6EF),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF3EDE4),
    border: Color(0xFFE5DDD2),
    ink: Color(0xFF1F1A17),
    ink2: Color(0xFF5A524B),
    ink3: Color(0xFF6F655C),
    primary: Color(0xFF7B1E2E),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFF4E4E2),
    accent: Color(0xFFA67C2E),
    accentText: Color(0xFF8A6420),
    accentSoft: Color(0xFFF3E7CF),
    info: Color(0xFF24365A),
    infoSoft: Color(0xFFE9EBEE),
    success: Color(0xFF2E6A4C),
    successSoft: Color(0xFFEAF0ED),
    warning: Color(0xFF8F5A00),
    warningSoft: Color(0xFFF4EEE6),
    error: Color(0xFFB42318),
    errorSoft: Color(0xFFF8E9E8),
    shadow: Color(0x0F1F1A17),
    scrim: Color(0x661F1A17),
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF151210),
    surface: Color(0xFF1F1A17),
    surfaceSunken: Color(0xFF191513),
    border: Color(0xFF3A322C),
    ink: Color(0xFFF3EDE4),
    ink2: Color(0xFFB8AEA3),
    ink3: Color(0xFF8C847B),
    primary: Color(0xFFE59AA3),
    onPrimary: Color(0xFF151210),
    primarySoft: Color(0xFF3F2E2D),
    accent: Color(0xFFD9B26A),
    accentText: Color(0xFFD9B26A),
    accentSoft: Color(0xFF392F23),
    info: Color(0xFF9DB0D8),
    infoSoft: Color(0xFF312F32),
    success: Color(0xFF7DC2A0),
    successSoft: Color(0xFF2C322A),
    warning: Color(0xFFE2B25E),
    warningSoft: Color(0xFF3A2F21),
    error: Color(0xFFF2968C),
    errorSoft: Color(0xFF3D2B27),
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceSunken,
    Color? border,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? accent,
    Color? accentText,
    Color? accentSoft,
    Color? info,
    Color? infoSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? shadow,
    Color? scrim,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      accentText: accentText ?? this.accentText,
      accentSoft: accentSoft ?? this.accentSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      shadow: shadow ?? this.shadow,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      border: l(border, other.border),
      ink: l(ink, other.ink),
      ink2: l(ink2, other.ink2),
      ink3: l(ink3, other.ink3),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      accentSoft: l(accentSoft, other.accentSoft),
      info: l(info, other.info),
      infoSoft: l(infoSoft, other.infoSoft),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft),
      shadow: l(shadow, other.shadow),
      scrim: l(scrim, other.scrim),
    );
  }
}
