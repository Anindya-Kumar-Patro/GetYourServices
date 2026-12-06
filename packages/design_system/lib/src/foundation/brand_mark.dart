import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// PLACEHOLDER brand mark until the designer's logo arrives: one stepped
/// ikat lozenge (the motif's own shape) with an ivory eye. App icons and
/// splash images are rendered from this painter
/// (`packages/design_system/test/tool/brand_assets_test.dart`), so swapping
/// the logo means replacing those PNGs, not code.
class BrandMark extends StatelessWidget {
  const new({this.size = 96, this.color, this.eyeColor, super.key});

  final double size;

  /// Defaults to maroon.
  final Color? color;

  /// The inner diamond. Defaults to the background ivory.
  final Color? eyeColor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: BrandMarkPainter(color: color ?? c.primary, eye: eyeColor ?? c.bg),
      ),
    );
  }
}

class BrandMarkPainter extends CustomPainter {
  const new({required this.color, required this.eye});

  final Color color;
  final Color eye;

  /// A diamond whose four edges are staircases of [steps] steps, centred
  /// in [rect] — the blur of resist-dyed ikat threads.
  static Path stepped(Rect rect, int steps) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final hw = rect.width / 2;
    final hh = rect.height / 2;
    final sx = hw / steps;
    final sy = hh / steps;
    // Each edge is a staircase whose corners point outward, so the shape
    // is symmetric on both axes.
    final p = Path()..moveTo(cx, cy - hh);
    // Top → right: across, then down.
    for (var i = 1; i <= steps; i++) {
      p
        ..lineTo(cx + sx * i, cy - hh + sy * (i - 1))
        ..lineTo(cx + sx * i, cy - hh + sy * i);
    }
    // Right → bottom: down, then back.
    for (var i = 1; i <= steps; i++) {
      p
        ..lineTo(cx + hw - sx * (i - 1), cy + sy * i)
        ..lineTo(cx + hw - sx * i, cy + sy * i);
    }
    // Bottom → left: back, then up.
    for (var i = 1; i <= steps; i++) {
      p
        ..lineTo(cx - sx * i, cy + hh - sy * (i - 1))
        ..lineTo(cx - sx * i, cy + hh - sy * i);
    }
    // Left → top: up, then across.
    for (var i = 1; i <= steps; i++) {
      p
        ..lineTo(cx - hw + sx * (i - 1), cy - sy * i)
        ..lineTo(cx - hw + sx * i, cy - sy * i);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas
      ..drawPath(stepped(r, 4), Paint()..color = color)
      ..drawPath(
        stepped(Rect.fromCenter(center: r.center, width: r.width * 0.46, height: r.height * 0.46), 2),
        Paint()..color = eye,
      )
      ..drawPath(
        stepped(Rect.fromCenter(center: r.center, width: r.width * 0.16, height: r.height * 0.16), 1),
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(BrandMarkPainter old) => old.color != color || old.eye != eye;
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
