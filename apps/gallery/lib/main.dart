import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/gallery/groups.dart';
import 'package:gys_gallery/gallery/specimen.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:gys_gallery/preview/home_preview.dart';
import 'package:gys_gallery/preview/order_preview.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Keep only the Lucide glyphs we use in release builds.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const GalleryApp());
}

/// Review settings shared by every page.
@immutable
class GallerySettings {
  const new({this.dark = false, this.lang = 'en', this.textScale = 1, this.reduceMotion = false});

  final bool dark;
  final String lang;
  final double textScale;
  final bool reduceMotion;

  GallerySettings copyWith({bool? dark, String? lang, double? textScale, bool? reduceMotion}) => GallerySettings(
    dark: dark ?? this.dark,
    lang: lang ?? this.lang,
    textScale: textScale ?? this.textScale,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );
}

/// The design review app: every component in every state, with theme,
/// language, text size and reduced-motion switches.
class GalleryApp extends StatefulWidget {
  const new({super.key});

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  final ValueNotifier<GallerySettings> _settings = ValueNotifier(const GallerySettings());

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _settings,
      builder: (context, s, _) {
        final locale = Locale(s.lang);
        return MaterialApp(
          title: 'GetYourServices gallery',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(locale),
          darkTheme: AppTheme.dark(locale),
          themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
          locale: locale,
          supportedLocales: GysLocales.supported,
          localizationsDelegates: GysLocales.delegates,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(s.textScale),
                disableAnimations: s.reduceMotion || mq.disableAnimations,
              ),
              child: child!,
            );
          },
          home: GalleryHome(settings: _settings),
        );
      },
    );
  }
}

class GalleryHome extends StatelessWidget {
  const new({required this.settings, super.key});

  final ValueNotifier<GallerySettings> settings;

  @override
  Widget build(BuildContext context) {
    void open(String title, Widget Function(PreviewCopy) page) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page(PreviewCopy.of(settings.value.lang))));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const AppTopBar(title: 'Gallery'),
          SliverToBoxAdapter(child: _Controls(settings: settings)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s24, AppSpacing.screen, AppSpacing.s40),
            sliver: SliverList.list(
              children: [
                SettingsGroup(
                  title: 'Components',
                  children: [
                    for (final g in galleryGroups)
                      SettingsTile(
                        icon: g.icon,
                        title: g.title,
                        onTap: () => open(g.title, (k) => GroupPage(group: g, copy: k)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s24),
                SettingsGroup(
                  title: 'Screens',
                  children: [
                    SettingsTile(
                      icon: AppIcons.home,
                      title: 'Customer home',
                      onTap: () => open('home', (k) => HomePreview(copy: k)),
                    ),
                    SettingsTile(
                      icon: AppIcons.orders,
                      title: 'Order detail',
                      onTap: () => open('order', (k) => OrderPreview(copy: k)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Text(
                  'Odia and Hindi are machine drafts awaiting review. Shops, people and prices are placeholders.',
                  style: AppTypography.of(context).bodySm.copyWith(color: AppColors.of(context).ink3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const new({required this.settings});

  final ValueNotifier<GallerySettings> settings;

  @override
  Widget build(BuildContext context) {
    final s = settings.value;
    final t = AppTypography.forLocale(const Locale('en'), ink: AppColors.of(context).ink);
    void set(GallerySettings v) => settings.value = v;
    Widget row(String label, Widget control) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.label),
          const SizedBox(height: AppSpacing.s8 - 2),
          control,
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(
            'Theme',
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Light'), icon: Icon(AppIcons.lightMode)),
                ButtonSegment(value: true, label: Text('Dark'), icon: Icon(AppIcons.darkMode)),
              ],
              selected: {s.dark},
              onSelectionChanged: (v) => set(s.copyWith(dark: v.first)),
            ),
          ),
          row(
            'Language',
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'or', label: Text('ଓଡ଼ିଆ')),
                ButtonSegment(value: 'hi', label: Text('हिन्दी')),
              ],
              selected: {s.lang},
              onSelectionChanged: (v) => set(s.copyWith(lang: v.first)),
            ),
          ),
          row(
            'Text size',
            SegmentedButton<double>(
              segments: const [
                ButtonSegment(value: 1, label: Text('100%')),
                ButtonSegment(value: 1.3, label: Text('130%')),
                ButtonSegment(value: 2, label: Text('200%')),
              ],
              selected: {s.textScale},
              onSelectionChanged: (v) => set(s.copyWith(textScale: v.first)),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          SettingsTile.toggle(
            title: 'Reduce motion',
            subtitle: 'Same as Android “Remove animations”',
            switchValue: s.reduceMotion,
            onSwitch: (v) => set(s.copyWith(reduceMotion: v)),
          ),
        ],
      ),
    );
  }
}

/// One group of components, scrollable.
class GroupPage extends StatelessWidget {
  const new({required this.group, required this.copy, super.key});

  final GalleryGroup group;
  final PreviewCopy copy;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.back,
          tooltip: copy['back'],
          variant: AppIconButtonVariant.plain,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(group.title),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.s40),
        children: group.sections(context, copy),
      ),
    );
  }
}

/// The same sections laid out without scrolling, for golden screenshots.
class GroupSheet extends StatelessWidget {
  const new({required this.group, required this.copy, super.key});

  final GalleryGroup group;
  final PreviewCopy copy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.bg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...group.sections(context, copy),
          const SizedBox(height: AppSpacing.s24),
        ],
      ),
    );
  }
}
