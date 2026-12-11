import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/booking_screen.dart';
import 'package:gys_customer/src/discovery.dart';
import 'package:gys_customer/src/favourites.dart';
import 'package:gys_customer/src/report_sheet.dart';
import 'package:gys_customer/src/reviews_screen.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<ShopProfile?>, String> shopProfileProvider =
    FutureProvider.family<Result<ShopProfile?>, String>((ref, id) => ref.watch(shopRepositoryProvider).profile(id));

/// The current time; tests pin it so open/closed and ready dates are stable.
final nowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Language names in their own script: the same in every app language.
/// Open, closed until when, on leave, or paused: one line under the name.
({String label, StatusTone tone, IconData icon}) shopStatus(AppLocalizations l, ShopProfile shop, DateTime now) {
  final f = GysFormat(l);
  final ist = GysFormat.toIst(now);
  final today = DateTime.utc(ist.year, ist.month, ist.day);
  final minute = ist.hour * 60 + ist.minute;
  bool onLeave(DateTime d) => shop.holidays.any((h) => !d.isBefore(h.from) && !d.isAfter(h.to));

  if (!shop.acceptingRequests) return (label: l.notTakingRequests, tone: StatusTone.warning, icon: AppIcons.alert);
  final leave = shop.holidays.where((h) => !today.isBefore(h.from) && !today.isAfter(h.to)).firstOrNull;
  if (leave != null) {
    return (label: l.onLeaveUntil(f.date(leave.to, now: now)), tone: StatusTone.warning, icon: AppIcons.calendar);
  }
  final openNow = shop.hours
      .where((h) => h.weekday == today.weekday && h.opensMinute <= minute && minute < h.closesMinute)
      .firstOrNull;
  if (openNow != null) {
    return (label: l.openUntil(f.clock(openNow.closesMinute)), tone: StatusTone.success, icon: AppIcons.clock);
  }
  for (var i = 0; i < 8; i++) {
    final d = today.add(Duration(days: i));
    if (onLeave(d)) continue;
    final next =
        (shop.hours.where((h) => h.weekday == d.weekday && (i > 0 || h.opensMinute > minute)).toList()
              ..sort((a, b) => a.opensMinute.compareTo(b.opensMinute)))
            .firstOrNull;
    if (next != null) {
      return (
        label: switch (i) {
          0 => l.closedOpensToday(f.clock(next.opensMinute)),
          1 => l.closedOpensTomorrow(f.clock(next.opensMinute)),
          _ => l.closedOpensAt(f.date(d, now: now), f.clock(next.opensMinute)),
        },
        tone: StatusTone.neutral,
        icon: AppIcons.clock,
      );
    }
  }
  return (label: l.closedNow, tone: StatusTone.neutral, icon: AppIcons.clock);
}

/// "₹450", "from ₹450", "₹80/kg", "₹60 each", "On quote".
String servicePrice(AppLocalizations l, ServiceLine s) {
  final p = s.pricePaise;
  if (p == null) return l.priceOnQuote;
  final r = GysFormat.rupees(p);
  return switch (s.mode) {
    PricingMode.fixed => r,
    PricingMode.from => l.fromPrice(r),
    PricingMode.perKg => l.perKg(r),
    PricingMode.perMetre => l.perMetre(r),
    PricingMode.perPiece => l.perPiece(r),
    PricingMode.quoteOnly => l.priceOnQuote,
  };
}

String _itemPrice(AppLocalizations l, CatalogueLine i) {
  final r = GysFormat.rupees(i.pricePaise);
  return switch (i.unit) {
    'metre' => l.perMetre(r),
    'set' => l.perSet(r),
    _ => l.perPiece(r),
  };
}

/// A shop's page: who they are, what they charge, when they're open, where
/// they are, what customers say, and "Book now" for quick jobs (Section 5).
class ShopScreen extends ConsumerWidget {
  const new({required this.shopId, this.name, super.key});

  final String shopId;

