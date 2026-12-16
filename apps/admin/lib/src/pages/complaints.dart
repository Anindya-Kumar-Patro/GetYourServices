import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show AdminShopScreen;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminReport>>, bool> adminReportsProvider = FutureProvider.autoDispose
    .family<Result<List<AdminReport>>, bool>(
      (ref, openOnly) => ref.watch(adminRepositoryProvider).reports(openOnly: openOnly),
    );

/// Customer reports about shops: open first; close with a note. One tab of
/// the Reports page.
class ShopComplaintsSection extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ShopComplaintsSection> createState() => _ShopComplaintsSectionState();
}

class _ShopComplaintsSectionState extends ConsumerState<ShopComplaintsSection> {
  bool _openOnly = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final repo = ref.read(adminRepositoryProvider);
    void reload() => ref.invalidate(adminReportsProvider(_openOnly));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppChip(label: l.showClosed, selected: !_openOnly, onSelected: (v) => setState(() => _openOnly = !v)),
        ),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(
          context,
          ref.watch(adminReportsProvider(_openOnly)),
          reload,
          (reports) => reports.isEmpty
              ? Text(l.adminNothingHere)
              : SettingsGroup(
                  children: [
                    for (final r in reports)
                      Padding(
                        key: ValueKey(r.id),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r.shopName} · ${reportReasonLabel(l, r.reason)}',
                              style: t.title.copyWith(color: c.ink),
                            ),
                            Text(f.dayTime(r.createdAt), style: t.bodySm.copyWith(color: c.ink2)),
                            if ((r.note ?? '').isNotEmpty)
                              SelectableText(r.note!, style: t.body.copyWith(color: c.ink)),
                            if ((r.resolution ?? '').isNotEmpty)
                              Text(l.auditReason(r.resolution!), style: t.bodySm.copyWith(color: c.ink2)),
                            Wrap(
                              spacing: AppSpacing.s8,
                              children: [
                                AppButton(
                                  label: l.openShop,
                                  variant: AppButtonVariant.ghost,
                                  onPressed: () => Navigator.of(
                                    context,
                                  ).push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: r.shopId))),
                                ),
                                if (r.status == 'open') ...[
                                  AppButton(
                                    label: l.reportActioned,
                                    variant: AppButtonVariant.secondary,
                                    onPressed: () => runAdminAction(
                                      context,
                                      (why) => repo.resolveReport(r.id, 'actioned', why),
                                      after: reload,
                                    ),
                                  ),
                                  AppButton(
                                    label: l.reportDismissed,
                                    variant: AppButtonVariant.ghost,
                                    onPressed: () => runAdminAction(
                                      context,
                                      (why) => repo.resolveReport(r.id, 'dismissed', why),
                                      after: reload,
                                    ),
                                  ),
                                ] else
                                  Text(
                                    r.status == 'actioned' ? l.reportActioned : l.reportDismissed,
                                    style: t.bodySm.copyWith(color: c.ink2),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
