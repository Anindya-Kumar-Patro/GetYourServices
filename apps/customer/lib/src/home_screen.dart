import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/discovery.dart';
import 'package:gys_customer/src/orders_screen.dart';
import 'package:gys_customer/src/results_screen.dart';
import 'package:gys_customer/src/shop_list.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// Customer home (Section 3 step 2): location line, search bar, four
/// service shortcuts (first three categories + More), shops near you.
class CustomerHome extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends ConsumerState<CustomerHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(locationDetectorProvider.notifier).onLaunch());
    });
  }

  Future<void> _refresh(int areaId) async {
    final q = (areaId: areaId, categoryId: null, query: null, filters: ShopFilters.none);
    ref.invalidate(shopsProvider(q));
    await ref.read(shopsProvider(q).future);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final areaId = ref.watch(selectedAreaProvider);

    ref.listen(locationDetectorProvider, (_, next) {
      if (next case DetectDone(:final area)) {
        final lang = Localizations.localeOf(context).languageCode;
        AppToast.show(context, message: l.areaDetected(area.nameFor(lang)), tone: AppToastTone.success);
        ref.read(locationDetectorProvider.notifier).dismiss();
      }
    });

    return LayoutBuilder(
      builder: (context, box) {
        final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
        final list = CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, 0),
              sliver: SliverList.list(
                children: [
                  const Row(
                    children: [
                      Expanded(child: _LocationLine()),
                      ChatsButton(),
                      NotificationBell(),
                    ],
                  ),
                  const _DetectNotice(),
                  const ActiveOrdersOnHome(),
                  const SizedBox(height: AppSpacing.s12),
                  _SearchBar(
                    hint: l.homeSearchHint,
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => const ResultsScreen(focusSearch: true))),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  const _Shortcuts(),
                  const SizedBox(height: AppSpacing.s16),
                ],
              ),
            ),
            // SectionHeader brings its own screen margin.
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side - AppSpacing.screen, 0, side - AppSpacing.screen, AppSpacing.s8),
              sliver: SliverToBoxAdapter(child: SectionHeader(title: l.shopsNearYou)),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s32),
              sliver: areaId == null
                  ? SliverToBoxAdapter(
                      child: EmptyState(
                        title: l.chooseArea,
                        body: l.chooseAreaToBrowse,
                        actionLabel: l.chooseArea,
                        onAction: () => openAreaSheet(context, ref),
                      ),
                    )
                  : ShopListSliver(
                      result: ref.watch(
                        shopsProvider((areaId: areaId, categoryId: null, query: null, filters: ShopFilters.none)),
                      ),
                      onRetry: () => ref.invalidate(
                        shopsProvider((areaId: areaId, categoryId: null, query: null, filters: ShopFilters.none)),
                      ),
                      emptyTitle: l.noShopsTitle,
                      emptyBody: l.noShopsBody,
                    ),
            ),
          ],
        );
        return areaId == null ? list : RefreshIndicator(onRefresh: () => _refresh(areaId), child: list);
      },
    );
  }
}

/// The area sheet, with "Use my current location" on top.
Future<void> openAreaSheet(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final lang = Localizations.localeOf(context).languageCode;
  final areas = switch (ref.read(areasProvider)) {
    AsyncData(value: Ok(:final value)) => value,
    _ => const <AreaItem>[],
  };
  const locate = 'locate';
  final picked = await showAppBottomSheet<String>(
    context,
    tall: true,
    builder: (context) => AreaPickerSheet(
      areas: [
        for (final a in areas) AreaOption(id: '${a.id}', name: a.nameFor(lang), keywords: a.names.values.toList()),
      ],
      selectedId: ref.read(selectedAreaProvider)?.toString(),
      title: l.areaSheetTitle,
      searchHint: l.areaSearch,
      noResultsLabel: l.areaNoResults,
      closeLabel: l.close,
      onSelected: (id) => Navigator.of(context).pop(id),
      header: AppButton(
        label: l.useMyLocation,
        icon: AppIcons.locate,
        variant: AppButtonVariant.secondary,
        expand: true,
        onPressed: () => Navigator.of(context).pop(locate),
      ),
    ),
  );
  if (picked == null) return;
  if (picked == locate) {
    await ref.read(locationDetectorProvider.notifier).detect();
  } else {
    ref.read(locationDetectorProvider.notifier).dismiss();
    await ref.read(selectedAreaProvider.notifier).choose(int.parse(picked));
  }
}

