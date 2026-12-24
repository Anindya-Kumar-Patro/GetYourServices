import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/home.dart' show setupChecklistProvider;
import 'package:gys_shop/src/service_form.dart';
import 'package:gys_shop/src/stock_form.dart';
import 'package:material_ui/material_ui.dart';

/// The shop's own price list: services and stock, hidden ones included.
final FutureProviderFamily<Result<PriceList>, String> priceListProvider = FutureProvider.autoDispose
    .family<Result<PriceList>, String>((ref, partnerId) => ref.watch(priceListRepositoryProvider).load(partnerId));

/// After a change: the list, the Shop tab summary and the Home checklist.
void refreshPriceList(WidgetRef ref, String partnerId) {
  ref
    ..invalidate(priceListProvider(partnerId))
    ..invalidate(setupChecklistProvider(partnerId));
}

/// "₹450", "from ₹450", "₹60/kg", "₹120/m", "₹20 each", "On quote": the
/// same wording customers see on the shop page.
String priceLabel(AppLocalizations l, PricingMode mode, int? pricePaise) {
  if (pricePaise == null || mode == PricingMode.quoteOnly) return l.priceOnQuote;
  final r = GysFormat.rupees(pricePaise);
  return switch (mode) {
    PricingMode.fixed => r,
    PricingMode.from => l.fromPrice(r),
    PricingMode.perKg => l.perKg(r),
    PricingMode.perMetre => l.perMetre(r),
    PricingMode.perPiece => l.perPiece(r),
    PricingMode.quoteOnly => l.priceOnQuote,
  };
}

String stockPriceLabel(AppLocalizations l, StockDraft d) {
  final r = GysFormat.rupees(d.pricePaise);
  return switch (d.unit) {
    'metre' => l.perMetre(r),
    'set' => l.perSet(r),
    _ => l.perPiece(r),
  };
}

/// Services and stock grouped by the shop's categories. Owners and managers
/// with the price switch add and edit; other managers only read.
class PriceListScreen extends ConsumerWidget {
  const new({required this.shop, super.key});

  final ShopMembership shop;

  Future<void> _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final state = ref.watch(priceListProvider(shop.partnerId));
    final list = state.value?.valueOrNull;
    final canEdit = shop.mayEditPrices;
    final serviceCats = [...?list?.categories.where((x) => x.hasServices)];

    return FormPage(
      title: l.priceList,
      body: l.priceListBody,
      leading: const FormBackButton(),
      action: canEdit && serviceCats.isNotEmpty
          ? AppButton(
              label: l.addService,
              icon: AppIcons.plus,
              expand: true,
              onPressed: () => _open(context, ServiceFormScreen(shop: shop, list: list!)),
            )
          : null,
      children: [
        if (!canEdit) ...[
          Text(l.noPricePermission, style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s24),
        ],
        switch (state) {
          AsyncValue(value: Ok(value: final list)) => _Groups(
            list: list,
            lang: lang,
            canEdit: canEdit,
            onService: (s) => _open(context, ServiceFormScreen(shop: shop, list: list, editing: s)),
            onStock: (i) => _open(context, StockFormScreen(shop: shop, list: list, editing: i)),
            onAddStock: (cat) => _open(context, StockFormScreen(shop: shop, list: list, categoryId: cat.id)),
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.priceListLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(priceListProvider(shop.partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.priceList, child: const SkeletonCard()),
        },
      ],
    );
  }
}

class _Groups extends StatelessWidget {
  const new({
    required this.list,
    required this.lang,
    required this.canEdit,
    required this.onService,
    required this.onStock,
    required this.onAddStock,
  });

  final PriceList list;
  final String lang;
  final bool canEdit;
  final ValueChanged<ShopService> onService;
  final ValueChanged<StockLine> onStock;
  final ValueChanged<ShopCategory> onAddStock;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final empty = list.services.isEmpty && list.stock.isEmpty;

    String serviceLine(ShopService s) => [
      if (!s.active) l.hiddenFromCustomers,
      priceLabel(l, s.draft.mode, s.draft.pricePaise),
      // Salon services: how long and who for, instead of days and a daily count.
      if (s.draft.durationMin case final minutes?) ...[
        durationText(l, minutes),
        if (s.draft.audience case final a?) audienceText(l, a),
      ] else ...[
        l.turnaroundDays(s.draft.turnaroundDays),
        l.dailyCount(s.draft.dailyCapacity),
      ],
    ].join(' · ');

    String stockLine(StockLine i) => [
      if (!i.active) l.hiddenFromCustomers,
      stockPriceLabel(l, i.draft),
      switch (i.draft.stock) {
        StockStatus.inStock => l.stockIn,
        StockStatus.low => l.stockLow,
        StockStatus.out => l.stockOut,
      },
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (empty) ...[
          Text(l.priceListEmpty, style: t.h3),
          const SizedBox(height: AppSpacing.s8),
          Text(l.priceListEmptyBody, style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s24),
        ],
        for (final cat in list.categories) ...[
          Builder(
            builder: (context) {
              final services = [
                for (final s in list.services)
                  if (s.draft.categoryId == cat.id) s,
              ];
              final stock = [
                for (final i in list.stock)
                  if (i.draft.categoryId == cat.id) i,
              ];
              final addStock = canEdit && cat.sellsStock;
              if (services.isEmpty && stock.isEmpty && !addStock) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s24),
                child: SettingsGroup(
                  title: cat.nameFor(lang),
                  children: [
                    for (final s in services)
                      SettingsTile(
                        key: ValueKey('service-${s.id}'),
                        title: s.nameFor(lang),
                        subtitle: serviceLine(s),
                        onTap: canEdit ? () => onService(s) : null,
                      ),
                    for (final i in stock)
                      SettingsTile(
                        key: ValueKey('stock-${i.id}'),
                        title: i.draft.name,
                        subtitle: stockLine(i),
                        onTap: canEdit ? () => onStock(i) : null,
                      ),
                    if (addStock)
                      SettingsTile(icon: AppIcons.plus, title: l.addStockItem, onTap: () => onAddStock(cat)),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
