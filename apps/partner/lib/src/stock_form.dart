import 'dart:convert' show jsonEncode;

import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/price_list.dart';
import 'package:gys_partner/src/service_form.dart' show paiseToRupees, rupeesToPaise;
import 'package:gys_partner/src/shop_details.dart' show DiscardGuard;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Add or edit a stock item (fabric, sarees): name, price, sold by metre,
/// piece or set, and whether it's in stock. Photos come with step 6.
class StockFormScreen extends ConsumerStatefulWidget {
  const new({required this.shop, required this.list, this.editing, this.categoryId, super.key});

  final ShopMembership shop;
  final PriceList list;
  final StockLine? editing;

  /// The category to add to (new items).
  final int? categoryId;

  @override
  ConsumerState<StockFormScreen> createState() => _StockFormScreenState();
}

class _StockFormScreenState extends ConsumerState<StockFormScreen> {
  late final StockDraft? _old = widget.editing?.draft;
  late final int _categoryId =
      _old?.categoryId ?? widget.categoryId ?? widget.list.categories.firstWhere((c) => c.sellsStock).id;
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _price = TextEditingController(text: paiseToRupees(_old?.pricePaise));
  late String _unit = _old?.unit ?? 'metre';
  late StockStatus _stock = _old?.stock ?? StockStatus.inStock;
  late final String _start = _snapshot();
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  String _snapshot() => jsonEncode([_name.text.trim(), _price.text, _unit, _stock.name]);

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final price = rupeesToPaise(_price.text);
    if (_name.text.trim().length < 2 || price == null) return;
    final draft = StockDraft(
      categoryId: _categoryId,
      name: _name.text.trim(),
      pricePaise: price,
      unit: _unit,
      stock: _stock,
    );
    setState(() => _busy = true);
    final repo = ref.read(priceListRepositoryProvider);
    final editing = widget.editing;
    final Result<Object?> result = editing == null
        ? await repo.addStock(widget.shop.partnerId, draft)
        : await repo.updateStock(editing.id, draft);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        refreshPriceList(ref, widget.shop.partnerId);
        AppToast.show(context, message: l.itemSaved, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  Future<void> _setActive(bool active) async {
    final l = context.l10n;
    final result = await ref.read(priceListRepositoryProvider).setStockActive(widget.editing!.id, active: active);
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
    final editing = widget.editing;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text(text, style: t.label.copyWith(color: c.ink2)),
    );
    Widget chips(List<Widget> children) => Wrap(spacing: AppSpacing.s8, runSpacing: AppSpacing.s8, children: children);
    const gap = SizedBox(height: AppSpacing.s24);
    void changed(String _) => setState(() {});

    return DiscardGuard(
      dirty: _snapshot() != _start,
      child: FormPage(
        title: editing == null ? l.addStockItem : l.editStockItem,
        leading: const FormBackButton(),
        action: AppButton(label: l.saveChanges, expand: true, loading: _busy, onPressed: _save),
        children: [
          AppTextField(
            label: l.fieldItemName,
            controller: _name,
            error: _tried && _name.text.trim().length < 2 ? l.itemNameError : null,
            maxLength: 100,
            onChanged: changed,
          ),
          gap,
          label(l.soldBy),
          chips([
            for (final (unit, text) in [('metre', l.unitMetre), ('piece', l.unitPiece), ('set', l.unitSet)])
              AppChip(label: text, selected: _unit == unit, onSelected: (_) => setState(() => _unit = unit)),
          ]),
          const SizedBox(height: AppSpacing.s16),
          AppTextField(
            label: l.fieldPrice,
            controller: _price,
            prefixText: '₹ ',
            error: _tried && rupeesToPaise(_price.text) == null ? l.priceError : null,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            onChanged: changed,
          ),
          gap,
          label(l.stockLabel),
          chips([
            for (final (s, text) in [
              (StockStatus.inStock, l.stockIn),
              (StockStatus.low, l.stockLow),
              (StockStatus.out, l.stockOut),
            ])
              AppChip(label: text, selected: _stock == s, onSelected: (_) => setState(() => _stock = s)),
          ]),
          if (editing != null) ...[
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
}
