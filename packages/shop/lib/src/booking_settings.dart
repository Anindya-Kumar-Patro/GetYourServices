import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/shop_details.dart' show DiscardGuard;
import 'package:gys_shop/src/shop_tab.dart' show refreshShop;
import 'package:material_ui/material_ui.dart';

/// Start-time gaps offered as one tap; anything else is "Other".
const quickSlotSteps = [15, 30, 60];
const maxSeats = 50;
const minSlotStep = 5;
const maxSlotStep = 240;

/// How many start times the preview shows.
const _previewCount = 6;

/// A salon's kind (hair salon / beauty parlour), how many customers it
/// serves at once (seats) and how often a start time comes up. Owner and
/// manager (the database checks edit_hours).
class BookingSettingsScreen extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.initial, this.hours = const [], super.key});

  final String partnerId;
  final BookingSettings initial;

  /// The shop's week, for the "customers will see" preview.
  final List<OpeningHours> hours;

  @override
  ConsumerState<BookingSettingsScreen> createState() => _BookingSettingsScreenState();
}

class _BookingSettingsScreenState extends ConsumerState<BookingSettingsScreen> {
  late String? _kind = widget.initial.shopKind;
  late int _seats = widget.initial.seats;
  late int _step = widget.initial.slotStepMin;
  late bool _other = !quickSlotSteps.contains(widget.initial.slotStepMin);
  bool _busy = false;

  BookingSettings get _current => BookingSettings(shopKind: _kind, seats: _seats, slotStepMin: _step);

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _busy = true);
    final result = await ref.read(shopSetupRepositoryProvider).saveBookingSettings(widget.partnerId, _current);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshShop(ref, widget.partnerId);
        AppToast.show(context, message: l.bookingSettingsSaved, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  /// The first start times of the first open day of the week.
  List<String> _preview(GysFormat f) {
    if (widget.hours.isEmpty) return const [];
    final first = widget.hours.reduce(
      (a, b) => a.weekday < b.weekday || (a.weekday == b.weekday && a.opensMinute <= b.opensMinute) ? a : b,
    );
    return [
      for (
        var m = first.opensMinute;
        m < first.closesMinute && m < first.opensMinute + _step * _previewCount;
        m += _step
      )
        f.clock(m),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final preview = _preview(f);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink)),
    );
    Widget helper(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Text(text, style: t.bodySm.copyWith(color: c.ink2)),
    );
    Widget chips(List<Widget> children) => Wrap(spacing: AppSpacing.s8, runSpacing: AppSpacing.s8, children: children);
    const gap = SizedBox(height: AppSpacing.s24);

    return DiscardGuard(
      dirty: _current != widget.initial,
      child: FormPage(
        title: l.bookingSettingsTitle,
        body: l.bookingSettingsBody,
        leading: const FormBackButton(),
        action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          if (_kind != null) ...[
            label(l.shopKindLabel),
            chips([
              for (final k in ['hair_salon', 'beauty_parlour'])
                AppChip(label: shopKindText(l, k), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
            ]),
            gap,
          ],
          label(l.seatsLabel),
          helper(l.seatsHelper),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: QuantityStepper(
              value: _seats,
              min: 1,
              max: maxSeats,
              label: l.seatsLabel,
              decreaseLabel: l.seatFewer,
              increaseLabel: l.seatMore,
              onChanged: (v) => setState(() => _seats = v),
            ),
          ),
          gap,
          label(l.slotStepLabel),
          helper(l.slotStepHelper),
          chips([
            for (final s in quickSlotSteps)
              AppChip(
                label: durationText(l, s),
                selected: !_other && _step == s,
                onSelected: (_) => setState(() {
                  _other = false;
                  _step = s;
                }),
              ),
            AppChip(label: l.slotStepOther, selected: _other, onSelected: (_) => setState(() => _other = true)),
          ]),
          if (_other) ...[
            const SizedBox(height: AppSpacing.s16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: QuantityStepper(
                value: _step,
                min: minSlotStep,
                max: maxSlotStep,
                step: minSlotStep,
                valueLabel: (v) => durationText(l, v),
                label: l.slotStepLabel,
                decreaseLabel: l.minutesLess(minSlotStep),
                increaseLabel: l.minutesMore(minSlotStep),
                onChanged: (v) => setState(() => _step = v),
              ),
            ),
          ],
          gap,
          label(l.slotPreviewLabel),
          if (preview.isEmpty)
            Text(l.slotPreviewNoHours, style: t.bodySm.copyWith(color: c.ink2))
          else
            Semantics(
              container: true,
              label: l.slotPreviewLabel,
              child: chips([
                for (final time in preview)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.border),
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
                      child: Text(time, style: AppTypography.tabular(t.label.copyWith(color: c.ink))),
                    ),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}
