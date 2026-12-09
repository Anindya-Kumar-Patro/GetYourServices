import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show shortJson;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProvider<Result<List<AuditEntry>>> adminAuditProvider =
    FutureProvider.autoDispose<Result<List<AuditEntry>>>((ref) => ref.watch(adminRepositoryProvider).audit(limit: 200));

/// The latest admin and sensitive actions: what, when, before, after, why.
class AuditPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    return AdminPage(
      title: l.navAudit,
      actions: [
        AppIconButton(
          icon: AppIcons.retry,
          tooltip: l.refreshAction,
          variant: AppIconButtonVariant.plain,
          onPressed: () => ref.invalidate(adminAuditProvider),
        ),
      ],
      children: [
        asyncBody(context, ref.watch(adminAuditProvider), () => ref.invalidate(adminAuditProvider), (entries) {
          if (entries.isEmpty) return Text(l.adminNothingHere);
          return SettingsGroup(
            children: [
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.action} · ${e.entity}', style: t.title.copyWith(color: c.ink)),
                      Text(f.dayTime(e.createdAt), style: t.bodySm.copyWith(color: c.ink2)),
                      if ((e.reason ?? '').isNotEmpty)
                        Text(l.auditReason(e.reason!), style: t.body.copyWith(color: c.ink)),
                      if (e.before != null)
                        SelectableText(l.auditBefore(shortJson(e.before)), style: t.bodySm.copyWith(color: c.ink2)),
                      if (e.after != null)
                        SelectableText(l.auditAfter(shortJson(e.after)), style: t.bodySm.copyWith(color: c.ink2)),
                    ],
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}
