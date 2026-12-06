import 'package:gys_design_system/src/components/overlays.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A locality customers pick from.
@immutable
class AreaOption {
  const new({required this.id, required this.name, this.detail, this.keywords = const []});

  final String id;

  /// In the UI language, e.g. "Saheed Nagar" / "ସହିଦ ନଗର".
  final String name;

  /// e.g. "Bhubaneswar 751007".
  final String? detail;

  /// Extra search terms: the name in other scripts, PIN, landmarks.
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        (detail?.toLowerCase().contains(q) ?? false) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// The area row at the top of home ("📍 Saheed Nagar ▾"), opening a
/// searchable sheet of areas.
class AreaPicker extends StatelessWidget {
  const new({
    required this.areas,
    required this.onSelected,
    required this.placeholder,
    required this.sheetTitle,
    required this.searchHint,
    required this.noResultsLabel,
    required this.closeLabel,
    this.selectedId,
    super.key,
  });

  final List<AreaOption> areas;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  /// When nothing is chosen: "Choose your area".
  final String placeholder;
  final String sheetTitle;
  final String searchHint;

  /// e.g. "No area matches. Try a nearby locality or PIN."
  final String noResultsLabel;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final selected = areas.where((a) => a.id == selectedId).firstOrNull;
    return Semantics(
      button: true,
      label: '$sheetTitle: ${selected?.name ?? placeholder}',
      excludeSemantics: true,
      child: PressScale(
        child: InkWell(
          borderRadius: AppRadius.smAll,
          onTap: () async {
            final id = await showAppBottomSheet<String>(
              context,
              tall: true,
              builder: (context) => AreaPickerSheet(
                areas: areas,
                selectedId: selectedId,
                title: sheetTitle,
                searchHint: searchHint,
                noResultsLabel: noResultsLabel,
                closeLabel: closeLabel,
                onSelected: (id) => Navigator.of(context).pop(id),
              ),
            );
            if (id != null) onSelected(id);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.pin, size: 18, color: c.ink2),
                  const SizedBox(width: AppSpacing.s4 + 2),
                  Flexible(
                    child: Text(
                      selected?.name ?? placeholder,
                      style: t.label.copyWith(color: selected == null ? c.ink2 : c.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Icon(AppIcons.chevronDown, size: 18, color: c.ink2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet body: search field and a filtered list. Public so it can be
/// shown on its own in the gallery and tested without a route.
class AreaPickerSheet extends StatefulWidget {
  const new({
    required this.areas,
    required this.title,
    required this.searchHint,
    required this.noResultsLabel,
    required this.closeLabel,
    required this.onSelected,
    this.selectedId,
    this.initialQuery = '',
    this.header,
    super.key,
  });

  final List<AreaOption> areas;
  final String? selectedId;

  /// Shown above the search field, e.g. "Use my current location".
  final Widget? header;
  final String title;
  final String searchHint;
  final String noResultsLabel;
  final String closeLabel;
  final ValueChanged<String> onSelected;
  final String initialQuery;

  @override
  State<AreaPickerSheet> createState() => _AreaPickerSheetState();
}

class _AreaPickerSheetState extends State<AreaPickerSheet> {
  late final TextEditingController _query = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final results = widget.areas.where((a) => a.matches(_query.text)).toList();
    return AppBottomSheet(
      title: widget.title,
      closeLabel: widget.closeLabel,
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.header case final h?) ...[h, const SizedBox(height: AppSpacing.s8)],
          TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            style: t.bodyLg,
            decoration: InputDecoration(
              hintText: widget.searchHint,
              prefixIcon: Icon(AppIcons.search, size: 20, color: c.ink2),
              fillColor: c.surfaceSunken,
              enabledBorder: const OutlineInputBorder(borderRadius: AppRadius.smAll, borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Expanded(
            child: results.isEmpty
                // A list, so the message scrolls instead of clipping when the
                // keyboard is up or text is large.
                ? ListView(
                    padding: const EdgeInsets.only(top: AppSpacing.s24),
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Column(
                          children: [
                            Icon(AppIcons.noResults, size: 28, color: c.ink3),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              widget.noResultsLabel,
                              style: t.body.copyWith(color: c.ink2),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: results.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: c.border),
                    itemBuilder: (context, i) {
                      final a = results[i];
                      final sel = a.id == widget.selectedId;
                      return Semantics(
                        selected: sel,
                        child: ListTile(
                          minTileHeight: 56,
                          contentPadding: EdgeInsets.zero,
                          title: Text(a.name, style: t.body.copyWith(fontWeight: sel ? FontWeight.w600 : null)),
                          subtitle: a.detail == null ? null : Text(a.detail!, style: t.bodySm.copyWith(color: c.ink2)),
                          trailing: sel ? Icon(AppIcons.check, color: c.primary) : null,
                          onTap: () => widget.onSelected(a.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// A language the app speaks.
@immutable
class LanguageOption {
  const new({required this.code, required this.nativeName, required this.englishName});

  /// "en", "or", "hi".
  final String code;

  /// Always in its own script: "ଓଡ଼ିଆ", "हिन्दी", "English".
  final String nativeName;

  /// "Odia", "Hindi" — so a helper can find it in any UI language.
  final String englishName;
}

/// Large radio cards, each language written in its own script and font.
/// Used on first launch and in Settings.
class LanguageSwitcher extends StatelessWidget {
  const new({required this.options, required this.selected, required this.onChanged, super.key});

  final List<LanguageOption> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final m = AppMotion.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, o) in options.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s12),
          Builder(
            builder: (context) {
              final sel = o.code == selected;
              // Each name uses the type scale of its own script, so Odia and
              // Hindi get their fonts and taller line height here too.
              final own = AppTypography.forLocale(Locale(o.code), ink: c.ink);
              final ui = AppTypography.of(context);
              return Semantics(
                selected: sel,
                inMutuallyExclusiveGroup: true,
                button: true,
                label: o.code == 'en' ? o.nativeName : '${o.nativeName}, ${o.englishName}',
                excludeSemantics: true,
                child: PressScale(
                  child: Material(
                    color: sel ? c.primarySoft : c.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                      side: BorderSide(color: sel ? c.primary : c.border, width: sel ? 1.5 : 1),
                    ),
                    child: InkWell(
                      borderRadius: AppRadius.mdAll,
                      onTap: () => onChanged(o.code),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.card, vertical: AppSpacing.s12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(o.nativeName, style: own.h3.copyWith(color: sel ? c.primary : c.ink)),
                                  if (o.code != 'en') Text(o.englishName, style: ui.bodySm.copyWith(color: c.ink2)),
                                ],
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: m.micro,
                              switchInCurve: AppMotion.microCurve,
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.9, end: 1).animate(a),
                                  child: child,
                                ),
                              ),
                              child: sel
                                  ? Icon(AppIcons.checkCircle, key: const ValueKey(true), color: c.primary)
                                  : Icon(AppIcons.radioOff, key: const ValueKey(false), color: c.ink3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
