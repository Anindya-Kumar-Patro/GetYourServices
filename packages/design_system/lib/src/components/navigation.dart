import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// One top-level destination.
@immutable
class AppNavDestination {
  const new({required this.icon, required this.label, this.selectedIcon, this.badge});

  final IconData icon;
  final IconData? selectedIcon;

  /// Always visible under the icon.
  final String label;

  /// e.g. "2" active orders. Null hides the badge.
  final String? badge;
}

/// Bottom navigation with four tabs and labels always shown.
///
/// Label text scaling is capped at 1.5× and the bar grows taller instead of
/// clipping, so labels stay legible at 200% system font size without the bar
/// eating a third of a small screen.
class AppBottomNav extends StatelessWidget {
  const new({required this.destinations, required this.selectedIndex, required this.onSelected, super.key});

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double _maxLabelScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _maxLabelScale);
    final t = AppTypography.of(context);
    final labelSize = t.caption.fontSize ?? 12;
    final lineHeight = labelSize * (t.caption.height ?? 1.3);
    final extra = scale.scale(lineHeight) - lineHeight;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scale),
      child: NavigationBar(
        height: 80 + extra,
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: _withBadge(d.icon, d.badge, context),
              selectedIcon: _withBadge(d.selectedIcon ?? d.icon, d.badge, context),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

Widget _withBadge(IconData icon, String? badge, BuildContext context) {
  final c = AppColors.of(context);
  if (badge == null) return Icon(icon);
  return Badge(label: Text(badge), backgroundColor: c.primary, textColor: c.onPrimary, child: Icon(icon));
}

/// Picks the navigation for the window: a bottom bar on phones, a rail
/// beside the content from 600 dp (foldables unfolded, tablets, landscape).
class AppNavScaffold extends StatelessWidget {
  const new({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.body,
    super.key,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget body;

  /// Material's compact/medium window-size boundary.
  static const double railBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final wide = MediaQuery.sizeOf(context).width >= railBreakpoint;
    if (!wide) {
      return Scaffold(
        body: body,
        bottomNavigationBar: AppBottomNav(
          destinations: destinations,
          selectedIndex: selectedIndex,
          onSelected: onSelected,
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppBottomNav._maxLabelScale,
            child: NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelected,
              labelType: NavigationRailLabelType.all,
              backgroundColor: c.bg,
              indicatorColor: c.primarySoft,
              groupAlignment: -0.85,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: _withBadge(d.icon, d.badge, context),
                    selectedIcon: _withBadge(d.selectedIcon ?? d.icon, d.badge, context),
                    label: Text(d.label),
                  ),
              ],
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: c.border),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// A large title that collapses into the toolbar as the page scrolls.
/// Use as the first sliver of a [CustomScrollView].
///
/// Expanded: the title in Fraunces (h1) under the toolbar. Collapsed: the
/// same title at h3 in the toolbar. The two cross-fade around the midpoint
/// so the title is never shown twice.
class AppTopBar extends StatelessWidget {
  const new({required this.title, this.leading, this.actions = const [], this.bottom, super.key});

  final String title;
  final Widget? leading;
  final List<Widget> actions;

  /// Optional content pinned under the toolbar, e.g. an OfflineBanner.
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final lineH = scaler.scale(t.h1.fontSize!) * (t.h1.height ?? 1.2);
    // Two lines allowed once text is large, so long Odia titles still fit.
    final lines = scaler.scale(10) > 13 ? 2 : 1;
    final titleBlock = lineH * lines + AppSpacing.s12;
    final bottomH = bottom?.preferredSize.height ?? 0;

    return SliverAppBar(
      pinned: true,
      leading: leading,
      actions: [
        ...actions,
        const SizedBox(width: AppSpacing.s4),
      ],
      backgroundColor: c.bg,
      surfaceTintColor: const Color(0x00000000),
      scrolledUnderElevation: 0,
      expandedHeight: kToolbarHeight + titleBlock + bottomH,
      bottom: bottom,
      flexibleSpace: LayoutBuilder(
        builder: (context, box) {
          final settings = context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>()!;
          final range = settings.maxExtent - settings.minExtent;
          final open = range <= 0 ? 0.0 : ((settings.currentExtent - settings.minExtent) / range).clamp(0.0, 1.0);
          final large = Curves.easeOut.transform(((open - 0.35) / 0.65).clamp(0.0, 1.0));
          final small = 1 - Curves.easeOut.transform((open / 0.35).clamp(0.0, 1.0));
          final topPad = MediaQuery.paddingOf(context).top;
          return Stack(
            fit: StackFit.expand,
            children: [
              // A hairline appears as the bar collapses, so content that
              // scrolls under it has an edge to pass beneath.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Opacity(
                  opacity: small,
                  child: Divider(height: 1, thickness: 1, color: c.border),
                ),
              ),
              // Collapsed: in the toolbar, beside the leading button.
              Positioned(
                top: topPad,
                height: kToolbarHeight,
                left: leading == null ? AppSpacing.screen : 72,
                right: 56.0 * actions.length + AppSpacing.s8,
                child: ExcludeSemantics(
                  excluding: small < 0.5,
                  child: Opacity(
                    opacity: small,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(title, style: t.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ),
              // Expanded: the large title under the toolbar.
              Positioned(
                left: AppSpacing.screen,
                right: AppSpacing.screen,
                bottom: bottomH + AppSpacing.s8,
                child: ExcludeSemantics(
                  excluding: large < 0.5,
                  child: Opacity(
                    opacity: large,
                    child: Transform.translate(
                      offset: Offset(0, (1 - large) * 8),
                      child: Semantics(
                        header: true,
                        child: Text(title, style: t.h1, maxLines: lines, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
