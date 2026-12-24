import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Service categories a shop can offer, in admin order.
final shopCategoriesProvider = FutureProvider<Result<List<CategoryItem>>>(
  (ref) => ref.watch(discoveryRepositoryProvider).categories(),
);

/// A spot further than this from the chosen area's centre gets a gentle
/// "are you at the shop?" (area centres are approximate).
const _farFromAreaMetres = 5000.0;

/// The kind of shop picked at registration. [tailor] is offered only while
/// tailoring is shown (`app_config.visible_verticals`).
enum RegisterKind {
  hairSalon('hair_salon', 'beauty'),
  beautyParlour('beauty_parlour', 'beauty'),
  tailor(null, 'clothing');

  new(this.db, this.vertical);

  /// `partners.shop_kind`.
  final String? db;
  final String vertical;
}

/// Who a salon serves: one choice, stored as `partners.serves`.
enum ServeChoice {
  women(['women']),
  men(['men']),
  unisex(['men', 'women']);

  new(this.serves);
  final List<String> serves;
}

/// Register a shop: name, what kind of shop it is (and, for a salon, who it
/// serves), what it offers, area, address, landmark, the shop's spot ("I'm
/// at the shop") and its public phone. Creates a draft; Home then shows the
/// setup checklist.
class RegisterShopScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RegisterShopScreen> createState() => _RegisterShopScreenState();
}

class _RegisterShopScreenState extends ConsumerState<RegisterShopScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _landmark = TextEditingController();
  final _phone = TextEditingController();
  final _categories = <int>{};
  RegisterKind? _kind;
  ServeChoice? _serve;
  int? _areaId;
  LocationResult? _spot;
  bool _locating = false;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _landmark.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// '+91' + 10 digits, or null when empty. A leading 0 (landline habit,
  /// "0674 …") is dropped.
  String? get _phoneE164 {
    var digits = _phone.text.replaceAll(RegExp('[^0-9]'), '');
    if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
    return digits.length == 10 ? '+91$digits' : null;
  }

  String? _nameError(AppLocalizations l) => _name.text.trim().length < 2 ? l.shopNameError : null;
  String? _addressError(AppLocalizations l) => _address.text.trim().length < 5 ? l.addressError : null;
  String? _phoneError(AppLocalizations l) =>
      _phone.text.trim().isNotEmpty && _phoneE164 == null ? l.shopPhoneError : null;

  Future<void> _locate() async {
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).precisePosition();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _spot = result;
    });
  }

  Future<void> _create() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final areaId = _areaId;
    final kind = _kind;
    final salon = kind != null && kind.vertical == 'beauty';
    if (_nameError(l) != null ||
        _addressError(l) != null ||
        _phoneError(l) != null ||
        kind == null ||
        (salon && _serve == null) ||
        _categories.isEmpty ||
        areaId == null) {
      return;
    }
    final spot = _spot;
    setState(() => _busy = true);
    final result = await ref
        .read(shopSetupRepositoryProvider)
        .createShop(
          NewShop(
            name: _name.text.trim(),
            areaId: areaId,
            address: _address.text.trim(),
            categoryIds: _categories.toList(),
            landmark: _landmark.text.trim().isEmpty ? null : _landmark.text.trim(),
            lat: spot is LocationFound ? spot.lat : null,
            lng: spot is LocationFound ? spot.lng : null,
            phone: _phoneE164,
            shopKind: kind.db,
            serves: salon ? _serve!.serves : const [],
          ),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        ref.read(selectedShopIdProvider.notifier).select(value);
        ref.invalidate(membershipsProvider);
        // Back to the sign-in gate, which now opens the new shop's Home.
        Navigator.of(context).popUntil((r) => r.isFirst);
      case Err():
        AppToast.show(context, message: l.createShopFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final areas = ref.watch(areasProvider).value?.valueOrNull ?? const <AreaItem>[];
    final visible = ref.watch(visibleVerticalsProvider);
    final kinds = [
      for (final k in RegisterKind.values)
        if (visible.contains(k.vertical)) k,
    ];
    final kind = _kind;
    final categories = [
      for (final cat in ref.watch(shopCategoriesProvider).value?.valueOrNull ?? const <CategoryItem>[])
        if (kind != null && cat.vertical == kind.vertical) cat,
    ];
    final area = areas.where((a) => a.id == _areaId).firstOrNull;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink)),
    );
    const gap = SizedBox(height: AppSpacing.s24);

    return FormPage(
      title: l.registerTitle,
      body: l.registerBody,
      leading: const FormBackButton(),
      action: AppButton(label: l.createShop, expand: true, haptic: true, loading: _busy, onPressed: _create),
      children: [
        AppTextField(
          label: l.fieldShopName,
          controller: _name,
          error: _tried ? _nameError(l) : null,
          maxLength: 80,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        gap,
        label(l.shopKindLabel),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final k in kinds)
              AppChip(
                label: switch (k) {
                  RegisterKind.hairSalon => l.shopKindHairSalon,
                  RegisterKind.beautyParlour => l.shopKindBeautyParlour,
                  RegisterKind.tailor => l.shopKindTailor,
                },
                selected: _kind == k,
                onSelected: (_) => setState(() {
                  // Categories of another vertical no longer fit.
                  if (_kind?.vertical != k.vertical) _categories.clear();
                  _kind = k;
                }),
              ),
          ],
        ),
        if (_tried && _kind == null) AppFieldError(l.shopKindError),
        if (kind != null && kind.vertical == 'beauty') ...[
          gap,
          label(l.whoYouServe),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final s in ServeChoice.values)
                AppChip(
                  label: switch (s) {
                    ServeChoice.women => l.serveWomen,
                    ServeChoice.men => l.serveMen,
                    ServeChoice.unisex => l.audienceUnisex,
                  },
                  selected: _serve == s,
                  onSelected: (_) => setState(() => _serve = s),
                ),
            ],
          ),
          if (_tried && _serve == null) AppFieldError(l.serveError),
        ],
        if (kind != null) ...[
          gap,
          label(l.whatYouOffer),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final cat in categories)
                AppChip(
                  label: cat.nameFor(lang),
                  icon: AppIcons.forCategory(cat.iconKey),
                  selected: _categories.contains(cat.id),
                  onSelected: (on) => setState(() => on ? _categories.add(cat.id) : _categories.remove(cat.id)),
                ),
            ],
          ),
          if (_tried && _categories.isEmpty) AppFieldError(l.offerError),
        ],
        gap,
        label(l.shopAreaLabel),
        AreaPicker(
          areas: [
            for (final a in areas) AreaOption(id: '${a.id}', name: a.nameFor(lang), keywords: a.names.values.toList()),
          ],
          selectedId: _areaId?.toString(),
          onSelected: (id) => setState(() => _areaId = int.parse(id)),
          placeholder: l.chooseShopArea,
          sheetTitle: l.shopAreaLabel,
          searchHint: l.areaSearch,
          noResultsLabel: l.areaNoResults,
          closeLabel: l.close,
        ),
        if (_tried && _areaId == null) AppFieldError(l.areaError),
        gap,
        AppTextField(
          label: l.fieldAddress,
          helper: l.addressHelper,
          controller: _address,
          error: _tried ? _addressError(l) : null,
          maxLength: 300,
          maxLines: 3,
          keyboardType: TextInputType.streetAddress,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.s16),
        AppTextField(
          label: l.fieldLandmark,
          helper: l.landmarkHelper,
          controller: _landmark,
          maxLength: 120,
          textInputAction: TextInputAction.next,
        ),
        gap,
        _ShopSpot(
          spot: _spot,
          locating: _locating,
          onLocate: _locate,
          farFrom: switch ((_spot, area)) {
            (LocationFound(:final lat, :final lng), AreaItem(lat: final aLat?, lng: final aLng?, :final nameFor))
                when distanceMetres(lat, lng, aLat, aLng) > _farFromAreaMetres =>
              (nameFor(lang), distanceMetres(lat, lng, aLat, aLng)),
            _ => null,
          },
        ),
        gap,
        AppTextField(
          label: l.fieldShopPhone,
          helper: l.shopPhoneHelper,
          controller: _phone,
          prefixText: '+91 ',
          error: _tried ? _phoneError(l) : null,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}

