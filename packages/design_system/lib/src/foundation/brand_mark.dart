import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// The Dwaartak symbol, "B5 · The Open Threshold" (brand guide §4): a double
/// doorway arch, a thread that runs under it and ends in a curl, and a small
/// Kansa-gold diamond. Paths are the brand package's vector
/// (`app_icon_splash_layers/dwaartak_adaptive_foreground.svg`, viewBox
/// 200 × 190), drawn in code so they stay sharp at every size. App icons and
/// splash images are rendered from this painter
/// (`packages/design_system/test/tool/brand_assets_test.dart`).
///
/// Colours: maroon + gold on light, rose + light gold on dark (the package's
/// dark splash). Never recolour beyond the guide's approved variants.
/// Minimum size 24 dp.
class BrandMark extends StatelessWidget {
  const new({this.size = 96, this.color, this.accentColor, super.key});

  final double size;

  /// The arches and thread. Defaults to the theme's primary.
  final Color? color;

  /// The diamond. Defaults to the theme's gold accent.
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: BrandMarkPainter(color: color ?? c.primary, accent: accentColor ?? c.accent),
      ),
    );
  }
}

class BrandMarkPainter extends CustomPainter {
  const new({required this.color, required this.accent});

  final Color color;
  final Color accent;

  /// The artwork's coordinate box.
  static const Size viewBox = Size(200, 190);

  static final Path outerArch = Path()
    ..moveTo(45, 151)
    ..lineTo(45, 76)
    ..cubicTo(45, 48, 68, 29, 100, 12)
    ..cubicTo(132, 29, 155, 48, 155, 76)
    ..lineTo(155, 119);

  static final Path innerArch = Path()
    ..moveTo(65, 147)
    ..lineTo(65, 83)
    ..cubicTo(65, 62, 80, 48, 100, 36)
    ..cubicTo(120, 48, 135, 62, 135, 83)
    ..lineTo(135, 126);

  static final Path thread = Path()
    ..moveTo(24, 151)
    ..cubicTo(44, 168, 66, 159, 87, 145)
    ..cubicTo(108, 131, 126, 117, 145, 119)
    ..cubicTo(165, 121, 174, 136, 165, 151)
    ..cubicTo(157, 165, 138, 164, 132, 151)
    ..cubicTo(127, 140, 135, 130, 146, 131)
    ..cubicTo(154, 132, 158, 139, 155, 146);

  static final Path diamond = Path()
    ..moveTo(100, 62)
    ..lineTo(113, 75)
    ..lineTo(100, 88)
    ..lineTo(87, 75)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    // Fit the 200 × 190 artwork, centred, inside the square.
    final scale = (size.width / viewBox.width).clamp(0.0, size.height / viewBox.height);
    canvas
      ..save()
      ..translate((size.width - viewBox.width * scale) / 2, (size.height - viewBox.height * scale) / 2)
      ..scale(scale);
    Paint stroke(double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(outerArch, stroke(7))
      ..drawPath(innerArch, stroke(5.5))
      ..drawPath(thread, stroke(6))
      ..drawPath(diamond, Paint()..color = accent)
      ..restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter old) => old.color != color || old.accent != accent;
}

/// The name lockup. Latin "Dwaartak" is set in Fraunces; the Odia (ଦ୍ୱାରତକ)
/// and Hindi (द्वारतक) lockups use Noto Sans Oriya / Devanagari with no
/// tracking (brand guide §4, §6). Pass the name for the app language
/// (`l10n.brandName`); the font follows the ambient locale.
class Wordmark extends StatelessWidget {
  const new({this.size = 32, this.color, this.text = 'Dwaartak', super.key});

  final double size;
  final Color? color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    final type = AppTypography.forLocale(locale, ink: color ?? c.ink);
    final indic = type.script.isIndic;
    // Display tracking is -0.5 px at 32 sp in the guide: scale it with size.
    final style = type.display.copyWith(
      fontSize: size,
      height: indic ? 1.4 : 1.1,
      letterSpacing: indic ? 0 : -0.5 * size / 32,
    );
    return Semantics(
      label: text,
      header: true,
      excludeSemantics: true,
      child: Text(text, textScaler: TextScaler.noScaling, style: style),
    );
  }
}
