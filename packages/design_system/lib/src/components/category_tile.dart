import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A service group entry point that carries the price promise:
/// "Stitching · from ₹350".
class CategoryTile extends StatelessWidget {
  const new({required this.icon, required this.label, this.priceLabel, this.onTap, this.width = 112, super.key});

  final IconData icon;
  final String label;

  /// e.g. "from ₹350". Omitted when the area has no prices yet.
  final String? priceLabel;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return SizedBox(
      width: width,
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
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                    child: Icon(icon, size: 20, color: c.primary),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(label, style: t.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (priceLabel != null)
                    Text(
                      priceLabel!,
                      style: AppTypography.tabular(t.bodySm).copyWith(color: c.ink2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Section title with an optional trailing action ("See all").
class SectionHeader extends StatelessWidget {
  const new({required this.title, this.actionLabel, this.onAction, super.key});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.screen, end: AppSpacing.s8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
        child: Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(title, style: t.h3)),
            ),
            if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}
