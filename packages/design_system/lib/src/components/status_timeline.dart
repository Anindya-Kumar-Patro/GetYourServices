import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

enum TimelineStepState { done, current, upcoming }

@immutable
class TimelineStep {
  const new({required this.label, required this.state, this.dateLabel, this.note, this.revised = false});

  final String label;
  final TimelineStepState state;

  /// e.g. "Mon, 1 Dec · 4:30 PM" or "Ready by Fri, 12 Dec".
  final String? dateLabel;

  /// e.g. the reason a ready date moved.
  final String? note;

  /// Marks a step whose promised date was revised.
  final bool revised;
}

/// Vertical order timeline. The current step is emphasised; a revised date
/// is marked with the warning tone, an icon and its reason.
class StatusTimeline extends StatelessWidget {
  const new({required this.steps, super.key});

  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(step: steps[i], isLast: i == steps.length - 1, colors: c, type: t),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const new({required this.step, required this.isLast, required this.colors, required this.type});

  final TimelineStep step;
  final bool isLast;
  final AppColors colors;
  final AppTypography type;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final done = step.state == TimelineStepState.done;
    final current = step.state == TimelineStepState.current;
    final dotColor = done || current ? c.primary : c.border;

    final dot = Container(
      width: current ? 22 : 18,
      height: current ? 22 : 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? c.primary : c.surface,
        border: Border.all(color: dotColor, width: current ? 6 : 1.5),
      ),
      child: done ? Icon(AppIcons.check, size: 12, color: c.onPrimary) : null,
    );

    return Semantics(
      container: true,
      label: [
        step.label,
        if (done) 'done' else if (current) 'current step',
        ?step.dateLabel,
        ?step.note,
      ].join(', '),
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  const SizedBox(height: 2),
                  dot,
                  if (!isLast)
                    Expanded(
                      child: Container(width: 1.5, color: done ? c.primary : c.border),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      style: (current ? type.h3 : type.body).copyWith(
                        color: step.state == TimelineStepState.upcoming ? c.ink2 : c.ink,
                        fontWeight: current || done ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (step.dateLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            if (step.revised) ...[
                              Icon(AppIcons.dateRevised, size: 14, color: c.warning),
                              const SizedBox(width: AppSpacing.s4),
                            ],
                            Flexible(
                              child: Text(
                                step.dateLabel!,
                                style: AppTypography.tabular(type.bodySm).copyWith(
                                  color: step.revised ? c.warning : c.ink3,
                                  fontWeight: step.revised ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (step.note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s4),
                        child: Text(step.note!, style: type.bodySm.copyWith(color: c.ink2)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
