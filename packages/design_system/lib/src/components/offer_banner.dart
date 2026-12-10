import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A shop's offer for booking in the app ("Book in the app, save 10%"):
/// a soft rose band with an icon, a title and a quieter line. Not a
/// button; the page's primary action stays the one maroon thing.
class AppOfferBanner extends StatelessWidget {
  const new({required this.icon, required this.title, this.body, super.key});

  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final b = body;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.primarySoft, borderRadius: AppRadius.mdAll),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.card),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 24, color: c.primary),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.title),
                    if (b != null) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(b, style: t.bodySm.copyWith(color: c.ink2)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
