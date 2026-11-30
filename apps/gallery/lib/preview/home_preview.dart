import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

/// Customer home for a returning customer, built from design-system pieces.
///
/// Order of the page answers the customer's questions in turn:
/// "is my order ready?" → "what can I get done near me, at what price?" →
/// "which shop keeps its promise?" → "who's closest?"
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
          padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s32),
          children: [
            // Area + notifications.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () {},
                    style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: t.label),
                    icon: Icon(AppIcons.pin, size: 20, color: c.ink2),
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

            // Live order first.
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s4, AppSpacing.screen, 0),
              child: OrderCard(
                title: copy['orderItem'],
                shopName: copy['shop1'],
                statusLabel: copy['inProgress'],
                statusTone: StatusTone.info,
                readyLabel: copy['orderReady'],
                stepsDone: 4,
                stepsTotal: 7,
                progressLabel: copy['stepProgress'],
                onTap: () {},
              ),
            ),

            // Discovery.
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s32, AppSpacing.screen, AppSpacing.s16),
              child: Text(copy['heading'], style: t.h1),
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
            const SizedBox(height: AppSpacing.s16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (icon, key)) in [
                    (AppIcons.stitching, 'stitching'),
                    (AppIcons.alteration, 'alteration'),
                    (AppIcons.laundry, 'laundry'),
                    (AppIcons.embroidery, 'embroidery'),
                    (AppIcons.fabric, 'fabric'),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s8),
                    CategoryTile(icon: icon, label: copy[key], priceLabel: copy['${key}From'], onTap: () {}),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.s24),
            SectionHeader(title: copy['champions'], actionLabel: copy['seeAll'], onAction: () {}),
            const SizedBox(height: AppSpacing.s4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, (shop, onTime)) in [
                    ('shop1', 'onTime96'),
                    ('shop2', 'onTime91'),
                    ('shop3', 'onTime98'),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.s12),
                    SizedBox(
                      width: 152,
                      child: PartnerCard(
                        layout: PartnerCardLayout.portrait,
                        name: copy[shop],
                        area: copy['${shop}Area'],
                        photoPlaceholderLabel: copy['noPhotos'],
                        verified: true,
                        verifiedLabel: copy['verified'],
                        onTimeLabel: copy[onTime],
                        priceLabel: copy['${shop}Price'],
                        readyDateLabel: copy['${shop}Ready'],
                        onTap: () {},
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.s24),
            SectionHeader(title: copy['nearYou'], actionLabel: copy['seeAll'], onAction: () {}),
            const SizedBox(height: AppSpacing.s4),
            for (final (shop, rating, onTime) in [
              ('shop3', '4.6 (88)', 'onTime98'),
              ('shop1', '4.8 (126)', 'onTime96'),
              ('shop4', '4.7 (41)', null),
            ])
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.s12),
                child: PartnerCard(
                  name: copy[shop],
                  area: copy['${shop}Area'],
                  photoPlaceholderLabel: copy['noPhotos'],
                  verified: shop != 'shop4',
                  verifiedLabel: copy['verified'],
                  rating: rating,
                  onTimeLabel: onTime == null ? null : copy[onTime],
                  priceLabel: copy['${shop}Price'],
                  readyDateLabel: copy['${shop}Ready'],
                  onTap: () {},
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
