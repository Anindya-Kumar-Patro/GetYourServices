import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A row in Settings or Profile: icon, title, optional subtitle, and either
/// a current value + chevron, a switch, or nothing.
class SettingsTile extends StatelessWidget {
  const new({
    required this.title,
    this.icon,
    this.subtitle,
    this.value,
    this.onTap,
    this.destructive = false,
    super.key,
  }) : switchValue = null,
       onSwitch = null;

  /// The whole row toggles the switch.
  const new toggle({
    required this.title,
    required bool this.switchValue,
    required this.onSwitch,
    this.icon,
    this.subtitle,
    super.key,
  }) : value = null,
       onTap = null,
       destructive = false;

  final String title;
  final IconData? icon;
  final String? subtitle;

  /// Current value shown at the end, e.g. "ଓଡ଼ିଆ".
  final String? value;
  final VoidCallback? onTap;

  /// "Delete account", "Log out": error colour, no chevron.
  final bool destructive;
  final bool? switchValue;
  final ValueChanged<bool>? onSwitch;

  /// Most of the row the end value may take before it ellipsizes.
  static const double _valueShare = 0.45;

  /// From 1.5× text the value moves under the title.
  static const double _stackAtScale = 1.5;

  static bool _stacked(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) >= _stackAtScale;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final isToggle = switchValue != null;
    final enabled = isToggle ? onSwitch != null : onTap != null;
    final fg = destructive ? c.error : (enabled || !isToggle ? c.ink : c.ink3);

    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: t.body.copyWith(color: fg, fontWeight: FontWeight.w500),
        ),
        // Large text: the value goes under the title so neither has to
        // break mid-word or ellipsize into nothing.
        if (value != null && _stacked(context)) Text(value!, style: t.bodySm.copyWith(color: c.ink2)),
        if (subtitle != null) Text(subtitle!, style: t.bodySm.copyWith(color: c.ink2)),
      ],
    );

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.card, vertical: AppSpacing.s12),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: destructive ? c.error : c.ink2),
                const SizedBox(width: AppSpacing.s16),
              ],
              // The title takes what's left; the value keeps its own width up
              // to a cap and sits flush at the end, next to the chevron.
              Expanded(child: titleBlock),
              if (value != null && !_stacked(context)) ...[
                const SizedBox(width: AppSpacing.s12),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * _valueShare),
                  child: Text(
                    value!,
                    style: t.bodySm.copyWith(color: c.ink2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
              if (isToggle) ...[
                const SizedBox(width: AppSpacing.s12),
                ExcludeSemantics(
                  child: Switch(value: switchValue!, onChanged: onSwitch),
                ),
              ] else if (onTap != null && !destructive) ...[
                const SizedBox(width: AppSpacing.s4),
                Icon(AppIcons.chevronRight, size: 20, color: c.ink3),
              ],
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: !isToggle && onTap != null,
      toggled: switchValue,
      enabled: enabled,
      child: InkWell(onTap: isToggle ? (onSwitch == null ? null : () => onSwitch!(!switchValue!)) : onTap, child: row),
    );
  }
}

/// A titled card of [SettingsTile]s with hairlines between them.
class SettingsGroup extends StatelessWidget {
  const new({required this.children, this.title, super.key});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
            child: Semantics(
              header: true,
              child: Text(title!, style: t.label.copyWith(color: c.ink2)),
            ),
          ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: c.border),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, indent: AppSpacing.card, color: c.border),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
