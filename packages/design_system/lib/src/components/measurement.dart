import 'package:flutter/services.dart';
import 'package:gys_design_system/src/components/app_text_field.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// One body measurement, typed in the unit the customer chose.
///
/// Unit-agnostic on purpose: the caller converts to and from stored
/// millimetres (packages/l10n) and passes the range in display units.
/// A value outside [min]–[max] is flagged, not blocked: bodies vary, so
/// the error asks the customer to check rather than refusing the number.
class MeasurementField extends StatefulWidget {
  const new({
    required this.label,
    required this.unitLabel,
    required this.min,
    required this.max,
    required this.rangeError,
    this.value,
    this.helper,
    this.decimals = 1,
    this.focusNode,
    this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// e.g. "Bust".
  final String label;

  /// e.g. "in" or "cm".
  final String unitLabel;
  final double min;
  final double max;

  /// e.g. "Usually 28–48 in. Check the tape and try again."
  final String rangeError;

  /// In display units.
  final double? value;

  /// e.g. "Around the fullest part".
  final String? helper;
  final int decimals;
  final FocusNode? focusNode;

  /// Null when empty or unreadable.
  final ValueChanged<double?>? onChanged;
  final bool enabled;

  @override
  State<MeasurementField> createState() => _MeasurementFieldState();
}

class _MeasurementFieldState extends State<MeasurementField> {
  late final TextEditingController _text = TextEditingController(text: _format(widget.value));

  String _format(double? v) {
    if (v == null) return '';
    final s = v.toStringAsFixed(widget.decimals);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  double? get _parsed => double.tryParse(_text.text);

  bool get _outOfRange {
    final v = _parsed;
    return v != null && (v < widget.min || v > widget.max);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      controller: _text,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      helper: widget.helper,
      error: _outOfRange ? widget.rangeError : null,
      suffixText: widget.unitLabel,
      keyboardType: TextInputType.numberWithOptions(decimal: widget.decimals > 0),
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(widget.decimals > 0 ? '^\\d{0,3}(\\.\\d{0,${widget.decimals}})?' : r'^\d{0,3}'),
        ),
      ],
      onChanged: (_) {
        setState(() {});
        widget.onChanged?.call(_parsed);
      },
    );
  }
}

/// A point on the [BodyDiagram], placed in fractions of its box.
@immutable
class BodyHotspot {
  const new({required this.id, required this.label, required this.position, this.done = false});

  final String id;

  /// e.g. "Bust". Also the TalkBack label.
  final String label;

  /// (0,0) top-left … (1,1) bottom-right of the diagram.
  final Offset position;

  /// A value has been entered.
  final bool done;
}

/// A tailor's dress form with tappable points. Tapping a point selects it;
/// the caller focuses the matching [MeasurementField].
///
/// Section 1 draws a static placeholder form; real front/back artwork for
/// each garment comes later.
class BodyDiagram extends StatelessWidget {
  const new({
    required this.hotspots,
    required this.onSelect,
    required this.semanticLabel,
    this.selectedId,
    this.height = 320,
    super.key,
  });

  final List<BodyHotspot> hotspots;
  final ValueChanged<String> onSelect;
  final String? selectedId;

  /// e.g. "Measurement points".
  final String semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final m = AppMotion.of(context);
    return Semantics(
      label: semanticLabel,
      container: true,
      child: SizedBox(
        height: height,
        child: AspectRatio(
          aspectRatio: 0.62,
          child: LayoutBuilder(
            builder: (context, box) {
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DressFormPainter(fill: c.surfaceSunken, line: c.ink3, stand: c.border),
                    ),
                  ),
                  for (final (i, h) in hotspots.indexed)
                    Positioned(
                      left: h.position.dx * box.maxWidth - AppSpacing.minTouch / 2,
                      top: h.position.dy * box.maxHeight - AppSpacing.minTouch / 2,
                      child: Semantics(
                        button: true,
                        selected: h.id == selectedId,
                        label: h.label,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelect(h.id),
                          child: SizedBox.square(
                            dimension: AppSpacing.minTouch,
                            child: Center(
                              child: AnimatedContainer(
                                duration: m.micro,
                                curve: AppMotion.microCurve,
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: h.id == selectedId ? c.primary : (h.done ? c.successSoft : c.surface),
                                  border: Border.all(
                                    color: h.id == selectedId ? c.primary : (h.done ? c.success : c.ink3),
                                    width: 1.5,
                                  ),
                                ),
                                child: h.done && h.id != selectedId
                                    ? Icon(AppIcons.check, size: 16, color: c.success)
                                    : MediaQuery.withNoTextScaling(
                                        child: Text(
                                          '${i + 1}',
                                          style: AppTypography.tabular(t.caption).copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: h.id == selectedId ? c.onPrimary : c.ink,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A plain dress form: neck, shoulders, bust, waist, hip, on a stand.
class _DressFormPainter extends CustomPainter {
  new({required this.fill, required this.line, required this.stand});

  final Color fill;
  final Color line;
  final Color stand;

  @override
  void paint(Canvas canvas, Size s) {
    double x(double f) => s.width * f;
    double y(double f) => s.height * f;

    final body = Path()
      ..moveTo(x(0.42), y(0.04))
      ..lineTo(x(0.58), y(0.04))
      ..lineTo(x(0.58), y(0.10))
      // right shoulder
      ..cubicTo(x(0.70), y(0.11), x(0.86), y(0.13), x(0.88), y(0.20))
      ..cubicTo(x(0.89), y(0.24), x(0.82), y(0.26), x(0.80), y(0.30))
      // bust → waist → hip, right side
      ..cubicTo(x(0.83), y(0.36), x(0.80), y(0.42), x(0.72), y(0.50))
      ..cubicTo(x(0.70), y(0.54), x(0.76), y(0.60), x(0.82), y(0.68))
      ..cubicTo(x(0.84), y(0.72), x(0.80), y(0.75), x(0.74), y(0.76))
      ..lineTo(x(0.26), y(0.76))
      // left side, mirrored
      ..cubicTo(x(0.20), y(0.75), x(0.16), y(0.72), x(0.18), y(0.68))
      ..cubicTo(x(0.24), y(0.60), x(0.30), y(0.54), x(0.28), y(0.50))
      ..cubicTo(x(0.20), y(0.42), x(0.17), y(0.36), x(0.20), y(0.30))
      ..cubicTo(x(0.18), y(0.26), x(0.11), y(0.24), x(0.12), y(0.20))
      ..cubicTo(x(0.14), y(0.13), x(0.30), y(0.11), x(0.42), y(0.10))
      ..close();

    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;
    final standPaint = Paint()
      ..color = stand
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Stand: pole and tripod foot, drawn under the form.
    canvas
      ..drawLine(Offset(x(0.5), y(0.76)), Offset(x(0.5), y(0.95)), standPaint)
      ..drawLine(Offset(x(0.5), y(0.95)), Offset(x(0.34), y(0.99)), standPaint)
      ..drawLine(Offset(x(0.5), y(0.95)), Offset(x(0.66), y(0.99)), standPaint)
      ..drawPath(body, Paint()..color = fill)
      ..drawPath(body, stroke);

    // A centre-front seam, like the tape line on a real form.
    final seam = Paint()
      ..color = line.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var f = 0.12; f < 0.75; f += 0.03) {
      canvas.drawLine(Offset(x(0.5), y(f)), Offset(x(0.5), y(f + 0.015)), seam);
    }
  }

  @override
  bool shouldRepaint(_DressFormPainter old) => old.fill != fill || old.line != line || old.stand != stand;
}
