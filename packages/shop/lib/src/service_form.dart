import 'dart:convert' show jsonEncode;

import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/price_list.dart';
import 'package:gys_shop/src/shop_details.dart' show DiscardGuard;
import 'package:material_ui/material_ui.dart';

/// Opens a date picker from today up to [first] + a year; tests swap it.
typedef PickDay = Future<DateTime?> Function(BuildContext context, DateTime first);

final pickDayProvider = Provider<PickDay>(
  (ref) =>
      (context, first) =>
          showDatePicker(context: context, firstDate: first, lastDate: first.add(const Duration(days: 365))),
);

/// Upcoming one-day capacities of a service.
final FutureProviderFamily<Result<List<CapacityDay>>, String> capacityDaysProvider = FutureProvider.autoDispose
    .family<Result<List<CapacityDay>>, String>(
      (ref, serviceId) => ref.watch(priceListRepositoryProvider).capacityDays(serviceId),
    );

/// Whole rupees typed by the owner → paise; null when empty or not a number.
int? rupeesToPaise(String text) {
  final v = int.tryParse(text.trim());
  return v == null ? null : v * 100;
}

String paiseToRupees(int? paise) => paise == null ? '' : (paise ~/ 100).toString();

/// Salon services: lengths offered, in 15-minute steps (the database takes
/// any 5-minute step; the form keeps to the brief's 15).
const durationStep = 15;
const maxDuration = 480;

/// Add or edit one service: what it is, how it's charged, the price, the
/// days it takes, how many a day, express. Editing also shows one-day
/// capacity changes and hide / show.
///
/// A salon service (an appointment category) instead has a template to
/// start from, what's included, a fixed or "from" price, how long it takes
/// and who it's for.
class ServiceFormScreen extends ConsumerStatefulWidget {
  const new({required this.shop, required this.list, this.editing, super.key});

  final ShopMembership shop;
  final PriceList list;
  final ShopService? editing;

  @override
  ConsumerState<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends ConsumerState<ServiceFormScreen> {
  late final ServiceDraft? _old = widget.editing?.draft;
  late int _categoryId = _old?.categoryId ?? widget.list.categories.firstWhere((c) => c.hasServices).id;

  /// A garment id, or null with [_other] for the shop's own name.
  late int? _garmentId = _old?.garmentTypeId;
  late bool _other = _old != null && _old.garmentTypeId == null;
  late final _name = TextEditingController(text: _old?.customName ?? '');
  late PricingMode _mode = _old?.mode ?? PricingMode.fixed;
  late final _price = TextEditingController(text: paiseToRupees(_old?.pricePaise));
  late int _days = _old?.turnaroundDays ?? 3;
  late final _capacity = TextEditingController(text: '${_old?.dailyCapacity ?? 5}');
  late bool _express = _old?.expressAllowed ?? false;
  late final _description = TextEditingController(text: _old?.description ?? '');
  late int _duration = _old?.durationMin ?? 30;
  late String? _audience = _old?.audience;
  late final String _start = _snapshot();
  bool _busy = false;
  bool _tried = false;

  bool get _editing => widget.editing != null;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _capacity.dispose();
    _description.dispose();
    super.dispose();
  }

  String _snapshot() => jsonEncode([
    _categoryId,
    _garmentId,
    _other,
    _name.text.trim(),
    _mode.name,
    _price.text,
    _days,
    _capacity.text,
    _express,
    _description.text.trim(),
    _duration,
    _audience,
  ]);

  bool get _appointment => widget.list.categories.where((c) => c.id == _categoryId).firstOrNull?.isAppointment ?? false;

  /// Fills name, length and audience from a salon template.
  void _useTemplate(GarmentOption g, String lang) => setState(() {
    _garmentId = g.id;
    _other = false;
    _name.text = g.nameFor(lang);
    if (g.defaultDurationMin case final d?) _duration = d;
    if (g.defaultAudience case final a?) _audience = a;
  });

  int? get _capacityValue {
    final v = int.tryParse(_capacity.text.trim());
    return v != null && v >= 1 && v <= 1000 ? v : null;
  }

