import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// One of the four service shortcuts under the home search bar
/// (Tailoring · Laundry · Shoe laundry · More): an icon in a soft circle,
/// the label underneath (two lines at most). Sized by its parent so four
/// share a row evenly.
class CategoryShortcut extends StatelessWidget {
  const new({required this.icon, required this.label, required this.onTap, super.key});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8, horizontal: AppSpacing.s2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                    child: SizedBox.square(dimension: 56, child: Icon(icon, size: 26, color: c.primary)),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    label,
                    style: t.label.copyWith(color: c.ink),
                    textAlign: TextAlign.center,
                    maxLines: 2,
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
