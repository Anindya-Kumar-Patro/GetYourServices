import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

/// Customer home, built from real design-system pieces, for design review.
class HomePreview extends StatelessWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen - 8),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () {},
                    style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: t.label),
                    icon: Icon(AppIcons.pin, size: 20, color: c.primary),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(copy['area']),
                        const SizedBox(width: AppSpacing.s4),
                        Icon(AppIcons.chevronDown, size: 16, color: c.ink2),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {},
                    tooltip: copy['notifications'],
                    icon: const Icon(AppIcons.bell, size: 22),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s16),
              child: Text(copy['greeting'], style: t.h1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: SearchBar(
                hintText: copy['searchHint'],
                leading: Icon(AppIcons.search, size: 20, color: c.ink2),
                constraints: const BoxConstraints(minHeight: 52),
                padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.s16)),
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: Row(
                children: [
                  for (final (icon, key) in [
                    (AppIcons.stitching, 'stitching'),
                    (AppIcons.alteration, 'alteration'),
                    (AppIcons.laundry, 'laundry'),
                    (AppIcons.embroidery, 'embroidery'),
                    (AppIcons.fabric, 'fabric'),
                  ])
                    Expanded(child: _GroupTile(icon: icon, label: copy[key])),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            FilterChipRow(
              children: [
                AppChip(label: copy['womenTailors'], selected: true, onSelected: (_) {}),
                AppChip(label: copy['openNow'], selected: false, onSelected: (_) {}),
                AppChip(label: copy['express'], selected: false, onSelected: (_) {}),
              ],
            ),
            const SizedBox(height: AppSpacing.s20),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.s8, AppSpacing.s4),
              child: Row(
                children: [
                  Expanded(child: Text(copy['champions'], style: t.h3)),
                  TextButton(onPressed: () {}, child: Text(copy['seeAll'])),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: PartnerCard(
                name: copy['shopName'],
                meta: copy['shopMeta'],
                coverPlaceholder: copy['photoPlaceholder'],
                verified: true,
                verifiedLabel: copy['verified'],
                rating: '4.8 (126)',
                onTimeLabel: copy['onTime'],
                readyDateLabel: copy['readyBy'],
                action: AppButton(label: copy['bookVisit'], onPressed: () {}),
                onTap: () {},
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(copy['orderTitle'], style: t.label),
                          Text(copy['orderReady'], style: AppTypography.tabular(t.caption).copyWith(color: c.ink3)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    StatusPill(label: copy['inProgress'], tone: StatusTone.info),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: [
          NavigationDestination(icon: const Icon(AppIcons.home), label: copy['home']),
          NavigationDestination(icon: const Icon(AppIcons.search), label: copy['search']),
          NavigationDestination(icon: const Icon(AppIcons.orders), label: copy['orders']),
          NavigationDestination(icon: const Icon(AppIcons.profile), label: copy['profile']),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const new({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return PressScale(
      child: InkWell(
        onTap: () {},
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                child: Icon(icon, size: 24, color: c.primary),
              ),
              const SizedBox(height: AppSpacing.s8 - 2),
              Text(label, style: t.caption, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