  // A salon service always carries its own name (the template only fills it).
  String? _nameError(AppLocalizations l) =>
      (_appointment || _garmentId == null) && _name.text.trim().length < 2 ? l.serviceNameError : null;
  String? _priceError(AppLocalizations l) =>
      _mode != PricingMode.quoteOnly && rupeesToPaise(_price.text) == null ? l.priceError : null;

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final capacity = _capacityValue;
    if (_nameError(l) != null || _priceError(l) != null || capacity == null) return;
    if (_appointment && _audience == null) return;
    final draft = _appointment
        ? ServiceDraft(
            categoryId: _categoryId,
            garmentTypeId: _garmentId,
            customName: _name.text.trim(),
            mode: _mode,
            pricePaise: rupeesToPaise(_price.text),
            turnaroundDays: 0,
            dailyCapacity: 1000,
            description: _description.text.trim().isEmpty ? null : _description.text.trim(),
            durationMin: _duration,
            audience: _audience,
          )
        : ServiceDraft(
            categoryId: _categoryId,
            garmentTypeId: _garmentId,
            customName: _name.text.trim().isEmpty ? null : _name.text.trim(),
            mode: _mode,
            pricePaise: _mode == PricingMode.quoteOnly ? null : rupeesToPaise(_price.text),
            turnaroundDays: _days,
            dailyCapacity: capacity,
            expressAllowed: _express && widget.list.expressEnabled,
          );
    setState(() => _busy = true);
    final repo = ref.read(priceListRepositoryProvider);
    final editing = widget.editing;
    final Result<Object?> result = editing == null
        ? await repo.addService(widget.shop.partnerId, draft)
        : await repo.updateService(editing.id, draft);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshPriceList(ref, widget.shop.partnerId);
        AppToast.show(context, message: editing == null ? l.serviceAdded : l.serviceSaved, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  Future<void> _setActive(bool active) async {
    final l = context.l10n;
    final result = await ref.read(priceListRepositoryProvider).setServiceActive(widget.editing!.id, active: active);
    if (!mounted) return;
    switch (result) {
      case Ok():
        refreshPriceList(ref, widget.shop.partnerId);
        AppToast.show(
          context,
          message: active ? l.serviceShownToast : l.serviceHiddenToast,
          tone: AppToastTone.success,
        );
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final serviceCats = [
      for (final x in widget.list.categories)
        if (x.hasServices) x,
    ];
    final garments = [
      for (final g in widget.list.garments)
        if (g.categoryId == _categoryId) g,
    ];
    final editing = widget.editing;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink)),
    );
    Widget chips(List<Widget> children) => Wrap(spacing: AppSpacing.s8, runSpacing: AppSpacing.s8, children: children);
    const gap = SizedBox(height: AppSpacing.s24);
    void changed(String _) => setState(() {});