/// "📍 Patia ▾ / Bhubaneswar": tap to change the area.
class _LocationLine extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final areaId = ref.watch(selectedAreaProvider);
    final detecting = ref.watch(locationDetectorProvider) is DetectRunning;
    final area = switch (ref.watch(areasProvider)) {
      AsyncData(value: Ok(:final value)) => value.where((a) => a.id == areaId).firstOrNull,
      _ => null,
    };
    final title = area?.nameFor(lang) ?? l.chooseArea;
    final subtitle = detecting ? l.findingArea : area?.cityFor(lang);
    return Semantics(
      button: true,
      label: [l.areaSheetTitle, title, ?subtitle].join(', '),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadius.smAll,
        onTap: () => openAreaSheet(context, ref),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
            child: Row(
              children: [
                Icon(AppIcons.pin, size: 22, color: c.primary),
                const SizedBox(width: AppSpacing.s8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(title, style: t.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          const SizedBox(width: AppSpacing.s2),
                          Icon(AppIcons.chevronDown, size: 18, color: c.ink2),
                        ],
                      ),
                      if (subtitle != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (detecting) ...[
                              SizedBox.square(
                                dimension: 12,
                                child: CircularProgressIndicator(strokeWidth: 1.5, color: c.ink2),
                              ),
                              const SizedBox(width: AppSpacing.s4),
                            ],
                            Flexible(
                              child: Text(
                                subtitle,
                                style: t.bodySm.copyWith(color: c.ink2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Why "use my location" did not work, with the one useful next step.
class _DetectNotice extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationDetectorProvider);
    if (state is! DetectFailed) return const SizedBox.shrink();
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final problem = state.problem;
    final message = switch (problem) {
      null => l.outsideCity,
      LocationProblem.serviceOff => l.locationServiceOff,
      LocationProblem.deniedForever => l.locationDenied,
      LocationProblem.denied || LocationProblem.unavailable || LocationProblem.imprecise => l.locationUnavailable,
    };
    final canFix = problem == LocationProblem.serviceOff || problem == LocationProblem.deniedForever;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadius.mdAll),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(AppSpacing.s12, AppSpacing.s8, AppSpacing.s4, AppSpacing.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.info, size: 18, color: c.ink2),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(message, style: t.bodySm.copyWith(color: c.ink)),
                      Wrap(
                        spacing: AppSpacing.s4,
                        children: [
                          if (canFix)
                            AppButton(
                              label: l.openSettings,
                              variant: AppButtonVariant.ghost,
                              onPressed: () => ref.read(locationServiceProvider).openSettings(problem!),
                            ),
                          AppButton(
                            label: l.chooseArea,
                            variant: AppButtonVariant.ghost,
                            onPressed: () => openAreaSheet(context, ref),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.close,
                  tooltip: l.close,
                  variant: AppIconButtonVariant.plain,
                  onPressed: () => ref.read(locationDetectorProvider.notifier).dismiss(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Looks like a field, behaves like a button: opens the search screen.
class _SearchBar extends StatelessWidget {
  const new({required this.hint, required this.onTap});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      button: true,
      label: hint,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.fullAll,
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
              child: Row(
                children: [
                  Icon(AppIcons.search, size: 20, color: c.ink2),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      hint,
                      style: t.body.copyWith(color: c.ink3),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four equal shortcuts: the first three categories and More.
class _Shortcuts extends ConsumerWidget {
  const new();

  void _open(BuildContext context, CategoryItem cat) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ResultsScreen(categoryId: cat.id)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final cats = switch (ref.watch(categoriesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => null,
    };
    if (cats == null) return const SizedBox(height: 104);
    // Four across, or two by two at large text so labels wrap between words.
    final large = isLargeText(context);
    Widget cell(Widget child) =>
        large ? FractionallySizedBox(widthFactor: 1 / 2, child: child) : Expanded(child: child);
    final children = <Widget>[
      for (final cat in cats.take(3))
        cell(
          CategoryShortcut(
            icon: AppIcons.forCategory(cat.iconKey),
            label: cat.nameFor(lang),
            onTap: () => _open(context, cat),
          ),
        ),
      cell(
        CategoryShortcut(
          icon: AppIcons.more,
          label: l.moreCategories,
          onTap: () => showAppBottomSheet<void>(
            context,
            builder: (sheet) => AppBottomSheet(
              title: l.allServicesTitle,
              closeLabel: l.close,
              child: Wrap(
                children: [
                  for (final cat in cats)
                    FractionallySizedBox(
                      widthFactor: 1 / 3,
                      child: CategoryShortcut(
                        icon: AppIcons.forCategory(cat.iconKey),
                        label: cat.nameFor(lang),
                        onTap: () {
                          Navigator.of(sheet).pop();
                          _open(context, cat);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
    return large
        ? Wrap(runSpacing: AppSpacing.s8, children: children)
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}
