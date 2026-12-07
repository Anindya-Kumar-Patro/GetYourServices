import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Heart button that saves a shop (or later a work photo). Outline when not
/// saved; filled maroon when saved, with a short settle-in so the change is
/// felt. Removing snaps back without motion. 48 dp target, announced as a
/// toggle with its state.
///
/// The caller owns [saved] and updates it at once on tap (optimistic), then
/// rolls back if the save fails.
class SaveToggle extends StatelessWidget {
  const new({
    required this.saved,
    required this.onChanged,
    required this.saveLabel,
    required this.savedLabel,
    this.size = 22,
    super.key,
  });

  final bool saved;

  /// Called with the new value. Null disables the button.
  final ValueChanged<bool>? onChanged;

  /// "Save shop": what tapping does while not saved.
  final String saveLabel;

  /// "Saved": the state while saved; tapping removes it.
  final String savedLabel;

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final motion = AppMotion.of(context);
    final label = saved ? savedLabel : saveLabel;
    final onTap = onChanged == null ? null : () => onChanged!(!saved);
    final outline = Icon(AppIcons.heart, size: size, color: saved ? c.primary : c.ink2);
    final icon = saved
        // Keyed so each new save replays the settle-in from 0.8.
        ? TweenAnimationBuilder<double>(
            key: const ValueKey('saved'),
            tween: Tween(begin: 0.8, end: 1),
            duration: motion.standard,
            curve: AppMotion.microCurve,
            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(size: Size.square(size), painter: _HeartFill(c.primary)),
                outline,
              ],
            ),
          )
        : outline;
    return Semantics(
      button: true,
      enabled: onTap != null,
      toggled: saved,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: SizedBox.square(
          dimension: AppSpacing.minTouch,
          child: InkResponse(
            onTap: onTap,
            radius: AppSpacing.minTouch / 2,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// Fills the inside of the Lucide heart (drawn on a 24 × 24 grid), so the
/// stroked outline on top keeps the icon set's line weight.
class _HeartFill extends CustomPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final path = Path()
      ..moveTo(12, 20.4)
      ..cubicTo(12, 20.4, 2.6, 14.6, 2.6, 9.3)
      ..cubicTo(2.6, 6.2, 4.8, 4.1, 7.6, 4.1)
      ..cubicTo(9.5, 4.1, 11, 5.2, 12, 6.6)
      ..cubicTo(13, 5.2, 14.5, 4.1, 16.4, 4.1)
      ..cubicTo(19.2, 4.1, 21.4, 6.2, 21.4, 9.3)
      ..cubicTo(21.4, 14.6, 12, 20.4, 12, 20.4)
      ..close();
    canvas
      ..scale(s)
      ..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HeartFill old) => old.color != color;
}
