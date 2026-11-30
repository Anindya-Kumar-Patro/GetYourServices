import 'package:flutter/services.dart';
import 'package:gys_design_system/src/components/app_text_field.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A one-time-code input drawn as [length] boxes.
///
/// One real text field sits invisibly over the boxes, so behaviour is the
/// platform's own: paste fills every box, the next box is always the
/// caret, and backspace on an empty box removes the previous digit. A
/// formatter drops anything that is not a digit, so "12 34 56" and
/// "Your code is 123456" both paste as 123456. SMS autofill hints are off.
class OtpField extends StatefulWidget {
  const new({
    required this.semanticLabel,
    this.length = 6,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.error,
    this.enabled = true,
    this.autofocus = false,
    super.key,
  });

  /// e.g. "6-digit code sent to 98xxxxxx21".
  final String semanticLabel;
  final int length;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  /// Fires once all [length] digits are present.
  final ValueChanged<String>? onCompleted;

  /// e.g. "That code is wrong. Check the SMS and try again."
  final String? error;
  final bool enabled;
  final bool autofocus;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  late final TextEditingController _own = TextEditingController();
  final FocusNode _focus = FocusNode();

  TextEditingController get _controller => widget.controller ?? _own;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant OtpField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own).removeListener(_changed);
      _controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _own.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _onChanged(String v) {
    widget.onChanged?.call(v);
    if (v.length == widget.length) widget.onCompleted?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final m = AppMotion.of(context);
    final text = _controller.text;
    final focused = _focus.hasFocus;
    final hasError = widget.error != null;
    final active = text.length.clamp(0, widget.length - 1);

    final boxes = Row(
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: AnimatedContainer(
              duration: m.micro,
              curve: AppMotion.microCurve,
              constraints: const BoxConstraints(minHeight: 56, maxWidth: 52),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
              decoration: BoxDecoration(
                color: widget.enabled ? c.surface : c.surfaceSunken,
                borderRadius: AppRadius.smAll,
                border: Border.all(
                  color: hasError
                      ? c.error
                      : (focused && i == active ? c.primary : (i < text.length ? c.ink3 : c.border)),
                  width: (focused && i == active) || hasError ? 1.5 : 1,
                ),
              ),
              child: Text(
                i < text.length ? text[i] : '',
                // Jakarta tabular figures: Fraunces' old-style numerals read as
                // decoration, and a code must be read exactly.
                style: AppTypography.tabular(t.h3).copyWith(
                  fontFamily: AppFonts.jakarta,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: widget.enabled ? c.ink : c.ink3,
                ),
              ),
            ),
          ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            ExcludeSemantics(child: boxes),
            Positioned.fill(
              child: Semantics(
                label: widget.semanticLabel,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  enableSuggestions: false,
                  autocorrect: false,
                  showCursor: false,
                  maxLength: widget.length,
                  inputFormatters: [_DigitsOnly(widget.length)],
                  onChanged: _onChanged,
                  // The real text is invisible; the boxes draw it.
                  style: const TextStyle(color: Color(0x00000000), fontSize: 1),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (hasError) ...[const SizedBox(height: AppSpacing.s8), AppFieldError(widget.error!)],
      ],
    );
  }
}

/// Keeps digits only, capped at [max], caret always at the end.
class _DigitsOnly extends TextInputFormatter {
  new(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > max) digits = digits.substring(0, max);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
