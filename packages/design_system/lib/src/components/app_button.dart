import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:gys_design_system/src/foundation/focus_ring.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

enum AppButtonVariant {
  /// The one maroon action on a screen.
  primary,

  /// Outlined in ink.
  secondary,

  /// Text only.
  ghost,

  /// Irreversible actions.
  destructive,
}

/// Buttons are verbs: "Book visit", "Send quote", "Mark ready".
class AppButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.leading,
    this.loading = false,
    this.expand = false,
    this.haptic = false,
    this.autofocus = false,
    super.key,
  });

  final bool autofocus;

  /// A custom 20 dp mark in place of [icon], e.g. a provider logo that must
  /// keep its own colours.
  final Widget? leading;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner in place of the icon and blocks taps. The label stays so
  /// the button keeps its width and screen readers still announce it.
  final bool loading;

  /// Fill the available width.
  final bool expand;

  /// A selection-click haptic, for key confirmations only.
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final enabled = onPressed != null && !loading;
    final fg = switch (variant) {
      AppButtonVariant.primary => c.onPrimary,
      AppButtonVariant.secondary => c.ink,
      AppButtonVariant.ghost => c.primary,
      AppButtonVariant.destructive => const Color(0xFFFFFFFF),
    };

    final lead = loading
        ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: enabled ? fg : c.ink3))
        : (leading != null
              ? SizedBox.square(dimension: 20, child: leading)
              : (icon == null ? null : Icon(icon, size: 20)));

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (lead != null) ...[lead, const SizedBox(width: AppSpacing.s8)],
        Flexible(
          child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 2, textAlign: TextAlign.center),
        ),
      ],
    );

    void tap() {
      if (haptic) unawaited(HapticFeedback.selectionClick());
      onPressed?.call();
    }

    // While loading the button keeps its enabled colours (so it does not
    // read as disabled) but ignores taps.
    final cb = enabled ? tap : (loading ? () {} : null);
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: cb, autofocus: autofocus, child: child),
      AppButtonVariant.destructive => FilledButton(
        onPressed: cb,
        autofocus: autofocus,
        style: FilledButton.styleFrom(backgroundColor: c.error, foregroundColor: const Color(0xFFFFFFFF)),
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(onPressed: cb, autofocus: autofocus, child: child),
      AppButtonVariant.ghost => TextButton(onPressed: cb, autofocus: autofocus, child: child),
    };

    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : null,
      excludeSemantics: loading,
      child: FocusRing(
        child: PressScale(
          enabled: enabled,
          child: expand ? SizedBox(width: double.infinity, child: button) : button,
        ),
      ),
    );
  }
}

enum AppIconButtonVariant {
  /// Icon only, for app bars and dense rows.
  plain,

  /// Hairline circle, for actions beside content (Call, WhatsApp, steppers).
  outlined,

  /// Maroon circle. Rare: one per screen at most.
  filled,
}

/// An icon-only button. [tooltip] is required: it is the TalkBack label.
/// The visual circle may be 40 dp but the tap target is always 48 dp.
class AppIconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.variant = AppIconButtonVariant.outlined,
    this.loading = false,
    this.iconSize = 20,
    this.color,
    super.key,
  });

  /// Overrides the ink colour of plain/outlined buttons, e.g. on the
  /// always-dark photo viewer.
  final Color? color;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final AppIconButtonVariant variant;
  final bool loading;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final enabled = onPressed != null && !loading;
    final fg = switch (variant) {
      AppIconButtonVariant.filled => c.onPrimary,
      _ => color ?? c.ink,
    };
    final glyph = loading
        ? SizedBox.square(
            dimension: iconSize - 2,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Icon(icon, size: iconSize);
    final cb = enabled ? onPressed : null;
    const minSize = Size.square(AppSpacing.minTouch);
    return FocusRing(
      shape: const CircleBorder(),
      child: PressScale(
        enabled: enabled,
        child: switch (variant) {
          AppIconButtonVariant.plain => IconButton(
            onPressed: cb,
            tooltip: tooltip,
            style: IconButton.styleFrom(minimumSize: minSize, foregroundColor: fg),
            icon: glyph,
          ),
          AppIconButtonVariant.outlined => IconButton.outlined(
            onPressed: cb,
            tooltip: tooltip,
            style: IconButton.styleFrom(
              minimumSize: minSize,
              foregroundColor: fg,
              disabledForegroundColor: c.ink3,
              side: BorderSide(color: c.border),
            ),
            icon: glyph,
          ),
          AppIconButtonVariant.filled => IconButton.filled(
            onPressed: cb,
            tooltip: tooltip,
            style: IconButton.styleFrom(
              minimumSize: minSize,
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              disabledBackgroundColor: c.surfaceSunken,
              disabledForegroundColor: c.ink3,
            ),
            icon: glyph,
          ),
        },
      ),
    );
  }
}
