import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show HapticFeedback;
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
    this.loading = false,
    this.expand = false,
    this.haptic = false,
    super.key,
  });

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

    final leading = loading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: enabled ? fg : c.ink3),
          )
        : (icon == null ? null : Icon(icon, size: 20));

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: AppSpacing.s8)],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 2, textAlign: TextAlign.center)),
      ],
    );

    void tap() {
      if (haptic) unawaited(HapticFeedback.selectionClick());
      onPressed?.call();
    }

    final cb = enabled ? tap : null;
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: cb, child: child),
      AppButtonVariant.destructive => FilledButton(
        onPressed: cb,
        style: FilledButton.styleFrom(
          backgroundColor: c.error,
          foregroundColor: const Color(0xFFFFFFFF),
        ),
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(onPressed: cb, child: child),
      AppButtonVariant.ghost => TextButton(onPressed: cb, child: child),
    };

    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : null,
      excludeSemantics: loading,
      child: PressScale(
        enabled: enabled,
        child: expand ? SizedBox(width: double.infinity, child: button) : button,
      ),
    );
  }
}
