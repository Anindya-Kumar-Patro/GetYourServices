import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/counter.dart';
import 'package:gys_partner/src/documents.dart';
import 'package:gys_partner/src/location_sheet.dart';
import 'package:gys_partner/src/photos.dart';
import 'package:gys_partner/src/price_list.dart';
import 'package:gys_partner/src/requests.dart';
import 'package:gys_partner/src/shop_tab.dart' show HoursLoader;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// What the shop `partnerId` still needs before it can be sent for approval.
final FutureProviderFamily<Result<List<SetupStep>>, String> setupChecklistProvider = FutureProvider.autoDispose
    .family<Result<List<SetupStep>>, String>(
      (ref, partnerId) => ref.watch(shopSetupRepositoryProvider).checklist(partnerId),
    );

/// Localised pill for a shop's status. Tone and icon come with the text.
StatusPill shopStatusPill(AppLocalizations l, ShopStatus status) {
  final (label, tone) = switch (status) {
    ShopStatus.draft => (l.shopStatusDraft, StatusTone.neutral),
    ShopStatus.submitted => (l.shopStatusSubmitted, StatusTone.info),
    ShopStatus.underReview => (l.shopStatusUnderReview, StatusTone.info),
    ShopStatus.live => (l.shopStatusLive, StatusTone.success),
    ShopStatus.rejected => (l.shopStatusRejected, StatusTone.warning),
    ShopStatus.suspended => (l.shopStatusSuspended, StatusTone.error),
  };
  return StatusPill(label: label, tone: tone, semanticsPrefix: l.statusWord);
}

/// Partner Home. Until the shop is live it shows where the shop stands:
/// the setup checklist (owner and manager), "we're checking your shop",
/// the admin's reason when sent back or paused. Live: today's work (orders
/// arrive with quick jobs).
class PartnerHome extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(currentShopProvider);
    if (shop == null) return const SizedBox.shrink();
    final l = context.l10n;
    final t = AppTypography.of(context);
    final canSetUp = shop.role == 'owner' || shop.role == 'manager';

    final body = switch (shop.status) {
      ShopStatus.live => [
        NewRequestsSection(partnerId: shop.partnerId),
        ActiveOrdersSection(partnerId: shop.partnerId),
      ],
      ShopStatus.submitted || ShopStatus.underReview => [_Notice(title: l.reviewTitle, body: l.reviewBody)],
      ShopStatus.suspended => [_Notice(title: l.suspendedTitle, body: l.suspendedBody, reason: shop.statusReason)],
      ShopStatus.draft ||
      ShopStatus.rejected when !canSetUp => [_Notice(title: l.shopSetupTitle, body: l.setupStaffBody)],
      ShopStatus.draft => [
        _Notice(title: l.shopSetupTitle, body: l.shopSetupBody),
        _Checklist(partnerId: shop.partnerId),
      ],
      ShopStatus.rejected => [
        _Notice(title: l.rejectedTitle, body: l.rejectedBody, reason: shop.statusReason),
        _Checklist(partnerId: shop.partnerId),
      ],
    };

    return RefreshIndicator(
      onRefresh: () async {
        // The gate keeps this page while the shop list reloads (status may
        // have changed: approved, sent back).
        ref
          ..invalidate(membershipsProvider)
          ..invalidate(notificationsProvider);
        if (shop.status == ShopStatus.live) {
          ref
            ..invalidate(shopRequestsProvider(shop.partnerId))
            ..invalidate(shopActiveOrdersProvider(shop.partnerId));
        }
        if (shop.status.settingUp && canSetUp) {
          ref.invalidate(setupChecklistProvider(shop.partnerId));
          await ref.read(setupChecklistProvider(shop.partnerId).future);
        } else {
          await ref.read(membershipsProvider.future);
        }
      },
      child: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(side, AppSpacing.screen, side, AppSpacing.s40),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Semantics(header: true, child: Text(shop.shopName, style: t.h2)),
                  ),
                  if (shop.status == ShopStatus.live) ChatsButton(partnerId: shop.partnerId),
                  const NotificationBell(),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Align(alignment: AlignmentDirectional.centerStart, child: shopStatusPill(l, shop.status)),
              const SizedBox(height: AppSpacing.s24),
              for (final (i, w) in body.indexed) ...[if (i > 0) const SizedBox(height: AppSpacing.s24), w],
            ],
          );
        },
      ),
    );
  }
}

