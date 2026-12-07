import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/favourites.dart';
import 'package:gys_customer/src/shop_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// A [ShopSummary] as a [PartnerCard], every label localised here.
class ShopCard extends StatelessWidget {
  const new({required this.shop, this.onRemoved, super.key});

  final ShopSummary shop;

  /// Called when the customer un-saves this shop with its heart.
  final VoidCallback? onRemoved;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = GysFormat(l);
    final lang = Localizations.localeOf(context).languageCode;
    final rating = shop.ratingAvg;
    final reply = shop.replyRatePct;
    final minutes = shop.replyMedianMinutes;
    final hasHistory = rating != null || reply != null || shop.onTimePct != null;
    return PartnerCard(
      name: shop.name,
      area: l.areaAndDistance(shop.areaFor(lang), f.distance(shop.distanceMetres)),
      verified: shop.womenTailorsVerified,
      verifiedLabel: l.womenTailorsVerified,
      rating: rating == null ? null : l.ratingWithCount(rating.toStringAsFixed(1), shop.ratingCount),
      onTimeLabel: shop.onTimePct == null ? null : l.onTimePct(shop.onTimePct!),
      replyLabel: !hasHistory
          ? l.newOnDwaartak
          : reply == null
          ? null
          : minutes == null
          ? l.replyRateOnly(reply)
          : l.replyStats(reply, minutes),
      availabilityLabel: !shop.acceptingRequests ? l.notTakingRequests : (shop.openNow ? null : l.closedNow),
      action: ShopSaveToggle(shopId: shop.id, onRemoved: onRemoved),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ShopScreen(shopId: shop.id, name: shop.name),
        ),
      ),
    );
  }
}

/// Loading, error, empty or the shops, for one query. Built as slivers so
/// it sits under a header in a [CustomScrollView].
class ShopListSliver extends ConsumerWidget {
  const new({
    required this.result,
    required this.onRetry,
    required this.emptyTitle,
    required this.emptyBody,
    this.onRemoved,
    super.key,
  });

  final AsyncValue<Result<List<ShopSummary>>> result;
  final VoidCallback onRetry;
  final String emptyTitle;
  final String emptyBody;

  /// Called when the customer un-saves a shop in the list.
  final ValueChanged<ShopSummary>? onRemoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Widget box(Widget child) => SliverToBoxAdapter(child: child);
    return switch (result) {
      AsyncData(value: Ok(value: final shops)) when shops.isEmpty => box(
        EmptyState(title: emptyTitle, body: emptyBody),
      ),
      AsyncData(value: Ok(value: final shops)) => SliverList.separated(
        itemCount: shops.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
        itemBuilder: (context, i) => ShopCard(
          key: ValueKey(shops[i].id),
          shop: shops[i],
          onRemoved: onRemoved == null ? null : () => onRemoved!(shops[i]),
        ),
      ),
      AsyncData(value: Err()) || AsyncError() => box(
        ErrorState(title: l.shopsLoadError, body: l.shopsLoadErrorBody, retryLabel: l.retry, onRetry: onRetry),
      ),
      _ => box(SkeletonList(semanticLabel: l.loadingShops, count: 4)),
    };
  }
}