  /// From the list, shown while the page loads.
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final result = ref.watch(shopProfileProvider(shopId));
    Widget centered(Widget child) => Center(child: SingleChildScrollView(child: child));
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (result case AsyncData(value: Ok(value: _?))) ShopSaveToggle(shopId: shopId),
          const SizedBox(width: AppSpacing.s4),
        ],
      ),
      bottomNavigationBar: switch (result) {
        AsyncData(value: Ok(value: final shop?)) when shop.acceptingRequests && shop.bookable.isNotEmpty => _BookBar(
          label: l.bookNow,
          onPressed: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BookingScreen(shop: shop))),
        ),
        _ => null,
      },
      body: switch (result) {
        AsyncData(value: Ok(value: final shop?)) => RefreshIndicator(
          onRefresh: () => ref.refresh(shopProfileProvider(shopId).future),
          child: _ShopBody(shop: shop),
        ),
        AsyncData(value: Ok(value: null)) => centered(
          EmptyState(title: l.shopUnavailableTitle, body: l.shopUnavailableBody),
        ),
        AsyncData(value: Err()) || AsyncError() => centered(
          ErrorState(
            title: l.shopLoadError,
            body: l.shopsLoadErrorBody,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopProfileProvider(shopId)),
          ),
        ),
        _ => Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: SkeletonList(semanticLabel: name ?? l.loadingShops),
        ),
      },
    );
  }
}

class _ShopBody extends ConsumerWidget {
  const new({required this.shop});

  final ShopProfile shop;

