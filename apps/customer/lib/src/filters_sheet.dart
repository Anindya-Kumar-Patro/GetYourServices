import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// The localised name of a sort.
String sortName(AppLocalizations l, ShopSort s) => switch (s) {
  ShopSort.recommended => l.sortRecommended,
  ShopSort.nearest => l.sortNearest,
  ShopSort.rating => l.sortRating,
  ShopSort.onTime => l.sortOnTime,
  ShopSort.reply => l.sortReply,
};

/// Pick a sort. Returns null when dismissed.
Future<ShopSort?> showSortSheet(BuildContext context, ShopSort current) {
  final l = context.l10n;
  return showAppBottomSheet<ShopSort>(
    context,
    builder: (context) => AppBottomSheet(
      title: l.sortTitle,
      closeLabel: l.close,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in ShopSort.values)
              ChoiceRow(label: sortName(l, s), selected: s == current, onTap: () => Navigator.of(context).pop(s)),
          ],
        ),
      ),
    ),
  );
}

/// Edit the filters. Returns the new filters on "Show shops", null when
/// dismissed (nothing changes).
Future<ShopFilters?> showFiltersSheet(BuildContext context, ShopFilters current) =>
    showAppBottomSheet<ShopFilters>(context, builder: (context) => _FiltersSheet(current));

class _FiltersSheet extends StatefulWidget {
  const new(this.initial);

  final ShopFilters initial;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  static const _ratings = [3.5, 4.0, 4.5];

  late ShopFilters _f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTypography.of(context);
    void set(ShopFilters f) => setState(() => _f = f);
    return AppBottomSheet(
      title: l.filters,
      closeLabel: l.close,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(label: l.showShops, expand: true, onPressed: () => Navigator.of(context).pop(_f)),
          if (_f.count > 0) ...[
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              label: l.clearFilters,
              variant: AppButtonVariant.ghost,
              expand: true,
              onPressed: () => set(_f.cleared),
            ),
          ],
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsTile.toggle(
              title: l.filterOpenNow,
              icon: AppIcons.clock,
              switchValue: _f.openNow,
              onSwitch: (v) => set(_f.copyWith(openNow: v)),
            ),
            SettingsTile.toggle(
              title: l.filterWomenTailors,
              icon: AppIcons.verified,
              switchValue: _f.womenTailors,
              onSwitch: (v) => set(_f.copyWith(womenTailors: v)),
            ),
            SettingsTile.toggle(
              title: l.filterHomeMeasurement,
              icon: AppIcons.alteration,
              switchValue: _f.homeMeasurement,
              onSwitch: (v) => set(_f.copyWith(homeMeasurement: v)),
            ),
            SettingsTile.toggle(
              title: l.filterPickup,
              icon: AppIcons.pin,
              switchValue: _f.pickup,
              onSwitch: (v) => set(_f.copyWith(pickup: v)),
            ),
            SettingsTile.toggle(
              title: l.filterExpress,
              icon: AppIcons.dateRevised,
              switchValue: _f.express,
              onSwitch: (v) => set(_f.copyWith(express: v)),
            ),
            const SizedBox(height: AppSpacing.s16),
            Semantics(header: true, child: Text(l.filterRating, style: t.title)),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s4,
              children: [
                AppChip(
                  label: l.ratingAny,
                  selected: _f.minRating == null,
                  onSelected: (_) => set(_f.copyWith(minRating: () => null)),
                ),
                for (final r in _ratings)
                  AppChip(
                    label: l.ratingAtLeast(r.toStringAsFixed(1)),
                    icon: AppIcons.star,
                    selected: _f.minRating == r,
                    onSelected: (on) => set(_f.copyWith(minRating: () => on ? r : null)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One choice in a single-choice list: label, and a check when selected.
class ChoiceRow extends StatelessWidget {
  const new({required this.label, required this.selected, required this.onTap, super.key});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        borderRadius: AppRadius.smAll,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch + AppSpacing.s8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: (selected ? t.title : t.bodyLg).copyWith(color: selected ? c.primary : c.ink),
                  ),
                ),
                if (selected) Icon(AppIcons.check, size: 20, color: c.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
