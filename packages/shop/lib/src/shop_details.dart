import 'dart:convert' show jsonEncode;

import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/shop_tab.dart';
import 'package:material_ui/material_ui.dart';

/// Languages offered as chips: the ones heard in Bhubaneswar shops, plus
/// any the shop already saved.
const _commonLanguages = ['or', 'hi', 'en', 'bn', 'te', 'ur'];
const _serves = ['women', 'men', 'kids'];

/// Asks before leaving a form with unsaved changes. Returns true to leave.
Future<bool> confirmDiscard(BuildContext context) {
  final l = context.l10n;
  return AppDialog.show(
    context,
    AppDialog(
      title: l.discardTitle,
      body: l.discardBody,
      confirmLabel: l.discardAction,
      cancelLabel: l.keepEditing,
      destructive: true,
    ),
  );
}

/// Wraps a form page: system back with unsaved changes asks first.
class DiscardGuard extends StatelessWidget {
  const new({required this.dirty, required this.child, super.key});

  final bool dirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final navigator = Navigator.of(context);
      if (await confirmDiscard(context)) navigator.pop();
    },
    child: child,
  );
}

/// About, languages, who the shop makes for, home measurement, pickup,
/// express and (owner only) the app-booking discount. One save for the
/// whole form.
class ShopDetailsScreen extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.initial, this.isOwner = false, this.isSalon = false, super.key});

  final String partnerId;
  final ShopDetails initial;

  /// Only the owner sets the app discount (a money setting).
  final bool isOwner;

  /// Salons don't measure at home, pick up or do express, and use offers
  /// instead of the app discount: those rows are left out.
  final bool isSalon;

  @override
  ConsumerState<ShopDetailsScreen> createState() => _ShopDetailsScreenState();
}

class _ShopDetailsScreenState extends ConsumerState<ShopDetailsScreen> {
  late final _about = TextEditingController(text: widget.initial.description ?? '');
  late final _homeKm = TextEditingController(text: widget.initial.homeMeasurement.radiusKm?.toString() ?? '');
  late final _homeFee = TextEditingController(text: _rupees(widget.initial.homeMeasurement.feePaise));
  late final _pickupKm = TextEditingController(text: widget.initial.pickup.radiusKm?.toString() ?? '');
  late final _pickupFee = TextEditingController(text: _rupees(widget.initial.pickup.feePaise));
  late final _expressPct = TextEditingController(text: widget.initial.expressSurchargePct?.toString() ?? '');
  late final _discount = TextEditingController(text: widget.initial.appDiscountPct.toString());
  late final Set<String> _languages = {...widget.initial.languages};
  late final Set<String> _serving = {...widget.initial.serves};
  late bool _home = widget.initial.homeMeasurement.enabled;
  late bool _pickup = widget.initial.pickup.enabled;
  late bool _express = widget.initial.expressEnabled;
  late final String _start = _snapshot();
  bool _busy = false;
  bool _tried = false;

  static String _rupees(int? paise) => paise == null || paise == 0 ? '' : (paise ~/ 100).toString();

  @override
  void dispose() {
    for (final c in [_about, _homeKm, _homeFee, _pickupKm, _pickupFee, _expressPct, _discount]) {
      c.dispose();
    }
    super.dispose();
  }

  String _snapshot() => jsonEncode([
    _about.text.trim(),
    _homeKm.text,
    _homeFee.text,
    _pickupKm.text,
    _pickupFee.text,
    _expressPct.text,
    _discount.text,
    _languages.toList()..sort(),
    _serving.toList()..sort(),
    _home,
    _pickup,
    _express,
  ]);

  bool get _dirty => _snapshot() != _start;

  static int? _km(String text) {
    final v = int.tryParse(text.trim());
    return v != null && v >= 1 && v <= 50 ? v : null;
  }

  static int? _pct(String text) {
    final v = int.tryParse(text.trim());
    return v != null && v >= 0 && v <= 200 ? v : null;
  }

