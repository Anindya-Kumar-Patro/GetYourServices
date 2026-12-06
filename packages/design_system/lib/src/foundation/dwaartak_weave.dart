import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// The Dwaartak Weave (brand guidelines §7): a stepped geometric diamond
/// inspired by Sambalpuri ikat and Bomkai, tiled seamlessly. Two flat
/// colours only — the page background and `primarySoft` — so it stays at the
/// guide's 5–12 % visual prominence without opacity tricks. No gradients,
/// shadows or extra colours. Use on empty states and other quiet surfaces,
/// never behind text.
///
/// One tile is [tile] logical pixels square (the guide's 160 px by default).
/// Painted directly (no saveLayer), so it is cheap on low-end GPUs.
class DwaartakWeave extends StatelessWidget {
  const new({this.tile = 160, super.key});

  final double tile;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: WeavePainter(base: c.bg, motif: c.primarySoft, tile: tile),
        size: Size.infinite,
      ),
    );
  }
}

class WeavePainter extends CustomPainter {
  const new({required this.base, required this.motif, required this.tile});

  final Color base;
  final Color motif;
  final double tile;

  /// A diamond centred on [c] whose edges are staircases of [steps] steps.
  static Path steppedDiamond(Offset c, double half, int steps) {
    final s = half / steps;
    final p = Path()..moveTo(c.dx, c.dy - half);
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(s, 0)
        ..relativeLineTo(0, s);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(0, s)
        ..relativeLineTo(-s, 0);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(-s, 0)
        ..relativeLineTo(0, -s);
    }
    for (var i = 0; i < steps; i++) {
      p
        ..relativeLineTo(0, -s)
        ..relativeLineTo(s, 0);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = base);
    final fill = Paint()..color = motif;
    final hole = Paint()..color = base;
    // Per tile: a large stepped diamond with a stepped "eye" cut out and a
    // solid centre, plus a small diamond on each tile corner. Corners are
    // shared with the neighbouring tiles, so the repeat is seamless.
    final u = tile / 20; // grid unit: 8 px at 160
    for (var y = 0.0; y < size.height + tile; y += tile) {
      for (var x = 0.0; x < size.width + tile; x += tile) {
        final c = Offset(x + tile / 2, y + tile / 2);
        canvas
          ..drawPath(steppedDiamond(c, u * 7, 7), fill)
          ..drawPath(steppedDiamond(c, u * 4, 4), hole)
          ..drawPath(steppedDiamond(c, u * 1, 1), fill)
          ..drawPath(steppedDiamond(Offset(x, y), u * 2, 2), fill);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WeavePainter old) => old.base != base || old.motif != motif || old.tile != tile;
}
