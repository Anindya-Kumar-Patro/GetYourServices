import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/discovery.dart';
import 'package:gys_customer/src/filters_sheet.dart';
import 'package:gys_customer/src/shop_list.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Search and category results: a search field; Sort, Filters and category
/// chips; and the matching shops near the customer's area.
class ResultsScreen extends ConsumerStatefulWidget {
  const new({this.categoryId, this.focusSearch = false, super.key});

  final int? categoryId;
  final bool focusSearch;

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  static const _debounce = Duration(milliseconds: 300);

  final _text = TextEditingController();
  late int? _categoryId = widget.categoryId;
  String _query = '';
  ShopFilters _filters = ShopFilters.none;
  Timer? _timer;

  Future<void> _pickSort() async {
    final s = await showSortSheet(context, _filters.sort);
    if (s != null && mounted) setState(() => _filters = _filters.copyWith(sort: s));
  }

  Future<void> _editFilters() async {
    final f = await showFiltersSheet(context, _filters);
    if (f != null && mounted) setState(() => _filters = f);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (mounted) setState(() => _query = value.trim());
    });
    setState(() {}); // clear button
  }

  void _clear() {
    _timer?.cancel();
    _text.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final areaId = ref.watch(selectedAreaProvider);
    final cats = switch (ref.watch(categoriesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <CategoryItem>[],
    };
    final q = areaId == null
        ? null
        : (areaId: areaId, categoryId: _categoryId, query: _query.isEmpty ? null : _query, filters: _filters);
    final (emptyTitle, emptyBody) = _query.isNotEmpty
        ? (l.noSearchResults(_query), l.noSearchResultsBody)
        : _filters.count > 0
        ? (l.noFilterResults, l.noFilterResultsBody)
        : (l.noShopsTitle, l.noShopsBody);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.s12),
          child: TextField(
            controller: _text,
            autofocus: widget.focusSearch,
            onChanged: _onChanged,
            onSubmitted: (v) {
              _timer?.cancel();
              setState(() => _query = v.trim());
            },
            textInputAction: TextInputAction.search,
            style: t.bodyLg,
            decoration: InputDecoration(
              hintText: l.homeSearchHint,
              prefixIcon: Icon(AppIcons.search, size: 20, color: c.ink2),
              suffixIcon: _text.text.isEmpty
                  ? null
                  : AppIconButton(
                      icon: AppIcons.close,
                      tooltip: l.clearSearch,
                      variant: AppIconButtonVariant.plain,
                      onPressed: _clear,
                    ),
              fillColor: c.surfaceSunken,
              enabledBorder: const OutlineInputBorder(borderRadius: AppRadius.fullAll, borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.fullAll,
                borderSide: BorderSide(color: c.primary, width: 1.5),
              ),
            ),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          final list = CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s12),
                  child: Row(
                    children: [
                      AppChip(
                        label: l.sortChip(sortName(l, _filters.sort)),
                        icon: AppIcons.sort,
                        selected: _filters.sort != ShopSort.recommended,
                        onSelected: (_) => _pickSort(),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      AppChip(
                        label: _filters.count == 0 ? l.filters : l.filtersCount(_filters.count),
                        icon: AppIcons.tune,
                        selected: _filters.count > 0,
                        onSelected: (_) => _editFilters(),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      for (final cat in cats) ...[
                        AppChip(
                          label: cat.nameFor(lang),
                          icon: AppIcons.forCategory(cat.iconKey),
                          selected: cat.id == _categoryId,
                          onSelected: (on) => setState(() => _categoryId = on ? cat.id : null),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                      ],
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s32),
                sliver: q == null
                    ? SliverToBoxAdapter(
                        child: EmptyState(title: l.chooseArea, body: l.chooseAreaToBrowse),
                      )
                    : ShopListSliver(
                        result: ref.watch(shopsProvider(q)),
                        onRetry: () => ref.invalidate(shopsProvider(q)),
                        emptyTitle: emptyTitle,
                        emptyBody: emptyBody,
                      ),
              ),
            ],
          );
          return q == null
              ? list
              : RefreshIndicator(onRefresh: () => ref.refresh(shopsProvider(q).future), child: list);
        },
      ),
    );
  }
}
