import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/foundation/text_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// One line of a shop's price list: "Blouse (with lining) ...... ₹450".
///
/// The price never wraps and is set in tabular figures so a column of
/// prices lines up; the service name takes the remaining width and wraps.
class ServicePriceRow extends StatelessWidget {
  const new({required this.name, required this.priceLabel, this.detail, this.onTap, super.key});

  /// e.g. "Blouse stitching (with lining)".
  final String name;

  /// Fully formatted, e.g. "₹450", "₹1,00,000+", "₹80/kg".
  final String priceLabel;

  /// e.g. "3–5 days · Trial included".
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final price = AppTypography.tabular(t.title).copyWith(color: c.ink);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.card, vertical: AppSpacing.s12),
        // Large text: the price moves under the name, so a long name never
        // breaks mid-word beside it.
        child: isLargeText(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: t.body.copyWith(color: c.ink)),
                  const SizedBox(height: AppSpacing.s2),
                  Text(priceLabel, style: price),
                  if (detail != null) ...[
                    const SizedBox(height: AppSpacing.s2),
                    Text(detail!, style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: t.body.copyWith(color: c.ink)),
                        if (detail != null) ...[
                          const SizedBox(height: AppSpacing.s2),
                          Text(detail!, style: t.bodySm.copyWith(color: c.ink2)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Text(priceLabel, style: price, softWrap: false),
                ],
              ),
      ),
    );
    return Semantics(
      button: onTap != null,
      child: onTap == null
          ? row
          : PressScale(
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }
}

/// A titled group of [ServicePriceRow]s on one card, hairline between rows.
class PriceListSection extends StatelessWidget {
  const new({required this.title, required this.rows, this.footnote, super.key});

  /// e.g. "Stitching".
  final String title;
  final List<ServicePriceRow> rows;

  /// e.g. "Prices are the shop's own. Final price is confirmed in the quote."
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(header: true, child: Text(title, style: t.title)),
        const SizedBox(height: AppSpacing.s8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: c.border),
          ),
          child: ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, indent: AppSpacing.card, color: c.border),
                    rows[i],
                  ],
                ],
              ),
            ),
          ),
        ),
        if (footnote != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(footnote!, style: t.bodySm.copyWith(color: c.ink2)),
        ],
      ],
    );
  }
}