/// A title, a line of explanation and, when admin gave one, their reason.
class _Notice extends StatelessWidget {
  const new({required this.title, required this.body, this.reason});

  final String title;
  final String body;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.h3),
        const SizedBox(height: AppSpacing.s8),
        Text(body, style: t.body.copyWith(color: c.ink2)),
        if (reason case final r? when r.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s12),
          Text(l.statusReason(r.trim()), style: t.body.copyWith(color: c.ink)),
        ],
      ],
    );
  }
}

class _Checklist extends ConsumerWidget {
  const new({required this.partnerId});

  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final shop = ref.watch(currentShopProvider);
    final isOwner = shop?.isOwner ?? false;
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    return switch (ref.watch(setupChecklistProvider(partnerId))) {
      AsyncValue(value: Ok(value: final steps)) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.setupProgress(steps.requiredDone, steps.requiredCount), style: t.bodySm.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s16),
          SettingsGroup(
            title: l.checklistTitle,
            children: [
              for (final s in steps)
                ChecklistTile(
                  title: _title(l, s.item),
                  done: s.done,
                  stateLabel: s.done ? l.setupDone : l.setupToDo,
                  detail: s.done
                      ? null
                      : !s.required
                      ? l.setupOptional
                      : s.need > 1
                      ? l.setupCount(s.have, s.need)
                      : null,
                  onTap: switch (s.item) {
                    SetupItem.location => () => setShopLocation(context, partnerId),
                    SetupItem.hours => () => open(HoursLoader(partnerId: partnerId)),
                    SetupItem.services when shop != null => () => open(PriceListScreen(shop: shop)),
                    SetupItem.frontPhoto ||
                    SetupItem.insidePhoto ||
                    SetupItem.workPhotos => () => open(PhotosScreen(partnerId: partnerId)),
                    SetupItem.idProof ||
                    SetupItem.shopProof when isOwner => () => open(DocumentsScreen(partnerId: partnerId)),
                    SetupItem.agreement when isOwner => () => open(AgreementScreen(partnerId: partnerId)),
                    _ => null,
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          if (!isOwner)
            Text(l.ownerSubmits, style: t.bodySm.copyWith(color: c.ink2))
          else if (steps.readyToSubmit)
            _SubmitButton(partnerId: partnerId)
          else
            Text(l.submitNotReady, style: t.bodySm.copyWith(color: c.ink2)),
        ],
      ),
      AsyncValue(value: Err()) || AsyncError() => ErrorState(
        title: l.somethingWrong,
        body: l.checklistLoadError,
        retryLabel: l.retry,
        onRetry: () => ref.invalidate(setupChecklistProvider(partnerId)),
      ),
      _ => SkeletonScope(
        semanticLabel: l.loadingChecklist,
        child: const Column(
          children: [
            SkeletonCard(),
            SizedBox(height: AppSpacing.s12),
            SkeletonCard(),
          ],
        ),
      ),
    };
  }

  static String _title(AppLocalizations l, SetupItem item) => switch (item) {
    SetupItem.location => l.setupLocation,
    SetupItem.hours => l.setupHours,
    SetupItem.services => l.setupServices,
    SetupItem.frontPhoto => l.setupFrontPhoto,
    SetupItem.insidePhoto => l.setupInsidePhoto,
    SetupItem.workPhotos => l.setupWorkPhotos,
    SetupItem.idProof => l.setupIdProof,
    SetupItem.shopProof => l.setupShopProof,
    SetupItem.agreement => l.setupAgreement,
  };
}

/// "Send for approval": confirm, submit, then Home shows "We're checking".
class _SubmitButton extends ConsumerStatefulWidget {
  const new({required this.partnerId});

  final String partnerId;

  @override
  ConsumerState<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends ConsumerState<_SubmitButton> {
  bool _busy = false;

  Future<void> _submit() async {
    final l = context.l10n;
    final ok = await AppDialog.show(
      context,
      AppDialog(title: l.submitTitle, body: l.submitBody, confirmLabel: l.sendForApproval, cancelLabel: l.cancel),
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(shopMediaRepositoryProvider).submit(widget.partnerId);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        AppToast.show(context, message: l.submitted, tone: AppToastTone.success);
        // The shop's status comes with the shop list.
        ref.invalidate(membershipsProvider);
      case Err():
        ref.invalidate(setupChecklistProvider(widget.partnerId));
        AppToast.show(context, message: l.submitFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) =>
      AppButton(label: context.l10n.sendForApproval, expand: true, haptic: true, loading: _busy, onPressed: _submit);
}
