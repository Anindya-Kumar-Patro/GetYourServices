import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A filter chip. Selected = solid maroon (Variation A).
class AppChip extends StatelessWidget {
  const new({required this.label, required this.selected, required this.onSelected, this.icon, super.key});

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final m = AppMotion.of(context);
    // Light: solid maroon (Variation A). Dark: a solid light-pink fill would
    // be the brightest thing on screen, so selected is rose-tinted instead.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selBg = dark ? c.primarySoft : c.primary;
    final enabled = onSelected != null;
    final fg = !enabled ? c.ink3 : (selected ? (dark ? c.primary : c.onPrimary) : c.ink);
    return Semantics(
      selected: selected,
      button: true,
      enabled: enabled,
      child: PressScale(
        enabled: onSelected != null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: const Color(0x00000000),
              child: InkWell(
                borderRadius: AppRadius.smAll,
                onTap: onSelected == null ? null : () => onSelected!(!selected),
                child: AnimatedContainer(
                  duration: m.standard,
                  curve: AppMotion.standardCurve,
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16 - 2),
                  decoration: BoxDecoration(
                    color: !enabled ? c.surfaceSunken : (selected ? selBg : c.surface),
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: selected && enabled ? c.primary : c.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        InlineIcon(icon!, size: 16, color: fg),
                        const SizedBox(width: AppSpacing.s4 + 2),
                      ],
                      Text(label, style: t.label.copyWith(color: fg)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A horizontally scrolling row of [AppChip]s with screen-edge padding.
class FilterChipRow extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: AppSpacing.s8), children[i]],
        ],
      ),
    );
  }
}
