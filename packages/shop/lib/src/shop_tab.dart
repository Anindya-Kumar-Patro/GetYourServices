import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:gys_shop/src/booking_settings.dart';
import 'package:gys_shop/src/documents.dart';
import 'package:gys_shop/src/fees.dart';
import 'package:gys_shop/src/home.dart' show setupChecklistProvider;
import 'package:gys_shop/src/hours.dart';
import 'package:gys_shop/src/leave.dart';
import 'package:gys_shop/src/photos.dart';
import 'package:gys_shop/src/price_list.dart';
import 'package:gys_shop/src/shop_details.dart';
import 'package:gys_shop/src/staff.dart';
import 'package:material_ui/material_ui.dart';

/// Details, hours and upcoming leave of the shop `partnerId`.
final FutureProviderFamily<Result<ShopSettings>, String> shopSettingsProvider = FutureProvider.autoDispose
    .family<Result<ShopSettings>, String>(
      (ref, partnerId) => ref.watch(shopSetupRepositoryProvider).profile(partnerId),
    );

/// After a save: the Shop tab and the Home checklist read again.
void refreshShop(WidgetRef ref, String partnerId) {
  ref
    ..invalidate(shopSettingsProvider(partnerId))
    ..invalidate(setupChecklistProvider(partnerId));
}

/// Owner and manager only (the database enforces the same).
bool canEditShop(ShopMembership shop) => shop.role == 'owner' || shop.role == 'manager';

/// Labels for `partners.serves`.
String serveLabel(AppLocalizations l, String code) => switch (code) {
  'women' => l.serveWomen,
  'men' => l.serveMen,
  _ => l.serveKids,
};

