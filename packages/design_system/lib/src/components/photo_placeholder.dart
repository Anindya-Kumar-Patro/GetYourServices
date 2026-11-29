import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Stands in for a partner's work photo until one is uploaded.
///
/// Deliberately quiet: a sunken tile and a small image glyph. The ikat motif
/// is kept for empty states and the profile header, so it never becomes
/// wallpaper repeated down a list.
class PhotoPlaceholder extends StatelessWidget {
  const new({this.label, this.borderRadius = AppRadius.mdAll, super.key});

  /// Optional short caption, e.g. "No photos yet". Hidden on small tiles.
  final String? label;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      image: true,
      label: label,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: ColoredBox(
          color: c.surfaceSunken,
          child: LayoutBuilder(
            builder: (context, box) {
              final showLabel = label != null && box.maxWidth >= 120 && box.maxHeight >= 96;
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.image, size: 22, color: c.ink3),
                    if (showLabel) ...[
                      const SizedBox(height: AppSpacing.s4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                        child: Text(
                          label!,
                          style: t.caption.copyWith(color: c.ink3),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
