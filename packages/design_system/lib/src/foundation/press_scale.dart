import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Scales its child to [AppMotion.pressScale] while pressed (micro, ease-out).
///
/// Mobile has no hover, so this is the press feedback the web skills describe
/// for :active. With "remove animations" on, the scale snaps without tweening.
/// It never consumes the tap: the wrapped control still handles it.
class PressScale extends StatefulWidget {
  const new({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    // The finger can lift after the widget is gone: a fling that starts on a
    // card scrolls it out of a lazy list before the pointer-up arrives.
    if (!mounted || !widget.enabled || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? AppMotion.pressScale : 1,
        duration: _down ? motion.micro : motion.exitFor(motion.micro),
        curve: AppMotion.microCurve,
        child: widget.child,
      ),
    );
  }
}