  Future<void> _open(BuildContext context, WidgetRef ref, Uri uri) async {
    final ok = await ref.read(externalLauncherProvider)(uri);
    if (!ok && context.mounted) AppToast.show(context, message: context.l10n.couldNotOpen);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = GysFormat(l);
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = ref.watch(nowProvider)();
    final status = shopStatus(l, shop, now);
    final cats = switch (ref.watch(categoriesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <CategoryItem>[],
    };
    String catName(int id) => cats.where((x) => x.id == id).firstOrNull?.nameFor(lang) ?? '';
    final hasHistory = shop.ratingAvg != null || shop.replyRatePct != null || shop.onTimePct != null;
    final phone = shop.phone;

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: t.h3)),
          const SizedBox(height: AppSpacing.s12),
          ...children,
        ],
      ),
    );

    Widget fact(IconData icon, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InlineIcon(icon, size: 16, color: color ?? c.ink2),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(text, style: t.body.copyWith(color: c.ink2)),
          ),
        ],
      ),
    );

    // Price list: services, then stock, grouped by category in admin order.
    final groups = <int, List<ServicePriceRow>>{};
    for (final s in shop.services) {
      final ready = s.earliestReady;
      groups
          .putIfAbsent(s.categoryId, () => [])
          .add(
            ServicePriceRow(
              name: s.nameFor(lang),
              priceLabel: servicePrice(l, s),
              detail: [
                l.turnaroundDays(s.turnaroundDays),
                if (ready != null) f.readyByDate(ready, now: now),
                if (s.expressAllowed && shop.express) l.expressAvailable,
              ].join(' · '),
            ),
          );
    }
    for (final i in shop.items) {
      groups
          .putIfAbsent(i.categoryId, () => [])
          .add(
            ServicePriceRow(
              name: i.name,
              priceLabel: _itemPrice(l, i),
              detail: switch (i.stock) {
                StockStatus.low => l.stockLow,
                StockStatus.out => l.stockOut,
                StockStatus.inStock => null,
              },
            ),
          );
    }
    final order = [for (final cat in cats) cat.id];
    final groupIds = groups.keys.toList()
      ..sort((a, b) {
        final ia = order.indexOf(a);
        final ib = order.indexOf(b);
        return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      });

    final todayIso = GysFormat.toIst(now).weekday;
    final goodToKnow = <Widget>[
      if (shop.homeMeasurement)
        _InfoRow(
          icon: AppIcons.alteration,
          title: l.filterHomeMeasurement,
          detail: _feeDetail(l, shop.homeMeasurementFeePaise, shop.homeMeasurementRadiusKm),
        ),
      if (shop.pickup)
        _InfoRow(
          icon: AppIcons.pin,
          title: l.filterPickup,
          detail: _feeDetail(l, shop.pickupFeePaise, shop.pickupRadiusKm),
        ),
      if (shop.express)
        _InfoRow(
          icon: AppIcons.dateRevised,
          title: l.filterExpress,
          detail: shop.expressSurchargePct == null ? null : l.expressSurcharge(shop.expressSurchargePct!),
        ),
      if (shop.serves.isNotEmpty)
        _InfoRow(
          icon: AppIcons.user,
          title: l.makesFor,
          detail: [
            for (final s in shop.serves)
              switch (s) {
                'women' => l.serveWomen,
                'men' => l.serveMen,
                _ => l.serveKids,
              },
          ].join(' · '),
        ),
      if (shop.languages.isNotEmpty)
        _InfoRow(
          icon: AppIcons.language,
          title: l.speaks,
          detail: [for (final x in shop.languages) languageEndonyms[x] ?? x].join(' · '),
        ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s40),
          children: [
            // ---------------------------------------------------------- header
            const AspectRatio(aspectRatio: 16 / 9, child: PhotoPlaceholder()),
            const SizedBox(height: AppSpacing.s16),
            Semantics(
              header: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: shop.name),
                    if (shop.womenTailorsVerified)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: AppSpacing.s8),
                          child: InlineIcon(
                            AppIcons.verified,
                            size: 20,
                            color: c.success,
                            semanticLabel: l.womenTailorsVerified,
                          ),
                        ),
                      ),
                  ],
                ),
                style: t.h1,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text('${shop.areaFor(lang)}, ${shop.cityFor(lang)}', style: t.bodyLg.copyWith(color: c.ink2)),
            const SizedBox(height: AppSpacing.s12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusPill(label: status.label, tone: status.tone, icon: status.icon),
            ),
            const SizedBox(height: AppSpacing.s8),
            if (shop.womenTailorsVerified) fact(AppIcons.verified, l.womenTailorsVerified, color: c.success),
            if (shop.ratingAvg != null)
              fact(
                AppIcons.star,
                l.ratingWithCount(shop.ratingAvg!.toStringAsFixed(1), shop.ratingCount),
                color: c.accent,
              ),
            if (shop.onTimePct != null) fact(AppIcons.checkCircle, l.onTimePct(shop.onTimePct!), color: c.success),
            if (shop.replyRatePct != null)
              fact(
                AppIcons.reply,
                shop.replyMedianMinutes == null
                    ? l.replyRateOnly(shop.replyRatePct!)
                    : l.replyStats(shop.replyRatePct!, shop.replyMedianMinutes!),
              ),
            if (!hasHistory) fact(AppIcons.reply, l.newOnDwaartak),
            if (shop.bookable.isNotEmpty && (shop.appDiscountPct > 0 || shop.freePickup)) ...[
              const SizedBox(height: AppSpacing.s16),
              AppOfferBanner(
                icon: shop.appDiscountPct > 0 ? AppIcons.discount : AppIcons.pickup,
                title: shop.appDiscountPct > 0 ? l.bannerDiscount(shop.appDiscountPct) : l.bannerFreePickup,
                body: l.bannerNote,
              ),
            ],

            // ---------------------------------------------------------- contact
            const SizedBox(height: AppSpacing.s20),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                if (phone != null) ...[
                  AppButton(
                    label: l.callShop,
                    icon: AppIcons.phone,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _open(context, ref, telUri(phone)),
                  ),
                  AppButton(
                    label: l.whatsappShop,
                    icon: AppIcons.whatsapp,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _open(context, ref, whatsappUri(phone)),
                  ),
                ],
                AppButton(
                  label: l.askTheShop,
                  icon: AppIcons.reply,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => openChatVia(context, () => ref.read(chatRepositoryProvider).openShopChat(shop.id)),
                ),
                AppButton(
                  label: l.directions,
                  icon: AppIcons.pin,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _open(context, ref, mapsUri(shop.lat, shop.lng)),
                ),
              ],
            ),

            // ---------------------------------------------------------- about
            if (shop.description case final d? when d.trim().isNotEmpty)
              section(l.aboutShop, [Text(d, style: t.bodyLg)]),
            if (goodToKnow.isNotEmpty) section(l.goodToKnow, goodToKnow),

            // ---------------------------------------------------------- prices
            if (groups.isNotEmpty)
              section(l.priceList, [
                for (final id in groupIds) ...[
                  PriceListSection(title: catName(id), rows: groups[id]!),
                  const SizedBox(height: AppSpacing.s16),
                ],
              ]),

            // ---------------------------------------------------------- hours
            if (shop.hours.isNotEmpty)
              section(l.openingHours, [
                for (var d = 1; d <= 7; d++)
                  _HoursRow(
                    day: f.weekday(d),
                    hours: [
                      for (final h in shop.hours.where((h) => h.weekday == d))
                        l.hoursRange(f.clock(h.opensMinute), f.clock(h.closesMinute)),
                    ],
                    closedLabel: l.closedAllDay,
                    today: d == todayIso,
                  ),
                for (final h in shop.holidays)
                  fact(
                    AppIcons.calendar,
                    [l.leaveRange(f.date(h.from, now: now), f.date(h.to, now: now)), ?h.note].join(' · '),
                    color: c.warning,
                  ),
              ]),

            // ---------------------------------------------------------- address
            section(l.addressTitle, [
              Text(shop.address, style: t.bodyLg),
              if (shop.landmark case final m?) Text(m, style: t.body.copyWith(color: c.ink2)),
              const SizedBox(height: AppSpacing.s12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  label: l.openInMaps,
                  icon: AppIcons.pin,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => _open(context, ref, mapsUri(shop.lat, shop.lng)),
                ),
              ),
            ]),

            // ---------------------------------------------------------- reviews
            section(l.reviewsTitle, [
              if (shop.visibleReviewCount == 0)
                Text(l.noReviewsBody, style: t.body.copyWith(color: c.ink2))
              else ...[
                RatingSummary(shop: shop),
                const SizedBox(height: AppSpacing.s16),
                for (final r in shop.reviews) ...[ReviewTile(review: r), const SizedBox(height: AppSpacing.s12)],
                if (shop.visibleReviewCount > shop.reviews.length)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: l.seeAllReviews(shop.visibleReviewCount),
                      variant: AppButtonVariant.secondary,
                      onPressed: () =>
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => ReviewsScreen(shop: shop))),
                    ),
                  ),
              ],
            ]),

            // ---------------------------------------------------------- report
            const SizedBox(height: AppSpacing.section),
            Divider(color: c.border, height: 1),
            const SizedBox(height: AppSpacing.s8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: l.reportShop,
                icon: AppIcons.alert,
                variant: AppButtonVariant.ghost,
                onPressed: () => unawaited(showReportSheet(context, ref, shop.id)),
              ),
            ),
          ],
        );
      },
    );
  }
}