    return DiscardGuard(
      dirty: _snapshot() != _start,
      child: FormPage(
        title: _editing ? l.editService : l.addService,
        leading: const FormBackButton(),
        action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          // A service can't move category (its orders point at it).
          if (!_editing && serviceCats.length > 1) ...[
            label(l.categoryLabel),
            chips([
              for (final cat in serviceCats)
                AppChip(
                  label: cat.nameFor(lang),
                  icon: AppIcons.forCategory(cat.iconKey),
                  selected: _categoryId == cat.id,
                  onSelected: (_) => setState(() {
                    _categoryId = cat.id;
                    _garmentId = null;
                    // Salons charge a fixed or "from" price only.
                    if (cat.isAppointment && _mode != PricingMode.fixed && _mode != PricingMode.from) {
                      _mode = PricingMode.fixed;
                    }
                  }),
                ),
            ]),
            gap,
          ],
          if (_appointment)
            ..._salonFields(context, garments, lang)
          else ...[
            label(l.whatLabel),
            chips([
              for (final g in garments)
                AppChip(
                  label: g.nameFor(lang),
                  selected: _garmentId == g.id,
                  onSelected: (_) => setState(() {
                    _garmentId = g.id;
                    _other = false;
                  }),
                ),
              AppChip(
                label: l.somethingElse,
                selected: _other,
                onSelected: (_) => setState(() {
                  _garmentId = null;
                  _other = true;
                }),
              ),
            ]),
            const SizedBox(height: AppSpacing.s16),
            AppTextField(
              label: l.fieldServiceName,
              helper: _garmentId == null ? null : l.serviceNameHelper,
              controller: _name,
              error: _tried ? _nameError(l) : null,
              maxLength: 80,
              onChanged: changed,
            ),
            gap,
            label(l.priceTypeLabel),
            chips([
              for (final (mode, text) in [
                (PricingMode.fixed, l.modeFixed),
                (PricingMode.from, l.modeFrom),
                (PricingMode.perKg, l.modePerKg),
                (PricingMode.perMetre, l.modePerMetre),
                (PricingMode.perPiece, l.modePerPiece),
                (PricingMode.quoteOnly, l.modeQuote),
              ])
                AppChip(label: text, selected: _mode == mode, onSelected: (_) => setState(() => _mode = mode)),
            ]),
            if (_mode != PricingMode.quoteOnly) ...[
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: l.fieldPrice,
                controller: _price,
                prefixText: '₹ ',
                error: _tried ? _priceError(l) : null,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                onChanged: changed,
              ),
            ],
            if (_editing) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(l.priceChangeNote, style: t.bodySm.copyWith(color: c.ink2)),
            ],
            gap,
            label(l.turnaroundLabel),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: QuantityStepper(
                value: _days,
                max: 90,
                label: l.turnaroundLabel,
                decreaseLabel: l.removeOne,
                increaseLabel: l.addOne,
                onChanged: (v) => setState(() => _days = v),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(l.turnaroundHelper, style: t.bodySm.copyWith(color: c.ink2)),
            gap,
            AppTextField(
              label: l.dailyCapacityLabel,
              helper: l.dailyCapacityHelper,
              controller: _capacity,
              error: _tried && _capacityValue == null ? l.capacityError : null,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              onChanged: changed,
            ),
            gap,
            SettingsGroup(
              children: [
                SettingsTile.toggle(
                  icon: AppIcons.dateRevised,
                  title: l.expressForService,
                  subtitle: widget.list.expressEnabled ? null : l.expressOffHint,
                  switchValue: _express && widget.list.expressEnabled,
                  onSwitch: widget.list.expressEnabled ? (v) => setState(() => _express = v) : null,
                ),
              ],
            ),
          ],
          if (editing != null) ...[
            if (widget.shop.mayEditHours && !_appointment) ...[gap, _CapacityDays(shop: widget.shop, service: editing)],
            gap,
            Text(l.hideNote, style: t.bodySm.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: editing.active ? l.hideService : l.showService,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => _setActive(!editing.active),
            ),
          ],
        ],
      ),
    );
  }

  /// A salon service: templates, name, what's included, price, length, who
  /// it's for.
  List<Widget> _salonFields(BuildContext context, List<GarmentOption> templates, String lang) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink)),
    );
    Widget chips(List<Widget> children) => Wrap(spacing: AppSpacing.s8, runSpacing: AppSpacing.s8, children: children);
    const gap = SizedBox(height: AppSpacing.s24);
    void changed(String _) => setState(() {});
    return [
      if (!_editing && templates.isNotEmpty) ...[
        label(l.serviceTemplatesLabel),
        Text(l.serviceTemplatesHelper, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s12),
        chips([
          for (final g in templates)
            AppChip(label: g.nameFor(lang), selected: _garmentId == g.id, onSelected: (_) => _useTemplate(g, lang)),
        ]),
        gap,
      ],
      AppTextField(
        label: l.fieldServiceName,
        controller: _name,
        error: _tried ? _nameError(l) : null,
        maxLength: 80,
        onChanged: changed,
      ),
      const SizedBox(height: AppSpacing.s16),
      AppTextField(
        label: l.serviceDescriptionLabel,
        helper: l.serviceDescriptionHelper,
        controller: _description,
        maxLength: 500,
        maxLines: 3,
        onChanged: changed,
      ),
      gap,
      label(l.priceTypeLabel),
      chips([
        for (final (mode, text) in [(PricingMode.fixed, l.modeFixed), (PricingMode.from, l.modeFrom)])
          AppChip(label: text, selected: _mode == mode, onSelected: (_) => setState(() => _mode = mode)),
      ]),
      const SizedBox(height: AppSpacing.s16),
      AppTextField(
        label: l.fieldPrice,
        controller: _price,
        prefixText: '₹ ',
        error: _tried ? _priceError(l) : null,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        onChanged: changed,
      ),
      if (_editing) ...[
        const SizedBox(height: AppSpacing.s8),
        Text(l.priceChangeNote, style: t.bodySm.copyWith(color: c.ink2)),
      ],
      gap,
      label(l.durationLabel),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: QuantityStepper(
          value: _duration,
          min: durationStep,
          max: maxDuration,
          step: durationStep,
          valueLabel: (v) => durationText(l, v),
          label: l.durationLabel,
          decreaseLabel: l.minutesLess(durationStep),
          increaseLabel: l.minutesMore(durationStep),
          onChanged: (v) => setState(() => _duration = v),
        ),
      ),
      const SizedBox(height: AppSpacing.s4),
      Text(l.durationHelper, style: t.bodySm.copyWith(color: c.ink2)),
      gap,
      label(l.audienceLabel),
      chips([
        for (final a in ['women', 'men', 'unisex'])
          AppChip(
            label: audienceText(l, a),
            selected: _audience == a,
            onSelected: (_) => setState(() => _audience = a),
          ),
      ]),
      if (_tried && _audience == null) AppFieldError(l.serveError),
    ];
  }
}

