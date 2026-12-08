import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// One step of a to-do list such as "set up your shop", for a
/// [SettingsGroup]: a done / to-do mark, the title, an optional detail under
/// it ("3 of 5", "Optional"), and a chevron when it opens something.
///
/// Never colour-only: done is a ticked circle, to do an empty ring, and
/// TalkBack hears [stateLabel] ("Done" / "To do") with the title.
class ChecklistTile extends StatelessWidget {
  const new({required this.title, required this.done, required this.stateLabel, this.detail, this.onTap, super.key});

  final String title;
  final bool done;

  /// Localised "Done" or "To do".
  final String stateLabel;
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.card, vertical: AppSpacing.s12),
        child: Row(
          children: [
            Icon(done ? AppIcons.checkCircle : AppIcons.radioOff, size: 22, color: done ? c.success : c.ink3),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.body.copyWith(color: done ? c.ink2 : c.ink, fontWeight: FontWeight.w500),
                  ),
                  if (detail != null) Text(detail!, style: t.bodySm.copyWith(color: c.ink2)),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.s4),
              Icon(AppIcons.chevronRight, size: 20, color: c.ink3),
            ],
          ],
        ),
      ),
    );
    // Its own stop for TalkBack, even when it doesn't open anything.
    return Semantics(
      container: true,
      button: onTap != null,
      label: [title, stateLabel, ?detail].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
