import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/shop_details.dart' show DiscardGuard;
import 'package:gys_partner/src/shop_tab.dart' show refreshShop;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Opening and closing minute after midnight (IST).
typedef TimeRange = (int opens, int closes);

/// What a new open day starts with; the owner changes it in the sheet.
const TimeRange _defaultRange = (10 * 60, 20 * 60);
const _maxRangesADay = 3;
const int _lastMinute = 23 * 60 + 59;

/// "10:00 AM – 1:30 PM, 4:00 PM – 8:30 PM", or "Closed".
String rangesLabel(AppLocalizations l, List<TimeRange> ranges) {
  if (ranges.isEmpty) return l.closedAllDay;
  final f = GysFormat(l);
  return ranges.map((r) => l.hoursRange(f.clock(r.$1), f.clock(r.$2))).join(', ');
}

/// What's wrong with a day's times, or null.
String? rangesError(AppLocalizations l, List<TimeRange> ranges) {
  if (ranges.any((r) => r.$1 >= r.$2)) return l.closeAfterOpen;
  final sorted = [...ranges]..sort((a, b) => a.$1 - b.$1);
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i].$1 < sorted[i - 1].$2) return l.timesOverlap;
  }
  return null;
}

/// "Add a break": splits the last stretch around its middle with an hour
/// off (lunch), or adds an evening stretch when the last one is too short.
List<TimeRange> withBreak(List<TimeRange> ranges) {
  if (ranges.isEmpty) return [_defaultRange];
  final (opens, closes) = ranges.last;
  final head = ranges.sublist(0, ranges.length - 1);
  if (closes - opens >= 3 * 60) {
    final mid = ((opens + closes) ~/ 2 ~/ 30) * 30;
    return [...head, (opens, mid - 30), (mid + 30, closes)];
  }
  final start = (closes + 60).clamp(0, _lastMinute - 60);
  return [...ranges, (start, (start + 3 * 60).clamp(0, _lastMinute))];
}

/// The shop's week, one row a day. Saved in one go.
class HoursScreen extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.initial, super.key});

  final String partnerId;
  final List<OpeningHours> initial;

  @override
  ConsumerState<HoursScreen> createState() => _HoursScreenState();
}

class _HoursScreenState extends ConsumerState<HoursScreen> {
  late final Map<int, List<TimeRange>> _week = {
    for (var d = 1; d <= 7; d++)
      d: [
        for (final h in widget.initial)
          if (h.weekday == d) (h.opensMinute, h.closesMinute),
      ]..sort((a, b) => a.$1 - b.$1),
  };
  late final String _start = _week.toString();
  bool _busy = false;
  bool _tried = false;

  bool get _anyOpen => _week.values.any((r) => r.isNotEmpty);

  Future<void> _editDay(int day) async {
    final result = await showAppBottomSheet<(List<TimeRange>, Set<int>)>(
      context,
      builder: (_) => DayHoursSheet(day: day, ranges: _week[day]!),
    );
    if (result == null || !mounted) return;
    final (ranges, alsoDays) = result;
    setState(() {
      for (final d in {day, ...alsoDays}) {
        _week[d] = [...ranges];
      }
    });
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (!_anyOpen) return;
    setState(() => _busy = true);
    final hours = [
      for (final MapEntry(key: day, value: ranges) in _week.entries)
        for (final (opens, closes) in ranges) OpeningHours(weekday: day, opensMinute: opens, closesMinute: closes),
    ];
    final result = await ref.read(shopSetupRepositoryProvider).saveHours(widget.partnerId, hours);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshShop(ref, widget.partnerId);
        AppToast.show(context, message: l.hoursSaved, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = GysFormat(l);
    return DiscardGuard(
      dirty: _week.toString() != _start,
      child: FormPage(
        title: l.openingHours,
        body: l.hoursBody,
        leading: const FormBackButton(),
        action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          SettingsGroup(
            children: [
              for (var d = 1; d <= 7; d++)
                SettingsTile(
                  key: ValueKey('day$d'),
                  title: f.weekdayLong(d),
                  subtitle: rangesLabel(l, _week[d]!),
                  onTap: () => _editDay(d),
                ),
            ],
          ),
          if (_tried && !_anyOpen) AppFieldError(l.hoursNeedOneDay),
        ],
      ),
    );
  }
}