  /// Empty means no discount.
  static int? _discountPct(String text) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    final v = int.tryParse(t);
    return v != null && v >= 0 && v <= 30 ? v : null;
  }

  static int? _feePaise(String text) {
    final v = int.tryParse(text.trim());
    return v == null || v == 0 ? null : v * 100;
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if ((_home && _km(_homeKm.text) == null) ||
        (_pickup && _km(_pickupKm.text) == null) ||
        (_express && _pct(_expressPct.text) == null) ||
        (widget.isOwner && _discountPct(_discount.text) == null)) {
      return;
    }
    setState(() => _busy = true);
    // A switched-off visit keeps its radius and fee for next time; only a
    // valid radius is sent (the database needs one while it's on).
    final details = ShopDetails(
      description: _about.text.trim(),
      languages: {
        for (final x in [..._commonLanguages, ...widget.initial.languages])
          if (_languages.contains(x)) x,
      }.toList(),
      serves: [
        for (final x in _serves)
          if (_serving.contains(x)) x,
      ],
      homeMeasurement: ShopReach(enabled: _home, radiusKm: _km(_homeKm.text), feePaise: _feePaise(_homeFee.text)),
      pickup: ShopReach(enabled: _pickup, radiusKm: _km(_pickupKm.text), feePaise: _feePaise(_pickupFee.text)),
      expressEnabled: _express,
      expressSurchargePct: _pct(_expressPct.text),
      appDiscountPct: widget.initial.appDiscountPct,
    );
    final repo = ref.read(shopSetupRepositoryProvider);
    var result = await repo.saveDetails(widget.partnerId, details);
    final pct = _discountPct(_discount.text);
    if (result is Ok && widget.isOwner && pct != null && pct != widget.initial.appDiscountPct) {
      result = await repo.setAppDiscount(widget.partnerId, pct);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshShop(ref, widget.partnerId);
        AppToast.show(context, message: l.detailsSaved, tone: AppToastTone.success);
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

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink)),
    );
    const gap = SizedBox(height: AppSpacing.s24);
    void changed(String _) => setState(() {});

    Widget kmField(TextEditingController ctrl) => AppTextField(
      label: l.fieldRadius,
      controller: ctrl,
      suffixText: l.kmUnit,
      error: _tried && _km(ctrl.text) == null ? l.radiusError : null,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
      onChanged: changed,
    );
    Widget feeField(TextEditingController ctrl) => AppTextField(
      label: l.fieldVisitFee,
      helper: l.visitFeeHelper,
      controller: ctrl,
      prefixText: '₹ ',
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
      onChanged: changed,
    );
    Widget indented(List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );

    final languages = {..._commonLanguages, ...widget.initial.languages};

    return DiscardGuard(
      dirty: _dirty,
      child: FormPage(
        title: l.shopDetailsTitle,
        body: l.shopDetailsBody,
        leading: const FormBackButton(),
        action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          AppTextField(
            label: l.fieldAbout,
            helper: l.aboutHelper,
            controller: _about,
            maxLength: 1000,
            maxLines: 4,
            onChanged: changed,
          ),
          gap,
          label(l.languagesLabel),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final code in languages)
                AppChip(
                  label: languageEndonyms[code] ?? code,
                  selected: _languages.contains(code),
                  onSelected: (on) => setState(() => on ? _languages.add(code) : _languages.remove(code)),
                ),
            ],
          ),
          gap,
          label(l.servesLabel),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final code in _serves)
                AppChip(
                  label: serveLabel(l, code),
                  selected: _serving.contains(code),
                  onSelected: (on) => setState(() => on ? _serving.add(code) : _serving.remove(code)),
                ),
            ],
          ),
          if (!widget.isSalon) ...[
            gap,
            SettingsGroup(
              children: [
                SettingsTile.toggle(
                  icon: AppIcons.alteration,
                  title: l.filterHomeMeasurement,
                  subtitle: l.homeMeasureSub,
                  switchValue: _home,
                  onSwitch: (v) => setState(() => _home = v),
                ),
              ],
            ),
            if (_home) indented([kmField(_homeKm), const SizedBox(height: AppSpacing.s16), feeField(_homeFee)]),
            gap,
            SettingsGroup(
              children: [
                SettingsTile.toggle(
                  icon: AppIcons.pin,
                  title: l.filterPickup,
                  subtitle: l.pickupSub,
                  switchValue: _pickup,
                  onSwitch: (v) => setState(() => _pickup = v),
                ),
              ],
            ),
            if (_pickup) indented([kmField(_pickupKm), const SizedBox(height: AppSpacing.s16), feeField(_pickupFee)]),
            gap,
            SettingsGroup(
              children: [
                SettingsTile.toggle(
                  icon: AppIcons.dateRevised,
                  title: l.filterExpress,
                  subtitle: l.expressSub,
                  switchValue: _express,
                  onSwitch: (v) => setState(() => _express = v),
                ),
              ],
            ),
            if (_express)
              indented([
                AppTextField(
                  label: l.fieldExpressPct,
                  controller: _expressPct,
                  suffixText: '%',
                  error: _tried && _pct(_expressPct.text) == null ? l.expressPctError : null,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  onChanged: changed,
                ),
              ]),
            if (widget.isOwner) ...[
              gap,
              AppTextField(
                label: l.appDiscountLabel,
                helper: l.appDiscountHelper,
                controller: _discount,
                suffixText: '%',
                error: _tried && _discountPct(_discount.text) == null ? l.appDiscountError : null,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                onChanged: changed,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