/// The Shop tab: everything customers read about the shop, one row each.
/// Price list, photos, documents and staff join as their steps land.
class ShopTab extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(currentShopProvider);
    if (shop == null) return const SizedBox.shrink();
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    final List<Widget> body;
    if (!canEditShop(shop)) {
      body = [Text(l.staffCantEditShop, style: t.body.copyWith(color: c.ink2))];
    } else {
      body = switch (ref.watch(shopSettingsProvider(shop.partnerId))) {
        AsyncValue(value: Ok(value: final s)) => [
          Text(l.shopTabBody, style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s24),
          SettingsGroup(
            children: [
              SettingsTile(
                icon: shop.isSalon ? AppIcons.hair : AppIcons.garment,
                title: l.priceList,
                subtitle: switch (ref.watch(priceListProvider(shop.partnerId)).value?.valueOrNull) {
                  final PriceList p => l.priceListSummary(p.services.length + p.stock.length),
                  null => null,
                },
                onTap: () => _open(context, PriceListScreen(shop: shop)),
              ),
              SettingsTile(
                icon: AppIcons.image,
                title: l.photosTitle,
                subtitle: switch (ref.watch(shopPhotosProvider(shop.partnerId)).value?.valueOrNull) {
                  final List<ShopPhoto> p => switch (p.where((x) => x.kind == PhotoKind.work).length) {
                    < minWorkPhotos && final n => l.workPhotosProgress(n, minWorkPhotos),
                    final n => l.workPhotosCount(n),
                  },
                  null => null,
                },
                onTap: () => _open(context, PhotosScreen(partnerId: shop.partnerId)),
              ),
              SettingsTile(
                icon: AppIcons.stitching,
                title: l.shopDetailsTitle,
                subtitle: _detailsSummary(l, s.details),
                onTap: () => _open(
                  context,
                  ShopDetailsScreen(
                    partnerId: shop.partnerId,
                    initial: s.details,
                    isOwner: shop.isOwner,
                    isSalon: shop.isSalon,
                  ),
                ),
              ),
              if (shop.isSalon)
                SettingsTile(
                  icon: AppIcons.seats,
                  title: l.bookingSettingsTitle,
                  subtitle: l.bookingSettingsSummary(s.booking.seats, s.booking.slotStepMin),
                  onTap: () => _open(
                    context,
                    BookingSettingsScreen(partnerId: shop.partnerId, initial: s.booking, hours: s.hours),
                  ),
                ),
              SettingsTile(
                icon: AppIcons.clock,
                title: l.openingHours,
                subtitle: s.hours.isEmpty ? l.hoursNotSet : l.hoursSummary({for (final h in s.hours) h.weekday}.length),
                onTap: () => _open(context, HoursScreen(partnerId: shop.partnerId, initial: s.hours)),
              ),
              SettingsTile(
                icon: AppIcons.calendar,
                title: l.leaveTitle,
                subtitle: s.leave.isEmpty ? l.noLeave : l.leaveSummary(s.leave.length),
                onTap: () => _open(context, LeaveScreen(partnerId: shop.partnerId)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          if (shop.isOwner)
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: AppIcons.staff,
                  title: l.staffTitle,
                  subtitle: switch (ref.watch(staffProvider(shop.partnerId)).value?.valueOrNull) {
                    (final List<StaffMember> m, _) => l.staffSummary(
                      m.where((x) => x.status != MemberStatus.removed).length,
                    ),
                    null => null,
                  },
                  onTap: () => _open(context, StaffScreen(shop: shop)),
                ),
                SettingsTile(
                  icon: AppIcons.verified,
                  title: l.documentsTitle,
                  onTap: () => _open(context, DocumentsScreen(partnerId: shop.partnerId)),
                ),
                SettingsTile(
                  icon: AppIcons.edit,
                  title: l.setupAgreement,
                  subtitle: switch (ref.watch(agreementProvider(shop.partnerId)).value?.valueOrNull) {
                    AgreementState(needed: true) => l.agreementToAccept,
                    AgreementState() => l.agreementDone,
                    null => null,
                  },
                  onTap: () => _open(context, AgreementScreen(partnerId: shop.partnerId)),
                ),
                SettingsTile(
                  icon: AppIcons.discount,
                  title: l.feeTitle,
                  subtitle: feeSummary(l, ref.watch(feeMonthsProvider(shop.partnerId)).value?.valueOrNull),
                  onTap: () => _open(context, FeesScreen(shop: shop)),
                ),
              ],
            )
          else
            Text(l.ownerOnlyDocuments, style: t.bodySm.copyWith(color: c.ink2)),
        ],
        AsyncValue(value: Err()) || AsyncError() => [
          ErrorState(
            title: l.somethingWrong,
            body: l.shopDetailsLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopSettingsProvider(shop.partnerId)),
          ),
        ],
        _ => [
          SkeletonScope(
            semanticLabel: l.shopDetailsTitle,
            child: const Column(
              children: [
                SkeletonCard(),
                SizedBox(height: AppSpacing.s12),
                SkeletonCard(),
              ],
            ),
          ),
        ],
      };
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(shopSettingsProvider(shop.partnerId))
          ..invalidate(priceListProvider(shop.partnerId))
          ..invalidate(shopPhotosProvider(shop.partnerId));
        await ref.read(shopSettingsProvider(shop.partnerId).future);
      },
      child: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(side, AppSpacing.screen, side, AppSpacing.s40),
            children: [
              Semantics(header: true, child: Text(l.shop, style: t.h2)),
              const SizedBox(height: AppSpacing.s8),
              ...body,
            ],
          );
        },
      ),
    );
  }

  static void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  static String _detailsSummary(AppLocalizations l, ShopDetails d) {
    final parts = [for (final x in d.languages) languageEndonyms[x] ?? x, for (final x in d.serves) serveLabel(l, x)];
    if (parts.isEmpty && (d.description ?? '').trim().isEmpty) return l.notFilledIn;
    return parts.isEmpty ? d.description!.trim() : parts.join(' · ');
  }
}

/// The hours editor, opened from the Home checklist: loads the week first.
class HoursLoader extends ConsumerWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return switch (ref.watch(shopSettingsProvider(partnerId))) {
      AsyncValue(value: Ok(value: final s)) => HoursScreen(partnerId: partnerId, initial: s.hours),
      AsyncValue(value: Err()) || AsyncError() => Scaffold(
        appBar: backAppBar(context),
        body: ErrorState(
          title: l.somethingWrong,
          body: l.shopDetailsLoadError,
          retryLabel: l.retry,
          onRetry: () => ref.invalidate(shopSettingsProvider(partnerId)),
        ),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}
