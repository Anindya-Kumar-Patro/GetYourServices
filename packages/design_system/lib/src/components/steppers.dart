import 'package:flutter/services.dart';
import 'package:gys_design_system/src/components/app_button.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// − 2 +  for item counts ("Blouses", "Sarees for fall-pico").
/// The minus button disables at [min], plus at [max].
class QuantityStepper extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.valueLabel,
    super.key,
  });

  final int value;
  final ValueChanged<int>? onChanged;

  /// How much one tap changes [value] (e.g. 15 for minutes).
  final int step;

  /// Shown and read instead of the bare number ("45 min").
  final String Function(int value)? valueLabel;

  /// What is being counted, read with the value: "Blouses, 2".
  final String label;

  /// e.g. "Remove one".
  final String decreaseLabel;

  /// e.g. "Add one".
  final String increaseLabel;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    final enabled = onChanged != null;
    final shown = valueLabel?.call(value) ?? '$value';
    return Semantics(
      label: label,
      value: shown,
      container: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: AppIcons.minus,
            tooltip: decreaseLabel,
            onPressed: enabled && value > min ? () => onChanged!((value - step).clamp(min, max)) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: ExcludeSemantics(
              child: Text(shown, textAlign: TextAlign.center, style: AppTypography.tabular(t.h3)),
            ),
          ),
          AppIconButton(
            icon: AppIcons.plus,
            tooltip: increaseLabel,
            onPressed: enabled && value < max ? () => onChanged!((value + step).clamp(min, max)) : null,
          ),
        ],
      ),
    );
  }
}

/// Laundry weight: − [ 2.5 kg ] +, in [step]s, or typed.
///
/// This is the customer's estimate; the shop weighs at drop-off, so the
/// [helper] should say so.
class KgInput extends StatefulWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.unitLabel = 'kg',
    this.helper,
    this.step = 0.5,
    this.min = 0.5,
    this.max = 50,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChanged;

  /// e.g. "Approximate weight".
  final String label;
  final String decreaseLabel;
  final String increaseLabel;
  final String unitLabel;

  /// e.g. "The shop weighs it at drop-off. You pay for the actual weight."
  final String? helper;
  final double step;
  final double min;
  final double max;

  @override
  State<KgInput> createState() => _KgInputState();
}

class _KgInputState extends State<KgInput> {
  late final TextEditingController _text = TextEditingController(text: format(widget.value));
  final FocusNode _focus = FocusNode();

  /// "2.5", "3" — one decimal at most, no trailing zero.
  static String format(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  @override
  void initState() {
    super.initState();
    // Commit typed text when the field loses focus.
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit(_text.text);
    });
  }

  @override
  void didUpdateWidget(covariant KgInput old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_focus.hasFocus) _text.text = format(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit(String raw) {
    final parsed = double.tryParse(raw);
    final v = (parsed ?? widget.value).clamp(widget.min, widget.max);
    _text.text = format(v);
    if (v != widget.value) widget.onChanged(v);
  }

  void _nudge(double by) {
    final v = ((widget.value + by) / widget.step).round() * widget.step;
    final clamped = v.clamp(widget.min, widget.max);
    _text.text = format(clamped);
    widget.onChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: t.label),
        const SizedBox(height: AppSpacing.s8 - 2),
        Row(
          children: [
            AppIconButton(
              icon: AppIcons.minus,
              tooltip: widget.decreaseLabel,
              onPressed: widget.value > widget.min ? () => _nudge(-widget.step) : null,
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}(\.\d?)?'))],
                style: AppTypography.tabular(t.h3),
                onSubmitted: _commit,
                decoration: InputDecoration(
                  suffixText: widget.unitLabel,
                  suffixStyle: t.body.copyWith(color: c.ink2),
                  // Balance the suffix so the number sits in the middle.
                  prefix: Text(widget.unitLabel, style: t.body.copyWith(color: const Color(0x00000000))),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppIconButton(
              icon: AppIcons.plus,
              tooltip: widget.increaseLabel,
              onPressed: widget.value < widget.max ? () => _nudge(widget.step) : null,
            ),
          ],
        ),
        if (widget.helper != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: InlineIcon(AppIcons.weight, size: 14, color: c.ink2),
              ),
              const SizedBox(width: AppSpacing.s4 + 2),
              Expanded(
                child: Text(widget.helper!, style: t.bodySm.copyWith(color: c.ink2)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