/// One day's times: open or closed, up to three stretches, and other days
/// to copy them to. Pops `(ranges, alsoDays)`; ranges empty = closed.
class DayHoursSheet extends StatefulWidget {
  const new({required this.day, required this.ranges, super.key});

  final int day;
  final List<TimeRange> ranges;

  @override
  State<DayHoursSheet> createState() => _DayHoursSheetState();
}

class _DayHoursSheetState extends State<DayHoursSheet> {
  late bool _open = widget.ranges.isNotEmpty;
  late List<TimeRange> _ranges = widget.ranges.isEmpty ? [_defaultRange] : [...widget.ranges];
  final _also = <int>{};
  bool _tried = false;

  Future<void> _pick(int index, {required bool opens}) async {
    final (o, c) = _ranges[index];
    final minute = opens ? o : c;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    setState(() => _ranges[index] = opens ? (m, c) : (o, m));
  }

  void _done() {
    final l = context.l10n;
    setState(() => _tried = true);
    if (_open && rangesError(l, _ranges) != null) return;
    final ranges = _open ? ([..._ranges]..sort((a, b) => a.$1 - b.$1)) : <TimeRange>[];
    Navigator.of(context).pop((ranges, _also));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final error = _tried && _open ? rangesError(l, _ranges) : null;

    return AppBottomSheet(
      title: l.hoursOnDay(f.weekdayLong(widget.day)),
      closeLabel: l.close,
      action: AppButton(label: l.doneAction, expand: true, onPressed: _done),
      // Hugs its content; scrolls at large text sizes.
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsGroup(
              children: [
                SettingsTile.toggle(
                  title: l.openThisDay,
                  switchValue: _open,
                  onSwitch: (v) => setState(() => _open = v),
                ),
              ],
            ),
            if (_open) ...[
              const SizedBox(height: AppSpacing.s16),
              for (final (i, r) in _ranges.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.s12),
                Row(
                  children: [
                    Expanded(
                      child: _TimeButton(label: l.opensLabel, time: f.clock(r.$1), onTap: () => _pick(i, opens: true)),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: _TimeButton(
                        label: l.closesLabel,
                        time: f.clock(r.$2),
                        onTap: () => _pick(i, opens: false),
                      ),
                    ),
                    if (_ranges.length > 1)
                      AppIconButton(
                        icon: AppIcons.delete,
                        tooltip: l.removeTimes,
                        variant: AppIconButtonVariant.plain,
                        onPressed: () => setState(() => _ranges = [..._ranges]..removeAt(i)),
                      ),
                  ],
                ),
              ],
              if (error != null) AppFieldError(error),
              if (_ranges.length < _maxRangesADay) ...[
                const SizedBox(height: AppSpacing.s8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: l.addBreak,
                    icon: AppIcons.plus,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => setState(() => _ranges = withBreak(_ranges)),
                  ),
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.s24),
            Text(l.alsoUseFor, style: t.label.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (var d = 1; d <= 7; d++)
                  if (d != widget.day)
                    AppChip(
                      label: f.weekday(d),
                      selected: _also.contains(d),
                      onSelected: (on) => setState(() => on ? _also.add(d) : _also.remove(d)),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A labelled time that opens the clock picker.
class _TimeButton extends StatelessWidget {
  const new({required this.label, required this.time, required this.onTap});

  final String label;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      button: true,
      label: '$label, $time',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: t.caption.copyWith(color: c.ink2)),
                  Text(time, style: t.title.copyWith(color: c.ink)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
