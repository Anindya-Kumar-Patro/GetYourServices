import 'package:gys_design_system/src/components/photo_placeholder.dart';
import 'package:gys_design_system/src/components/status.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

enum PartnerCardLayout {
  /// Photo beside the details. For lists: 3–4 shops per screen.
  row,

  /// Photo above the details. For horizontal carousels.
  portrait,
}

/// A shop in a list or carousel, built for comparing: price and ready date
/// are always on screen together. There is no booking button here; the card
/// opens the shop's profile, which holds the screen's one primary action.
///
/// Every string arrives formatted and localised by the caller.
class PartnerCard extends StatelessWidget {
  const new({
    required this.name,
    required this.area,
    this.layout = PartnerCardLayout.row,
    this.photo,
    this.photoPlaceholderLabel,
    this.heroTag,
    this.verified = false,
    this.verifiedLabel = 'Verified',
    this.rating,
    this.onTimeLabel,
    this.priceLabel,
    this.readyDateLabel,
    this.onTap,
    super.key,
  });

  /// Shop name. Wraps to two lines, then ellipsizes.
  final String name;

  /// e.g. "Saheed Nagar · 1.2 km".
  final String area;

  final PartnerCardLayout layout;

  /// The partner's best work photo (4:5). Null shows a quiet placeholder.
  final ImageProvider? photo;
  final String? photoPlaceholderLabel;

  /// Shared with the partner profile cover for the hero transition.
  final Object? heroTag;

  final bool verified;
  final String verifiedLabel;

  /// e.g. "4.8 (126)". Shown with a gold star.
  final String? rating;

  /// e.g. "96% on time". Only once a shop has 5+ orders.
  final String? onTimeLabel;

  /// e.g. "from ₹450".
  final String? priceLabel;

  /// e.g. "Ready by Fri, 12 Dec".
  final String? readyDateLabel;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final portrait = layout == PartnerCardLayout.portrait;

    Widget image = AspectRatio(
      aspectRatio: 4 / 5,
      child: photo != null
          ? ClipRRect(
              borderRadius: AppRadius.mdAll,
              child: Image(image: photo!, fit: BoxFit.cover),
            )
          : PhotoPlaceholder(label: photoPlaceholderLabel),
    );
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);

    // In the narrow portrait card the tick sits on the photo corner so it
    // never wraps onto its own line under a long name.
    if (portrait && verified) {
      image = Stack(
        children: [
          image,
          PositionedDirectional(
            top: AppSpacing.s8,
            start: AppSpacing.s8,
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(AppIcons.verified, size: 16, color: c.success, semanticLabel: verifiedLabel),
              ),
            ),
          ),
        ],
      );
    }

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The tick sits outside the text so an ellipsized long name can
        // never cut it off.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                name,
                style: t.label.copyWith(fontSize: portrait ? 15 : 16),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (verified && !portrait)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.s4, top: 3),
                child: InlineIcon(AppIcons.verified, size: 16, color: c.success, semanticLabel: verifiedLabel),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(
          area,
          style: t.bodySm.copyWith(color: c.ink2),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (rating != null || onTimeLabel != null) ...[
          const SizedBox(height: AppSpacing.s4 + 2),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (rating != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InlineIcon(AppIcons.star, size: 14, color: c.accent),
                    const SizedBox(width: AppSpacing.s4),
                    Text(rating!, style: AppTypography.tabular(t.bodySm).copyWith(color: c.ink)),
                  ],
                ),
              if (onTimeLabel != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InlineIcon(AppIcons.checkCircle, size: 14, color: c.success),
                    const SizedBox(width: AppSpacing.s4),
                    Text(onTimeLabel!, style: AppTypography.tabular(t.bodySm).copyWith(color: c.success)),
                  ],
                ),
            ],
          ),
        ],
        if (priceLabel != null || readyDateLabel != null) ...[
          SizedBox(height: portrait ? AppSpacing.s8 : AppSpacing.s12),
          if (priceLabel != null) Text(priceLabel!, style: AppTypography.tabular(t.label).copyWith(color: c.ink)),
          if (readyDateLabel != null) ReadyDateBadge(label: readyDateLabel!, compact: true),
        ],
      ],
    );

    final body = portrait
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              image,
              const SizedBox(height: AppSpacing.s8 + 2),
              details,
            ],
          )
        : Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 96, child: image),
                const SizedBox(width: AppSpacing.s16 - 2),
                Expanded(child: details),
              ],
            ),
          );

    return PressScale(
      enabled: onTap != null,
      child: Material(
        color: portrait ? const Color(0x00000000) : c.surface,
        shape: portrait
            ? const RoundedRectangleBorder(borderRadius: AppRadius.mdAll)
            : RoundedRectangleBorder(
                borderRadius: AppRadius.mdAll,
                side: BorderSide(color: c.border),
              ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: body),
      ),
    );
  }
}
