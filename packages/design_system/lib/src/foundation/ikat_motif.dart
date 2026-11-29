import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The one textile motif: a Bomkai temple border (gold) framing a row of
/// stepped ikat lozenges (maroon). Accent only — splash, onboarding, empty
/// states, top of partner profile, photo placeholders. Never behind text.
///
/// Opacity is baked into the paint colour (no Opacity widget, no saveLayer)
/// so it stays cheap on low-end GPUs.
class IkatMotif extends StatelessWidget {
  const new({this.opacity = 0.06, this.borders = true, super.key});

  /// 0.04–0.06 per the brief; placeholders may go a little stronger.
  final double opacity;

  /// Draw the temple borders top and bottom.
  final bool borders;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _IkatPainter(
          lozenge: c.primary.withValues(alpha: opacity),
          border: c.accent.withValues(alpha: (opacity * 2).clamp(0, 1)),
          borders: borders,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _IkatPainter extends CustomPainter {
  new({required this.lozenge, required this.border, required this.borders});

  final Color lozenge;
  final Color border;
  final bool borders;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = (size.height / 6).clamp(10.0, 28.0);
    final fill = Paint()..color = lozenge;
    final line = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Stepped ikat lozenges along the middle: each diamond's edge is a
    // staircase, like a resist-dyed thread blur.
    final cy = size.height / 2;
    final w = unit * 2.2;
    for (var x = -w / 2; x < size.width + w; x += w) {
      canvas.drawPath(_steppedDiamond(Offset(x, cy), w / 2, unit * 0.85, 5), fill);
    }

    if (!borders) return;
    // Bomkai temple border: a row of small triangles on a rule, top and bottom.
    for (final (y, dir) in [(unit * 0.8, 1.0), (size.height - unit * 0.8, -1.0)]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      final t = unit * 0.6;
      final path = Path();
      for (var x = 0.0; x < size.width; x += t * 1.6) {
        path
          ..moveTo(x, y)
          ..lineTo(x + t * 0.5, y + dir * t * 0.8)
          ..lineTo(x + t, y);
      }
      canvas.drawPath(path, line);
    }
  }

  Path _steppedDiamond(Offset c, double halfW, double halfH, int steps) {
    final p = Path();
    final dx = halfW / steps;
    final dy = halfH / steps;
    // Walk the outline clockwise as a staircase.
    p.moveTo(c.dx, c.dy - halfH);
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(dx, 0)
        ..relativeLineTo(0, dy);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(0, dy)
        ..relativeLineTo(-dx, 0);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(-dx, 0)
        ..relativeLineTo(0, -dy);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(0, -dy)
        ..relativeLineTo(dx, 0);
    }
    return p..close();
  }

  @override
  bool shouldRepaint(_IkatPainter old) =>
      old.lozenge != lozenge || old.border != border || old.borders != borders;
}
