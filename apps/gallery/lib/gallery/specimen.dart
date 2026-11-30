import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

/// One page of the gallery: a group of related components.
@immutable
class GalleryGroup {
  const new({required this.id, required this.title, required this.icon, required this.sections});

  /// Stable id, used in golden file names.
  final String id;

  /// Developer-facing; not translated.
  final String title;
  final IconData icon;
  final List<Widget> Function(BuildContext context, PreviewCopy copy) sections;
}

/// A component name and its specimens.
class GallerySection extends StatelessWidget {
  const new({required this.title, required this.children, this.bleed = false, super.key});

  /// Component name, e.g. "AppButton". Developer-facing.
  final String title;
  final List<Widget> children;

  /// Children manage their own side padding (scrolling rows, headers).
  final bool bleed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = EdgeInsets.symmetric(horizontal: bleed ? 0 : AppSpacing.screen);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s24, bottom: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Component names are code, so they stay Latin in every locale.
                Text(title, style: AppTypography.forLocale(const Locale('en'), ink: c.ink).h3),
                const SizedBox(height: AppSpacing.s4),
                Divider(color: c.border, height: 1),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s16),
            Padding(padding: pad, child: child),
          ],
        ],
      ),
    );
  }
}

/// A state name above one specimen, e.g. "disabled".
class Spec extends StatelessWidget {
  const new(this.label, this.child, {this.bleed = false, super.key});

  final String label;
  final Widget child;

  /// The child pads itself; the label still lines up with the screen edge.
  final bool bleed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final en = AppTypography.forLocale(const Locale('en'), ink: c.ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: bleed ? AppSpacing.screen : 0),
          child: Text(label, style: en.caption.copyWith(color: c.ink3)),
        ),
        const SizedBox(height: AppSpacing.s8 - 2),
        child,
      ],
    );
  }
}

/// A bordered, clipped box that stands in for a phone screen region, for
/// specimens that are normally full-screen (sheets, dialogs, app bars).
class Frame extends StatelessWidget {
  const new({required this.child, this.height, this.color, super.key});

  final Widget child;
  final double? height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color ?? c.bg, borderRadius: AppRadius.lgAll),
      // Drawn on top so full-bleed content never hides the edge.
      foregroundDecoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: c.border),
      ),
      child: MediaQuery.removePadding(context: context, removeTop: true, removeBottom: true, child: child),
    );
  }
}
