import 'package:material_ui/material_ui.dart';

/// Font family names, already prefixed for use from inside this package.
abstract final class AppFonts {
  static const _pkg = 'packages/gys_design_system';
  static const fraunces = '$_pkg/Fraunces';
  static const jakarta = '$_pkg/PlusJakartaSans';
  static const oriya = '$_pkg/NotoSansOriya';
  static const devanagari = '$_pkg/NotoSansDevanagari';

  /// Every style falls back through all scripts, so mixed strings such as
  /// "Blouse ବ୍ଲାଉଜ" render each run in the right font.
  static const fallback = <String>[jakarta, oriya, devanagari];
}

/// Which script the UI language is written in. Drives font choice and
/// line-height adjustments (docs/sections/SECTION_1.md §1.3).
enum AppScript {
  latin,
  odia,
  devanagari;

  static AppScript forLocale(Locale locale) => switch (locale.languageCode) {
    'or' => AppScript.odia,
    'hi' => AppScript.devanagari,
    _ => AppScript.latin,
  };

  bool get isIndic => this != AppScript.latin;
}

/// Type scale tokens. Build with [AppTypography.forLocale]; never per widget.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const new({
    required this.display,
    required this.h1,
    required this.h2,
    required this.h3,
    required this.bodyLg,
    required this.body,
    required this.bodySm,
    required this.label,
    required this.title,
    required this.button,
    required this.caption,
    required this.price,
    required this.overline,
    required this.script,
  });

  /// Builds the scale for [locale], coloured with [ink].
  ///
  /// Odia and Devanagari get their Noto face for every role (including
  /// headings: no Indic text is set in Fraunces), line height × 1.2, and
  /// +1 sp on bodySm and caption so stacked vowel signs never clip.
  factory forLocale(Locale locale, {required Color ink}) {
    final script = AppScript.forLocale(locale);
    final indicFamily = switch (script) {
      AppScript.odia => AppFonts.oriya,
      AppScript.devanagari => AppFonts.devanagari,
      AppScript.latin => null,
    };
    final lineFactor = script.isIndic ? 1.2 : 1.0;
    final smallBump = script.isIndic ? 1.0 : 0.0;
    double latin(double px) => script.isIndic ? 0 : px;

    TextStyle style({
      required double size,
      required double line,
      required int weight,
      bool display = false,
      bool tabular = false,
      double letterSpacing = 0,
    }) {
      final family = indicFamily ?? (display ? AppFonts.fraunces : AppFonts.jakarta);
      final variations = <FontVariation>[
        FontVariation.weight(weight.toDouble()),
        if (display && indicFamily == null) ...[
          FontVariation.opticalSize(size),
          // Soft, crafted terminals; WONK off for calm.
          const FontVariation('SOFT', 50),
          const FontVariation('WONK', 0),
        ],
      ];
      return TextStyle(
        fontFamily: family,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: size,
        height: (line * lineFactor) / size,
        leadingDistribution: TextLeadingDistribution.even,
        fontWeight: FontWeight.values.firstWhere((w) => w.value == weight, orElse: () => FontWeight.w400),
        fontVariations: variations,
        fontFeatures: [if (tabular) const FontFeature.tabularFigures()],
        letterSpacing: letterSpacing,
        color: ink,
      );
    }

    return AppTypography(
      script: script,
      // Tracking from the brand tokens (letter_spacing_px); Odia and Hindi
      // never get artificial tracking.
      display: style(size: 32, line: 40, weight: 600, display: true, letterSpacing: latin(-0.5)),
      h1: style(size: 26, line: 34, weight: 600, display: true, letterSpacing: latin(-0.35)),
      h2: style(size: 22, line: 30, weight: 600, display: true, letterSpacing: latin(-0.2)),
      h3: style(size: 18, line: 26, weight: 600),
      bodyLg: style(size: 17, line: 26, weight: 400),
      body: style(size: 15, line: 22, weight: 400),
      bodySm: style(size: 13 + smallBump, line: 20, weight: 400, letterSpacing: latin(0.1)),
      // Brand weights: labels 500, buttons 600, prices 700.
      label: style(size: 14, line: 20, weight: 500),
      title: style(size: 14, line: 20, weight: 600),
      button: style(size: 14, line: 20, weight: 600),
      caption: style(size: 12 + smallBump, line: 16, weight: 500, letterSpacing: latin(0.3)),
      price: style(size: 18, line: 24, weight: 700, tabular: true),
      // Uppercase + tracking is Latin only; see [overlineText].
      overline: style(size: 11, line: 16, weight: 600, letterSpacing: latin(1)),
    );
  }

  final TextStyle display;
  final TextStyle h1;
  final TextStyle h2;
  final TextStyle h3;
  final TextStyle bodyLg;
  final TextStyle body;
  final TextStyle bodySm;

  /// Field labels, chips, tabs: medium (500).
  final TextStyle label;

  /// Short emphasised titles in cards and lists (shop name, order title,
  /// list prices): label size, semibold.
  final TextStyle title;

  /// Button text: semibold (600).
  final TextStyle button;
  final TextStyle caption;
  final TextStyle price;
  final TextStyle overline;

  /// The script this scale was built for.
  final AppScript script;

  /// Overline text is uppercased for Latin only; never for Odia or Hindi.
  String overlineText(String text) => script.isIndic ? text : text.toUpperCase();

  /// Tabular-figure version of any style, for prices, dates and OTP digits.
  static TextStyle tabular(TextStyle s) => s.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static AppTypography of(BuildContext context) => Theme.of(context).extension<AppTypography>()!;

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? h1,
    TextStyle? h2,
    TextStyle? h3,
    TextStyle? bodyLg,
    TextStyle? body,
    TextStyle? bodySm,
    TextStyle? label,
    TextStyle? title,
    TextStyle? button,
    TextStyle? caption,
    TextStyle? price,
    TextStyle? overline,
    AppScript? script,
  }) {
    return AppTypography(
      display: display ?? this.display,
      h1: h1 ?? this.h1,
      h2: h2 ?? this.h2,
      h3: h3 ?? this.h3,
      bodyLg: bodyLg ?? this.bodyLg,
      body: body ?? this.body,
      bodySm: bodySm ?? this.bodySm,
      label: label ?? this.label,
      title: title ?? this.title,
      button: button ?? this.button,
      caption: caption ?? this.caption,
      price: price ?? this.price,
      overline: overline ?? this.overline,
      script: script ?? this.script,
    );
  }

  @override
  AppTypography lerp(covariant AppTypography? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      display: l(display, other.display),
      h1: l(h1, other.h1),
      h2: l(h2, other.h2),
      h3: l(h3, other.h3),
      bodyLg: l(bodyLg, other.bodyLg),
      body: l(body, other.body),
      bodySm: l(bodySm, other.bodySm),
      label: l(label, other.label),
      title: l(title, other.title),
      button: l(button, other.button),
      caption: l(caption, other.caption),
      price: l(price, other.price),
      overline: l(overline, other.overline),
      script: t < 0.5 ? script : other.script,
    );
  }
}
