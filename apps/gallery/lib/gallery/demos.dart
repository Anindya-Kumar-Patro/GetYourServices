import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

/// Small stateful wrappers so gallery specimens can be tried by hand.

class ChipRowDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<ChipRowDemo> createState() => _ChipRowDemoState();
}

class _ChipRowDemoState extends State<ChipRowDemo> {
  final _on = <String>{'chipNearest'};

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    Widget chip(String key, {bool enabled = true, IconData? icon}) => AppChip(
      label: k[key],
      icon: icon,
      selected: _on.contains(key),
      onSelected: !enabled ? null : (v) => setState(() => v ? _on.add(key) : _on.remove(key)),
    );
    return FilterChipRow(
      children: [
        chip('chipNearest', icon: AppIcons.pin),
        chip('chipReadyFast'),
        chip('chipHomePickup', enabled: false),
        chip('verified', icon: AppIcons.verified),
        chip('chipUnder500'),
      ],
    );
  }
}

class OtpDemo extends StatefulWidget {
  const new({required this.copy, required this.initial, this.error = false, super.key});

  final PreviewCopy copy;
  final String initial;
  final bool error;

  @override
  State<OtpDemo> createState() => _OtpDemoState();
}

class _OtpDemoState extends State<OtpDemo> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OtpField(
    semanticLabel: widget.copy['otpLabel'],
    controller: _c,
    error: widget.error ? widget.copy['otpError'] : null,
  );
}

/// Tapping a point on the dress form focuses its field, and a field
/// with a value marks its point done.
class MeasurementDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<MeasurementDemo> createState() => _MeasurementDemoState();
}

class _MeasurementDemoState extends State<MeasurementDemo> {
  static const _points = <String, Offset>{
    'shoulder': Offset(0.80, 0.17),
    'bust': Offset(0.50, 0.33),
    'waist': Offset(0.50, 0.50),
    'hip': Offset(0.50, 0.68),
  };

  final Map<String, FocusNode> _focus = {for (final id in _points.keys) id: FocusNode()};
  final _values = <String, double?>{'shoulder': 14.5, 'bust': 340, 'waist': null, 'hip': null};
  String? _selected = 'waist';

  double _min(String id) => id == 'shoulder' ? 10 : 24;
  double _max(String id) => id == 'shoulder' ? 24 : 60;

  /// A point is done only once its value is in range.
  bool _inRange(String id) {
    final v = _values[id];
    return v != null && v >= _min(id) && v <= _max(id);
  }

  @override
  void initState() {
    super.initState();
    for (final MapEntry(key: id, value: f) in _focus.entries) {
      f.addListener(() {
        if (f.hasFocus) setState(() => _selected = id);
      });
    }
  }

  @override
  void dispose() {
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: BodyDiagram(
            semanticLabel: k['measurePoints'],
            selectedId: _selected,
            height: 280,
            onSelect: (id) {
              setState(() => _selected = id);
              _focus[id]!.requestFocus();
            },
            hotspots: [
              for (final MapEntry(key: id, value: pos) in _points.entries)
                BodyHotspot(id: id, label: k[id], position: pos, done: _inRange(id)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        for (final id in _points.keys) ...[
          MeasurementField(
            label: k[id],
            unitLabel: k['unitIn'],
            min: _min(id),
            max: _max(id),
            rangeError: k['rangeError'],
            helper: id == 'bust' ? k['bustHelper'] : null,
            value: _values[id],
            focusNode: _focus[id],
            onChanged: (v) => setState(() => _values[id] = v),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
      ],
    );
  }
}

class StepperDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<StepperDemo> createState() => _StepperDemoState();
}

class _StepperDemoState extends State<StepperDemo> {
  final _v = [1, 3, 10];

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    return Wrap(
      spacing: AppSpacing.s16,
      runSpacing: AppSpacing.s8,
      children: [
        for (var i = 0; i < 3; i++)
          QuantityStepper(
            value: _v[i],
            min: 1,
            max: 10,
            label: k['blouses'],
            decreaseLabel: k['removeOne'],
            increaseLabel: k['addOne'],
            onChanged: (v) => setState(() => _v[i] = v),
          ),
      ],
    );
  }
}

class KgDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<KgDemo> createState() => _KgDemoState();
}

