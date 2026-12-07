import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/text_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic tone of a status. Colour is never the only signal: every tone
/// carries an icon and the caller always supplies a text label.
enum StatusTone { neutral, info, success, warning, error }

extension on StatusTone {
  (Color fg, Color bg) colors(AppColors c) => switch (this) {
    StatusTone.neutral => (c.ink2, c.surfaceSunken),
    StatusTone.info => (c.info, c.infoSoft),
    StatusTone.success => (c.success, c.successSoft),
    StatusTone.warning => (c.warning, c.warningSoft),
    StatusTone.error => (c.error, c.errorSoft),
  };

  IconData get icon => switch (this) {
    StatusTone.neutral => AppIcons.clock,
    StatusTone.info => AppIcons.clock,
    StatusTone.success => AppIcons.checkCircle,
    StatusTone.warning => AppIcons.alert,
    StatusTone.error => AppIcons.error,
  };
}

/// A small pill such as "In progress" or "Ready". Reads as "Status: Ready".
class StatusPill extends StatelessWidget {
  const new({required this.label, required this.tone, this.icon, this.semanticsPrefix = 'Status', super.key});

  final String label;
  final StatusTone tone;

  /// Overrides the tone's default icon.
  final IconData? icon;

  /// Localised "Status" word for TalkBack.
  final String semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final (fg, bg) = tone.colors(c);
    // Large text wraps instead of cutting off the part that matters
    // ("Closed · opens Mon, 10:00 AM").
    final large = isLargeText(context);
    return Semantics(
      label: '$semanticsPrefix: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8 + 2, vertical: AppSpacing.s4),
        decoration: BoxDecoration(color: bg, borderRadius: large ? AppRadius.mdAll : AppRadius.fullAll),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InlineIcon(icon ?? tone.icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.s4 + 2),
            Flexible(
              child: Text(
                label,
                style: t.caption.copyWith(color: fg, fontWeight: FontWeight.w600),
                maxLines: large ? 3 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Ready by Fri, 12 Dec". Maroon on maroon-soft (Variation A); a revised
/// date switches to the warning tone, the revised icon and an explicit
/// "revised" word, so the change is never signalled by colour alone.
class ReadyDateBadge extends StatelessWidget {
  const new({required this.label, this.revised = false, this.revisedLabel, this.compact = false, super.key});

  /// Fully formatted, localised text, e.g. "Ready by Fri, 12 Dec".
  final String label;

  /// The partner moved the date.
  final bool revised;

  /// Localised "revised", appended when [revised] is true.
  final String? revisedLabel;

  /// Inline icon + text with no pill, for cards and lists.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final fg = revised ? c.warning : c.primary;
    final text = revised && revisedLabel != null ? '$label · $revisedLabel' : label;
    // Icon aligned with the first line when the date wraps.
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: InlineIcon.scaled(context, 2)),
          child: InlineIcon(revised ? AppIcons.dateRevised : AppIcons.calendar, size: compact ? 14 : 16, color: fg),
        ),
        SizedBox(width: compact ? AppSpacing.s4 : AppSpacing.s8 - 2),
        Flexible(
          child: Text(
            text,
            style: AppTypography.tabular(t.bodySm).copyWith(color: fg, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
    if (compact) return row;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8 - 2),
      decoration: BoxDecoration(color: revised ? c.warningSoft : c.primarySoft, borderRadius: AppRadius.fullAll),
      child: row,
    );
  }
}