/// One-day capacity changes for a service: list, add, remove. Each saves
/// at once.
class _CapacityDays extends ConsumerWidget {
  const new({required this.shop, required this.service});

  final ShopMembership shop;
  final ShopService service;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final today = todayInIndia();
    final picked = await ref.read(pickDayProvider)(context, DateTime(today.year, today.month, today.day));
    if (picked == null || !context.mounted) return;
    final day = DateTime.utc(picked.year, picked.month, picked.day);
    final count = await showAppBottomSheet<int>(
      context,
      builder: (_) => _DayCapacitySheet(date: GysFormat(l).date(day), initial: service.draft.dailyCapacity),
    );
    if (count == null || !context.mounted) return;
    final result = await ref.read(priceListRepositoryProvider).setCapacityDay(shop.partnerId, service.id, day, count);
    if (!context.mounted) return;
    ref.invalidate(capacityDaysProvider(service.id));
    AppToast.show(
      context,
      message: result.isOk ? l.capacityDaySaved(GysFormat(l).date(day)) : l.saveChangesFailed,
      tone: result.isOk ? AppToastTone.success : AppToastTone.error,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final days = ref.watch(capacityDaysProvider(service.id)).value?.valueOrNull ?? const <CapacityDay>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.capacityDaysTitle, style: t.label.copyWith(color: c.ink)),
        const SizedBox(height: AppSpacing.s4),
        Text(l.capacityDaysBody, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s12),
        if (days.isNotEmpty) ...[
          SettingsGroup(
            children: [
              for (final d in days)
                Padding(
                  key: ValueKey('day-${d.id}'),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.s16,
                    AppSpacing.s8,
                    AppSpacing.s4,
                    AppSpacing.s8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.date(d.day), style: t.title.copyWith(color: c.ink)),
                            Text(l.takingOnDay(d.capacity), style: t.bodySm.copyWith(color: c.ink2)),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: AppIcons.delete,
                        tooltip: l.removeChangeFor(f.date(d.day)),
                        variant: AppIconButtonVariant.plain,
                        onPressed: () async {
                          await ref.read(priceListRepositoryProvider).removeCapacityDay(d.id);
                          ref.invalidate(capacityDaysProvider(service.id));
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l.addCapacityDay,
            icon: AppIcons.calendar,
            variant: AppButtonVariant.ghost,
            onPressed: () => _add(context, ref),
          ),
        ),
      ],
    );
  }
}

/// How many on the chosen day. Pops the number.
class _DayCapacitySheet extends StatefulWidget {
  const new({required this.date, required this.initial});

  final String date;
  final int initial;

  @override
  State<_DayCapacitySheet> createState() => _DayCapacitySheetState();
}

class _DayCapacitySheetState extends State<_DayCapacitySheet> {
  late int _count = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return AppBottomSheet(
      title: widget.date,
      closeLabel: l.close,
      action: AppButton(label: l.saveChanges, expand: true, onPressed: () => Navigator.of(context).pop(_count)),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.fieldDayCapacity, style: t.label.copyWith(color: c.ink)),
            const SizedBox(height: AppSpacing.s8),
            QuantityStepper(
              value: _count,
              max: 1000,
              label: l.fieldDayCapacity,
              decreaseLabel: l.removeOne,
              increaseLabel: l.addOne,
              onChanged: (v) => setState(() => _count = v),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(l.dayCapacityHelper, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}
