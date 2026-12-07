import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/discovery.dart';
import 'package:gys_customer/src/shop_list.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Ids of the shops the signed-in customer saved. Hearts flip at once
/// (optimistic) and flip back with a toast if the server says no (spec §6).
/// Starts again when the user changes.
final savedShopIdsProvider = NotifierProvider<SavedShopIds, Set<String>>(SavedShopIds.new);

class SavedShopIds extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final uid = ref.watch(currentUserIdProvider).value;
    if (uid != null) unawaited(_load());
    return const {};
  }

  Future<void> _load() async {
    final result = await ref.read(favouritesRepositoryProvider).savedIds();
    // Keep any heart tapped while loading.
    if (result case Ok(:final value) when ref.mounted) state = {...value, ...state};
  }

  bool isSaved(String shopId) => state.contains(shopId);

  /// Saves or removes [shopId]. Returns false, with the heart back as it
  /// was, when the server refuses or the network fails.
  Future<bool> set(String shopId, {required bool saved}) async {
    if (state.contains(shopId) == saved) return true;
    state = saved ? {...state, shopId} : ({...state}..remove(shopId));
    final repo = ref.read(favouritesRepositoryProvider);
    final result = saved ? await repo.save(shopId) : await repo.remove(shopId);
    if (result is Ok || !ref.mounted) return true;
    // Roll back only if nothing changed this shop since.
    if (state.contains(shopId) == saved) {
      state = saved ? ({...state}..remove(shopId)) : {...state, shopId};
    }
    return false;
  }
}

/// The heart for one shop, wired to [savedShopIdsProvider]. Shows a toast if
/// the change fails.
class ShopSaveToggle extends ConsumerWidget {
  const new({required this.shopId, this.onRemoved, super.key});

  final String shopId;

  /// Called as soon as the customer un-saves (before the server answers).
  final VoidCallback? onRemoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final saved = ref.watch(savedShopIdsProvider.select((ids) => ids.contains(shopId)));
    return SaveToggle(
      saved: saved,
      saveLabel: l.saveShop,
      savedLabel: l.shopSaved,
      onChanged: (value) async {
        if (!value) onRemoved?.call();
        final ok = await ref.read(savedShopIdsProvider.notifier).set(shopId, saved: value);
        if (!ok && context.mounted) {
          AppToast.show(context, message: value ? l.saveFailed : l.unsaveFailed, tone: AppToastTone.error);
        }
      },
    );
  }
}

/// Saved shops that are live now, newest save first. Fetched each time the
/// screen opens; removing a shop hides it here at once.
final FutureProvider<Result<List<ShopSummary>>> savedShopsProvider =
    FutureProvider.autoDispose<Result<List<ShopSummary>>>((ref) async {
      final area = ref.watch(selectedAreaProvider);
      if (area == null) return const Ok([]);
      return await ref.watch(favouritesRepositoryProvider).savedShops(areaId: area);
    });

/// Profile → Saved shops.
class SavedShopsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ids = ref.watch(savedShopIdsProvider);
    // A shop removed here (or on its page) leaves the list at once; Undo
    // brings it back in its place.
    final result = ref
        .watch(savedShopsProvider)
        .whenData(
          (r) => r.map(
            (shops) => [
              for (final s in shops)
                if (ids.contains(s.id)) s,
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.savedShops)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(savedShopsProvider.future),
        child: LayoutBuilder(
          builder: (context, box) => CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                // Same column as the other lists: centred on wide screens.
                padding: EdgeInsets.symmetric(
                  horizontal: ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(
                    AppSpacing.screen,
                    double.infinity,
                  ),
                  vertical: AppSpacing.screen,
                ),
                sliver: ShopListSliver(
                  result: result,
                  onRetry: () => ref.invalidate(savedShopsProvider),
                  emptyTitle: l.noSavedShops,
                  emptyBody: l.noSavedShopsBody,
                  onRemoved: (shop) => AppToast.show(
                    context,
                    message: l.removedFromSaved,
                    actionLabel: l.undo,
                    onAction: () => ref.read(savedShopIdsProvider.notifier).set(shop.id, saved: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Profile tab's "Saved shops" row.
class SavedShopsGroup extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => SettingsGroup(
    children: [
      SettingsTile(
        icon: AppIcons.heart,
        title: context.l10n.savedShops,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SavedShopsScreen())),
      ),
    ],
  );
}
