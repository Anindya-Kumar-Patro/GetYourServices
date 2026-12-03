import 'package:material_ui/material_ui.dart';

/// Spacing scale in dp (docs/sections/SECTION_1.md §1.4).
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const new();

  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s56 = 56;

  /// Screen side padding.
  static const double screen = s20;

  /// Card inner padding.
  static const double card = s16;

  /// Gap between page sections.
  static const double section = s32;

  /// Widest a single-column list or form gets; centred beyond that, so a
  /// settings row doesn't stretch across a landscape phone or tablet.
  static const double contentMaxWidth = 600;

  /// Minimum touch target, whatever the visual size.
  static const double minTouch = 48;

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(covariant AppSpacing? other, double t) => this;
}

/// Corner radii.
@immutable
class AppRadius extends ThemeExtension<AppRadius> {
  const new();

  /// Chips, inputs.
  static const double sm = 8;

  /// Cards.
  static const double md = 14;

  /// Sheets, large cards, image tiles.
  static const double lg = 20;

  /// Pills, avatars.
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));

  @override
  AppRadius copyWith() => this;

  @override
  AppRadius lerp(covariant AppRadius? other, double t) => this;
}

/// The one soft shadow token. Prefer no shadow: surface vs bg + hairline.
abstract final class AppElevation {
  static List<BoxShadow> soft(Color shadow) => [BoxShadow(color: shadow, offset: const Offset(0, 6), blurRadius: 24)];
}

/// Motion tokens (docs/sections/SECTION_1.md §1.5), translated from the
/// web-oriented design skills: CSS cubic-bezier → [Cubic].
@immutable
class AppMotion extends ThemeExtension<AppMotion> {
  const new({this.reduced = false});

  /// When true every duration collapses to zero; movement becomes instant.
  final bool reduced;

  static const Duration _micro = Duration(milliseconds: 120);
  static const Duration _standard = Duration(milliseconds: 200);
  static const Duration _emphasis = Duration(milliseconds: 280);

  /// Press states, toggles, checkbox.
  static const Curve microCurve = Cubic(0.23, 1, 0.32, 1);

  /// Chips, tabs, small reveals.
  static const Curve standardCurve = Cubic(0.2, 0, 0, 1);

  /// Bottom sheets, dialogs, page-level reveals (drawer curve).
  static const Curve emphasisCurve = Cubic(0.32, 0.72, 0, 1);

  /// Drag-to-dismiss spring for sheets.
  /// One skeleton shimmer cycle. A slow loop, not a transition, so it sits
  /// outside the 300 ms rule; it stops entirely with reduced motion.
  static const Duration shimmerPeriod = Duration(milliseconds: 1400);

  /// Shortest time the start-up splash stays up, so it reads as a moment
  /// rather than a flicker.
  static const Duration splashMinimum = Duration(milliseconds: 900);

  static const SpringDescription sheetSpring = SpringDescription(mass: 1, stiffness: 400, damping: 36);

  /// Scale applied while a tappable is pressed.
  static const double pressScale = 0.97;

  Duration get micro => reduced ? Duration.zero : _micro;
  Duration get standard => reduced ? Duration.zero : _standard;
  Duration get emphasis => reduced ? Duration.zero : _emphasis;

  /// Exits run at ~80% of their entrance.
  Duration exitFor(Duration entrance) => entrance * 0.8;

  /// Motion for [context], honouring the system "remove animations" setting.
  // Flutter convention: X.of(context) lookups are static methods.
  // ignore: prefer_constructors_over_static_methods
  static AppMotion of(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return reduced ? const AppMotion(reduced: true) : const AppMotion();
  }

  @override
  AppMotion copyWith({bool? reduced}) => AppMotion(reduced: reduced ?? this.reduced);

  @override
  AppMotion lerp(covariant AppMotion? other, double t) => t < 0.5 ? this : (other ?? this);
}