/// "I'm at the shop" and what came of it.
class _ShopSpot extends ConsumerWidget {
  const new({required this.spot, required this.locating, required this.onLocate, this.farFrom});

  final LocationResult? spot;
  final bool locating;
  final VoidCallback onLocate;

  /// The chosen area's name and how far (metres) the spot is from it, when
  /// suspiciously far.
  final (String, double)? farFrom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    Widget note(IconData icon, Color color, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Text(text, style: t.bodySm.copyWith(color: c.ink)),
        ),
      ],
    );

    final children = <Widget>[];
    switch (spot) {
      case LocationFound():
        children.add(note(AppIcons.checkCircle, c.success, l.shopSpotSaved));
        if (farFrom case (final area, final metres)) {
          children
            ..add(const SizedBox(height: AppSpacing.s8))
            ..add(note(AppIcons.alert, c.warning, l.shopSpotFar((metres / 1000).toStringAsFixed(1), area)));
        }
        children
          ..add(const SizedBox(height: AppSpacing.s8))
          ..add(
            AppButton(
              label: l.shopSpotRetake,
              icon: AppIcons.locate,
              variant: AppButtonVariant.ghost,
              loading: locating,
              onPressed: onLocate,
            ),
          );
      case LocationMissing(:final problem):
        final message = switch (problem) {
          LocationProblem.serviceOff => l.locationServiceOff,
          LocationProblem.denied || LocationProblem.deniedForever => l.shopSpotDenied,
          LocationProblem.imprecise => l.shopSpotImprecise,
          LocationProblem.unavailable => l.shopSpotUnavailable,
        };
        final canFix = problem != LocationProblem.unavailable && problem != LocationProblem.denied;
        children
          ..add(note(AppIcons.alert, c.warning, message))
          ..add(const SizedBox(height: AppSpacing.s8))
          ..add(
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                AppButton(
                  label: l.retry,
                  icon: AppIcons.locate,
                  variant: AppButtonVariant.secondary,
                  loading: locating,
                  onPressed: onLocate,
                ),
                if (canFix)
                  AppButton(
                    label: l.openSettings,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => ref.read(locationServiceProvider).openSettings(problem),
                  ),
              ],
            ),
          );
      case null:
        children.add(
          AppButton(
            label: l.useShopSpot,
            icon: AppIcons.locate,
            variant: AppButtonVariant.secondary,
            expand: true,
            loading: locating,
            onPressed: onLocate,
          ),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.shopSpotTitle, style: t.label.copyWith(color: c.ink)),
        const SizedBox(height: AppSpacing.s4),
        Text(l.shopSpotBody, style: t.bodySm.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s12),
        Semantics(
          liveRegion: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ],
    );
  }
}
