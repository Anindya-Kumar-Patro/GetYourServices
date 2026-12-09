import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Shops with GST or Udyam numbers, or documents waiting to be checked.
class GstPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    const key = (null, '');
    return AdminPage(
      title: l.navGst,
      children: [
        Text(l.gstHeader, style: t.body.copyWith(color: c.ink2)),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(context, ref.watch(adminShopsProvider(key)), () => ref.invalidate(adminShopsProvider(key)), (all) {
          final shops = [
            for (final s in all)
              if (s.gst != null || s.udyam != null || s.documentsPending > 0) s,
          ]..sort((a, b) => b.documentsPending.compareTo(a.documentsPending));
          if (shops.isEmpty) return Text(l.adminNothingHere);
          return SettingsGroup(
            children: [
              for (final s in shops)
                AdminShopTile(
                  key: ValueKey(s.id),
                  shop: s,
                  extra: l.gstLine(s.gst ?? l.notSet, s.udyam ?? l.notSet),
                  onTap: () async {
                    await Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: s.id)));
                    ref.invalidate(adminShopsProvider(key));
                  },
                ),
            ],
          );
        }),
      ],
    );
  }
}
