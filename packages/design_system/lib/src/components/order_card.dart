import 'package:gys_design_system/src/components/status.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A live order: what, where, how far along, and when it will be ready.
///
/// Used as the first thing on home for returning customers, and in the
/// Orders list. The step track shows real progress through the order's
/// state machine (step [stepsDone] of [stepsTotal]); it is state, not
/// decoration.
class OrderCard extends StatelessWidget {
  const new({
    required this.title,
    required this.shopName,
    required this.statusLabel,
    required this.statusTone,
    required this.readyLabel,
    required this.stepsDone,
    required this.stepsTotal,
    this.progressLabel,
    this.revised = false,
    this.onTap,
    super.key,
  });

  /// e.g. "Blouse".
  final String title;
  final String shopName;
  final String statusLabel;
  final StatusTone statusTone;

  /// e.g. "Ready by Tue, 9 Dec".
  final String readyLabel;

  /// The ready date was revised; shown with the warning tone.
  final bool revised;

  final int stepsDone;
  final int stepsTotal;

  /// Localised "Step 4 of 7", read by TalkBack.
  final String? progressLabel;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    return Semantics(
      button: onTap != null,
      label: [title, shopName, statusLabel, ?progressLabel, readyLabel].join(', '),
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null,
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.card,
                AppSpacing.s12 + 2,
                AppSpacing.s8,
                AppSpacing.s12 + 2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(title, style: t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            StatusPill(label: statusLabel, tone: statusTone),
                          ],
                        ),
                        // Shop on its own line: joined to the title with a dot,
                        // it broke badly once text was large.
                        Text(
                          shopName,
                          style: t.bodySm.copyWith(color: c.ink2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        _StepTrack(done: stepsDone, total: stepsTotal, colors: c),
                        const SizedBox(height: AppSpacing.s8 + 2),
                        ReadyDateBadge(label: readyLabel, revised: revised, compact: true),
                      ],
                    ),
                  ),
                  if (onTap != null) Icon(AppIcons.chevronRight, size: 20, color: c.ink3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepTrack extends StatelessWidget {
  const new({required this.done, required this.total, required this.colors});

  final int done;
  final int total;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i < done ? colors.primary : colors.border,
                borderRadius: AppRadius.fullAll,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
