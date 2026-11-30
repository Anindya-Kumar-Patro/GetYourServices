import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// A 2 dp ring drawn just outside [child] while something inside it has
/// keyboard / switch-access focus. Touch focus never shows it, and the ring
/// overlays rather than pads, so layout never shifts.
class FocusRing extends StatefulWidget {
  const new({required this.child, this.shape = const StadiumBorder(), super.key});

  final Widget child;
  final OutlinedBorder shape;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_mode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_mode);
    super.dispose();
  }

  void _mode(FocusHighlightMode _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final show = _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (f) => setState(() => _focused = f),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (show)
            Positioned.fill(
              left: -4,
              top: -4,
              right: -4,
              bottom: -4,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: widget.shape.copyWith(side: BorderSide(color: c.primary, width: 2)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
