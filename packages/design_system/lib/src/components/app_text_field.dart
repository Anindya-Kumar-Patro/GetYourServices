import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A labelled text input.
///
/// The label sits above the box instead of floating inside it: a floating
/// label shrinks to caption size, which is too small for Odia matras and for
/// many of our users. Errors carry an icon so they are not colour-only.
class AppTextField extends StatelessWidget {
  const new({
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.error,
    this.prefixText,
    this.suffixText,
    this.maxLength,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.focusNode,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.textAlign = TextAlign.start,
    this.counterBuilder,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;

  /// Only when [controller] is null.
  final String? initialValue;
  final String? hint;

  /// Shown under the box when there is no [error].
  final String? helper;

  /// Replaces [helper]. Say what went wrong and how to fix it.
  final String? error;

  /// e.g. "₹".
  final String? prefixText;

  /// e.g. "in", "kg".
  final String? suffixText;

  /// Shows a character counter when set.
  final int? maxLength;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;
  final TextAlign textAlign;

  /// Localised counter text, e.g. (12, 40) → "12 / 40". Defaults to digits.
  final String Function(int current, int max)? counterBuilder;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final hasError = error != null;
    final numeric =
        keyboardType == TextInputType.number || (keyboardType?.decimal ?? false) || keyboardType == TextInputType.phone;
    final inputStyle = (numeric ? AppTypography.tabular(t.bodyLg) : t.bodyLg).copyWith(color: enabled ? c.ink : c.ink3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: t.label.copyWith(color: enabled ? c.ink : c.ink3)),
        const SizedBox(height: AppSpacing.s8 - 2),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          focusNode: focusNode,
          enabled: enabled,
          autofocus: autofocus,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          maxLines: maxLines,
          textAlign: textAlign,
          style: inputStyle,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          decoration: InputDecoration(
            // The visible label above is the accessible name.
            semanticCounterText: '',
            hintText: hint,
            helperText: hasError ? null : helper,
            helperMaxLines: 3,
            error: hasError ? _ErrorLine(error!) : null,
            prefixText: prefixText == null ? null : '$prefixText ',
            prefixStyle: inputStyle.copyWith(color: c.ink2),
            suffixText: suffixText,
            suffixStyle: t.body.copyWith(color: c.ink2),
            fillColor: enabled ? c.surface : c.surfaceSunken,
          ),
          buildCounter: maxLength == null
              ? null
              : (context, {required currentLength, required isFocused, required maxLength}) => Text(
                  counterBuilder?.call(currentLength, maxLength!) ?? '$currentLength / $maxLength',
                  style: AppTypography.tabular(t.caption)
                      .copyWith(color: currentLength >= maxLength! ? c.warning : c.ink3),
                ),
        ),
      ],
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InlineIcon(AppIcons.error, size: 14, color: c.error),
          ),
          const SizedBox(width: AppSpacing.s4 + 2),
          Expanded(
            child: Text(text, style: t.bodySm.copyWith(color: c.error)),
          ),
        ],
      ),
    );
  }
}

/// Re-exported for fields that compose [AppTextField]'s error line.
class AppFieldError extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => _ErrorLine(text);
}
