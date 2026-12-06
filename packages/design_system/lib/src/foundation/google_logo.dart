import 'package:material_ui/material_ui.dart';

/// Google's "G" for the "Continue with Google" button. Google's branding
/// rules require the standard four-colour mark, unaltered, so its colours
/// are the one sanctioned exception to "theme tokens only"
/// (docs/DECISIONS.md, 2026-12-06). Path data: Google's 48 × 48 sign-in
/// button logo.
class GoogleLogo extends StatelessWidget {
  const new({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const _GooglePainter()),
  );
}

class _GooglePainter extends CustomPainter {
  const new();

  static final _parts = <(Color, Path)>[
    (
      const Color(0xFFEA4335),
      svgPath(
        'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22'
        ' l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z',
      ),
    ),
    (
      const Color(0xFF4285F4),
      svgPath(
        'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6'
        ' c4.51-4.18 7.09-10.36 7.09-17.65z',
      ),
    ),
    (
      const Color(0xFFFBBC05),
      svgPath(
        'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24'
        ' c0 3.88.92 7.54 2.56 10.78l7.97-6.19z',
      ),
    ),
    (
      const Color(0xFF34A853),
      svgPath(
        'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91'
        ' l-7.98 6.19C6.51 42.62 14.62 48 24 48z',
      ),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 48, size.height / 48);
    for (final (color, path) in _parts) {
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GooglePainter old) => false;
}

/// A small SVG path-data reader: M/m, L/l, H/h, V/v, C/c, S/s, Z/z with
/// implicit repeats. Enough for simple logo paths; not a general SVG parser.
@visibleForTesting
Path svgPath(String d) {
  final tokens = RegExp(r'[MmLlHhVvCcSsZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?').allMatches(d).map((m) => m[0]!);
  final it = tokens.toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var x = 0.0;
  var y = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  double? lastC2x;
  double? lastC2y;
  double n() => double.parse(it[i++]);
  bool isNum() => i < it.length && !RegExp('[A-Za-z]').hasMatch(it[i]);

  while (i < it.length) {
    if (!isNum()) cmd = it[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0;
    final oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        startX = x;
        startY = y;
        path.moveTo(x, y);
        cmd = rel ? 'l' : 'L'; // following pairs are line-tos
        lastC2x = null;
      case 'L':
        x = ox + n();
        y = oy + n();
        path.lineTo(x, y);
        lastC2x = null;
      case 'H':
        x = ox + n();
        path.lineTo(x, y);
        lastC2x = null;
      case 'V':
        y = oy + n();
        path.lineTo(x, y);
        lastC2x = null;
      case 'C':
        final x1 = ox + n();
        final y1 = oy + n();
        final x2 = ox + n();
        final y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastC2x = x2;
        lastC2y = y2;
      case 'S':
        // First control point mirrors the previous curve's second one.
        final x1 = lastC2x == null ? x : 2 * x - lastC2x;
        final y1 = lastC2y == null || lastC2x == null ? y : 2 * y - lastC2y;
        final x2 = ox + n();
        final y2 = oy + n();
        x = ox + n();
        y = oy + n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastC2x = x2;
        lastC2y = y2;
      case 'Z':
        path.close();
        x = startX;
        y = startY;
        lastC2x = null;
      default:
        throw FormatException('unsupported path command $cmd');
    }
  }
  return path;
}
