import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Wrap a loading region once. Every skeleton primitive inside pulses in
/// step from one controller (one ticker, not one per line). With reduced
/// motion the pulse stops and the shapes stay still.
class SkeletonScope extends StatefulWidget {
  const new({required this.child, required this.semanticLabel, super.key});

  final Widget child;

  /// e.g. "Loading shops". Children are hidden from TalkBack.
  final String semanticLabel;

  @override
  State<SkeletonScope> createState() => _SkeletonScopeState();
}

class _SkeletonScopeState extends State<SkeletonScope> with SingleTickerProviderStateMixin {
  /// A slow breath, not a flicker.
  static const _period = Duration(milliseconds: 1400);

  late final AnimationController _pulse = AnimationController(vsync: this, duration: _period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context).reduced) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      excludeSemantics: true,
      child: _SkeletonPulse(
        animation: CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
        child: widget.child,
      ),
    );
  }
}

class _SkeletonPulse extends InheritedWidget {
  const new({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_SkeletonPulse old) => old.animation != animation;
}

/// A rounded block. Base for every other skeleton shape.
class SkeletonBox extends StatelessWidget {
  const new({this.width, this.height = 12, this.borderRadius = AppRadius.smAll, super.key});

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pulse = context.dependOnInheritedWidgetOfExactType<_SkeletonPulse>()?.animation;
    Widget box(double t) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: Color.lerp(c.surfaceSunken, c.border, t), borderRadius: borderRadius),
    );
    if (pulse == null) return box(0);
    // Only the colour repaints; layout never changes.
    return RepaintBoundary(
      child: AnimatedBuilder(animation: pulse, builder: (_, _) => box(pulse.value)),
    );
  }
}

/// One line of text. [widthFactor] of the available width.
class SkeletonLine extends StatelessWidget {
  const new({this.widthFactor = 1, this.height = 12, super.key});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: SkeletonBox(height: height, borderRadius: AppRadius.fullAll),
    );
  }
}

/// The shape of a row PartnerCard: photo, name, area, price, date.
class SkeletonCard extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 96, height: 120, borderRadius: AppRadius.mdAll),
          SizedBox(width: AppSpacing.s16 - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: AppSpacing.s4),
                SkeletonLine(widthFactor: 0.8, height: 14),
                SizedBox(height: AppSpacing.s8),
                SkeletonLine(widthFactor: 0.55),
                SizedBox(height: AppSpacing.s20),
                SkeletonLine(widthFactor: 0.35),
                SizedBox(height: AppSpacing.s8),
                SkeletonLine(widthFactor: 0.6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [count] skeleton cards with list spacing, inside its own [SkeletonScope].
class SkeletonList extends StatelessWidget {
  const new({required this.semanticLabel, this.count = 3, super.key});

  final String semanticLabel;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SkeletonScope(
      semanticLabel: semanticLabel,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[if (i > 0) const SizedBox(height: AppSpacing.s12), const SkeletonCard()],
        ],
      ),
    );
  }
}