class _KgDemoState extends State<KgDemo> {
  double _kg = 2.5;

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    return KgInput(
      value: _kg,
      label: k['kgLabel'],
      unitLabel: k['kgUnit'],
      helper: k['kgHelper'],
      decreaseLabel: k['less'],
      increaseLabel: k['more'],
      onChanged: (v) => setState(() => _kg = v),
    );
  }
}

class RatingInputDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<RatingInputDemo> createState() => _RatingInputDemoState();
}

class _RatingInputDemoState extends State<RatingInputDemo> {
  int _v = 4;

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    return RatingStars.input(
      value: _v,
      semanticLabel: k['yourRating'],
      starLabels: [for (var i = 1; i <= 5; i++) k['star$i']],
      onChanged: (v) => setState(() => _v = v),
    );
  }
}

class LanguageDemo extends StatefulWidget {
  const new({required this.initial, super.key});

  final String initial;

  @override
  State<LanguageDemo> createState() => _LanguageDemoState();
}

class _LanguageDemoState extends State<LanguageDemo> {
  late String _code = widget.initial;

  @override
  Widget build(BuildContext context) => LanguageSwitcher(
    options: const [
      LanguageOption(code: 'or', nativeName: 'ଓଡ଼ିଆ', englishName: 'Odia'),
      LanguageOption(code: 'hi', nativeName: 'हिन्दी', englishName: 'Hindi'),
      LanguageOption(code: 'en', nativeName: 'English', englishName: 'English'),
    ],
    selected: _code,
    onChanged: (c) => setState(() => _code = c),
  );
}

/// A toast drawn in place, styled exactly as the floating snackbar.
class ToastSpecimen extends StatelessWidget {
  const new({required this.message, this.tone = AppToastTone.neutral, this.actionLabel, super.key});

  final String message;
  final AppToastTone tone;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).snackBarTheme;
    final t = AppTypography.of(context);
    return Material(
      color: theme.backgroundColor,
      shape: theme.shape,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.s16, end: AppSpacing.s8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                  child: AppToastBody(message: message, tone: tone),
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(foregroundColor: theme.actionTextColor, textStyle: t.button),
                  child: Text(actionLabel!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class OfflineDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<OfflineDemo> createState() => _OfflineDemoState();
}

class _OfflineDemoState extends State<OfflineDemo> {
  bool _offline = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          OfflineBanner(visible: _offline, message: widget.copy['offline']),
          SettingsTile.toggle(
            title: 'Simulate offline',
            switchValue: _offline,
            onSwitch: (v) => setState(() => _offline = v),
          ),
        ],
      ),
    );
  }
}

class SettingsDemo extends StatefulWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  State<SettingsDemo> createState() => _SettingsDemoState();
}

class _SettingsDemoState extends State<SettingsDemo> {
  bool _whatsapp = true;

  @override
  Widget build(BuildContext context) {
    final k = widget.copy;
    return SettingsGroup(
      title: k['settingsAccount'],
      children: [
        SettingsTile(
          icon: AppIcons.language,
          title: k['settingsLanguage'],
          value: k['settingsLanguageValue'],
          onTap: () {},
        ),
        SettingsTile.toggle(
          icon: AppIcons.whatsapp,
          title: k['settingsNotif'],
          subtitle: k['settingsNotifSub'],
          switchValue: _whatsapp,
          onSwitch: (v) => setState(() => _whatsapp = v),
        ),
        SettingsTile(
          icon: AppIcons.alteration,
          title: k['settingsMeasurements'],
          value: k['settingsMeasurementsValue'],
          onTap: () {},
        ),
        SettingsTile(icon: AppIcons.info, title: k['settingsHelp'], onTap: () {}),
        SettingsTile(icon: AppIcons.logout, title: k['logout'], destructive: true, onTap: () {}),
      ],
    );
  }
}