String _feeDetail(AppLocalizations l, int? feePaise, int? km) {
  if (km == null) return feePaise == null || feePaise == 0 ? '' : GysFormat.rupees(feePaise);
  return feePaise == null || feePaise == 0 ? l.freeWithinKm(km) : l.feeWithinKm(GysFormat.rupees(feePaise), km);
}

/// Icon, title, and a quieter detail line.
class _InfoRow extends StatelessWidget {
  const new({required this.icon, required this.title, this.detail});

  final IconData icon;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final d = detail;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c.primary),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.title),
                if (d != null && d.isNotEmpty) Text(d, style: t.body.copyWith(color: c.ink2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mon   10:00 AM – 8:30 PM"; today in bold.
class _HoursRow extends StatelessWidget {
  const new({required this.day, required this.hours, required this.closedLabel, required this.today});

  final String day;
  final List<String> hours;
  final String closedLabel;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final style = (today ? t.title : t.body).copyWith(color: hours.isEmpty ? c.ink3 : c.ink);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 72, child: Text(day, style: style)),
          // One range per line, so a range never splits across lines.
          Expanded(child: Text(hours.isEmpty ? closedLabel : hours.join('\n'), style: style)),
        ],
      ),
    );
  }
}

/// Average, stars, count and a bar per star.
class RatingSummary extends StatelessWidget {
  const new({required this.shop, super.key});

  final ShopProfile shop;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final avg = shop.ratingAvg;
    final total = shop.visibleReviewCount;
    final most = shop.ratingBars.fold(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (avg != null) Text(avg.toStringAsFixed(1), style: t.display),
            if (avg != null) RatingStars(value: avg, semanticLabel: l.ratedOutOfFive(avg.toStringAsFixed(1))),
            const SizedBox(height: AppSpacing.s4),
            Text(l.reviewCount(total), style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
        const SizedBox(width: AppSpacing.s24),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < 5; i++)
                Semantics(
                  label: l.starsCount(5 - i, shop.ratingBars[i]),
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          child: Text('${5 - i}', style: t.bodySm.copyWith(color: c.ink2)),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: AppRadius.fullAll,
                            child: LinearProgressIndicator(
                              value: shop.ratingBars[i] / most,
                              minHeight: 6,
                              color: c.accent,
                              backgroundColor: c.surfaceSunken,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A [ReviewItem] as a [ReviewCard].
class ReviewTile extends ConsumerWidget {
  const new({required this.review, super.key});

  final ReviewItem review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ReviewCard(
      author: review.reviewerName,
      dateLabel: GysFormat(l).day(review.createdAt, now: ref.watch(nowProvider)()),
      rating: review.rating,
      ratingLabel: l.ratedOutOfFive('${review.rating}'),
      body: review.body,
      replyTitle: review.reply == null ? null : l.replyFromShop,
      reply: review.reply,
    );
  }
}

/// "Book now", pinned to the bottom of the shop page: the page's one
/// primary action.
class _BookBar extends StatelessWidget {
  const new({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s12, AppSpacing.screen, AppSpacing.s12),
              child: AppButton(label: label, icon: AppIcons.calendar, expand: true, onPressed: onPressed),
            ),
          ),
        ),
      ),
    );
  }
}
