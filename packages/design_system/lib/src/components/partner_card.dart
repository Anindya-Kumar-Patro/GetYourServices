import 'package:gys_design_system/src/components/status.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/ikat_motif.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A shop in a list. The partner's work photo is the hero; chrome stays quiet.
///
/// Every string arrives formatted and localised by the caller.
class PartnerCard extends StatelessWidget {
  const new({
    required this.name,
    required this.meta,
    this.cover,
    this.coverPlaceholder,
    this.heroTag,
    this.verified = false,
    this.verifiedLabel = 'Verified',
    this.rating,
    this.onTimeLabel,
    this.readyDateLabel,
    this.action,
    this.onTap,
    super.key,
  });

  /// Shop name. Long names wrap to two lines, then ellipsize.
  final String name;

  /// e.g. "Saheed Nagar · 1.2 km · from ₹450".
  final String meta;

  /// The partner's best work photo (16:9). Null shows the motif placeholder.
  final ImageProvider? cover;

  /// Caption on the placeholder when there is no photo yet.
  final String? coverPlaceholder;

  /// Shared with the partner profile cover for the hero transition.
  final Object? heroTag;

  final bool verified;
  final String verifiedLabel;

  /// e.g. "4.8 (126)". Shown with a gold star.
  final String? rating;

  /// e.g. "96% on time". Only once a shop has 5+ orders.
  final String? onTimeLabel;

  /// e.g. "Ready by Fri, 12 Dec".
  final String? readyDateLabel;

  /// Usually an `AppButton` such as "Book visit".
  final Widget? action;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    Widget coverImage = AspectRatio(
      aspectRatio: 16 / 9,
      child: cover != null
          ? Image(image: cover!, fit: BoxFit.cover)
          : ColoredBox(
              color: c.surfaceSunken,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const IkatMotif(opacity: 0.09),
                  if (coverPlaceholder != null)
                    Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: c.surface, borderRadius: AppRadius.fullAll),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8 + 2, vertical: AppSpacing.s4),
                            child: Text(coverPlaceholder!, style: t.caption.copyWith(color: c.ink2)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
    if (heroTag != null) coverImage = Hero(tag: heroTag!, child: coverImage);

    return PressScale(
      enabled: onTap != null,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll, side: BorderSide(color: c.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              coverImage,
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.card, AppSpacing.s12 + 2, AppSpacing.card, AppSpacing.card),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: t.h3,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (verified) ...[
                          const SizedBox(width: AppSpacing.s4 + 2),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Icon(AppIcons.verified, size: 18, color: c.success, semanticLabel: verifiedLabel),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s2),
                    Text(meta, style: t.bodySm.copyWith(color: c.ink2)),
                    if (rating != null || onTimeLabel != null) ...[
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        spacing: AppSpacing.s12,
                        runSpacing: AppSpacing.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (rating != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(AppIcons.star, size: 16, color: c.accent),
                                const SizedBox(width: AppSpacing.s4),
                                Text(rating!, style: AppTypography.tabular(t.bodySm).copyWith(color: c.ink)),
                              ],
                            ),
                          if (onTimeLabel != null) StatusPill(label: onTimeLabel!, tone: StatusTone.success),
                        ],
                      ),
                    ],
                    if (readyDateLabel != null || action != null) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (readyDateLabel != null) ReadyDateBadge(label: readyDateLabel!),
                          ?action,
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
