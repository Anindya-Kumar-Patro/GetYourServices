import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/shop_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Every visible review of a shop, newest first, 20 at a time.
class ReviewsScreen extends ConsumerStatefulWidget {
  const new({required this.shop, super.key});

  final ShopProfile shop;

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  static const _page = 20;

  final _reviews = <ReviewItem>[];
  bool _loading = false;
  bool _done = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_more());
  }

  Future<void> _more() async {
    if (_loading || _done) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final r = await ref.read(shopRepositoryProvider).reviews(widget.shop.id, before: _reviews.lastOrNull?.createdAt);
    if (!mounted) return;
    setState(() {
      _loading = false;
      switch (r) {
        case Ok(:final value):
          _reviews.addAll(value);
          _done = value.length < _page;
        case Err():
          _failed = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.reviewsTitle)),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 400 && !_failed) unawaited(_more());
              return false;
            },
            // Lazy: only the reviews on screen are built, however many pages
            // have loaded.
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, 0),
                  sliver: SliverList.list(
                    children: [
                      Text(widget.shop.name, style: t.h3),
                      const SizedBox(height: AppSpacing.s12),
                      RatingSummary(shop: widget.shop),
                      const SizedBox(height: AppSpacing.s20),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  sliver: SliverList.separated(
                    itemCount: _reviews.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
                    itemBuilder: (_, i) => ReviewTile(review: _reviews[i]),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, AppSpacing.s12, side, AppSpacing.s40),
                  sliver: SliverList.list(
                    children: [
                      if (_loading) SkeletonList(semanticLabel: l.loadingReviews, count: 2),
                      if (_failed) ...[
                        Text(l.moreReviewsError, style: t.body.copyWith(color: c.ink2)),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: AppButton(label: l.retry, variant: AppButtonVariant.ghost, onPressed: _more),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
