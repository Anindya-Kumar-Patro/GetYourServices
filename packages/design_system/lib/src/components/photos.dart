import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:gys_design_system/src/components/app_button.dart';
import 'package:gys_design_system/src/components/photo_placeholder.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/press_scale.dart';
import 'package:gys_design_system/src/theme/app_theme.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// A photo in a grid or the viewer. [image] null draws a quiet placeholder,
/// so screens can be built before any real photo exists.
@immutable
class AppPhoto {
  const new({required this.semanticLabel, this.image});

  final ImageProvider? image;

  /// e.g. "Blouse with boat neck, photo 2 of 6".
  final String semanticLabel;
}

/// A three-column grid of square photos. Past [maxVisible] the last tile
/// shows "+N". Tapping opens [PhotoViewer] through [onOpen].
class PhotoGrid extends StatelessWidget {
  const new({
    required this.photos,
    required this.heroTagPrefix,
    this.onOpen,
    this.maxVisible = 6,
    this.moreLabel,
    this.addLabel,
    this.onAdd,
    this.emptyLabel,
    super.key,
  });

  final List<AppPhoto> photos;

  /// Hero tags are "$heroTagPrefix-$index".
  final String heroTagPrefix;
  final ValueChanged<int>? onOpen;
  final int maxVisible;

  /// e.g. (3) → "3 more photos". The tile itself shows "+3".
  final String Function(int hidden)? moreLabel;

  /// Partner side: an "Add photo" tile first in the grid.
  final String? addLabel;
  final VoidCallback? onAdd;

  /// Shown when there are no photos and no add tile.
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final showAdd = onAdd != null && addLabel != null;
    final room = showAdd ? maxVisible - 1 : maxVisible;
    final visible = photos.length > room ? room : photos.length;
    final hidden = photos.length - visible;

    if (photos.isEmpty && !showAdd) {
      return AspectRatio(aspectRatio: 3, child: PhotoPlaceholder(label: emptyLabel));
    }

    final tiles = <Widget>[
      if (showAdd)
        Semantics(
          button: true,
          label: addLabel,
          excludeSemantics: true,
          child: PressScale(
            child: Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.smAll,
                side: BorderSide(color: c.border),
              ),
              child: InkWell(
                onTap: onAdd,
                borderRadius: AppRadius.smAll,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(AppIcons.addPhoto, size: 24, color: c.primary),
                    const SizedBox(height: AppSpacing.s4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                      child: Text(
                        addLabel!,
                        style: t.caption.copyWith(color: c.primary, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      for (var i = 0; i < visible; i++)
        _GridTile(
          photo: photos[i],
          heroTag: '$heroTagPrefix-$i',
          moreCount: i == visible - 1 && hidden > 0 ? hidden : 0,
          moreLabel: moreLabel,
          onTap: onOpen == null ? null : () => onOpen!(i),
        ),
    ];

    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: AppSpacing.s4,
      crossAxisSpacing: AppSpacing.s4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: tiles,
    );
  }
}

class _GridTile extends StatelessWidget {
  const new({required this.photo, required this.heroTag, required this.moreCount, this.moreLabel, this.onTap});

  final AppPhoto photo;
  final String heroTag;
  final int moreCount;
  final String Function(int)? moreLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    final label = moreCount > 0 && moreLabel != null
        ? '${photo.semanticLabel}. ${moreLabel!(moreCount)}'
        : photo.semanticLabel;
    return Semantics(
      button: onTap != null,
      image: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        enabled: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: heroTag,
                child: _PhotoFill(photo: photo, radius: AppRadius.smAll),
              ),
              if (moreCount > 0)
                // Near-opaque in both themes so the photo (or placeholder
                // glyph) underneath never fights the count.
                DecoratedBox(
                  decoration: const BoxDecoration(color: Color(0xE01F1A17), borderRadius: AppRadius.smAll),
                  child: Center(
                    child: Text(
                      '+$moreCount',
                      style: AppTypography.tabular(t.h3).copyWith(color: const Color(0xFFFAF6EF)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoFill extends StatelessWidget {
  const new({required this.photo, required this.radius, this.fit = BoxFit.cover});

  final AppPhoto photo;
  final BorderRadius radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (photo.image == null) return PhotoPlaceholder(borderRadius: radius);
    return ClipRRect(
      borderRadius: radius,
      child: Image(
        image: photo.image!,
        fit: fit,
        errorBuilder: (context, _, _) => PhotoPlaceholder(borderRadius: radius),
      ),
    );
  }
}

/// Full-screen photos: swipe sideways between them, pinch to zoom, drag down
/// to dismiss. Zoomed in, one finger pans the photo instead.
class PhotoViewer extends StatefulWidget {
  const new({
    required this.photos,
    required this.heroTagPrefix,
    required this.closeLabel,
    this.initialIndex = 0,
    this.counterLabel,
    super.key,
  });

  final List<AppPhoto> photos;
  final String heroTagPrefix;
  final int initialIndex;

  /// e.g. "Close photos".
  final String closeLabel;

  /// e.g. (2, 6) → "2 / 6".
  final String Function(int current, int total)? counterLabel;

  /// Pushes the viewer as a transparent route so the hero flies over the
  /// screen beneath.
  static Future<void> open(
    BuildContext context, {
    required List<AppPhoto> photos,
    required String heroTagPrefix,
    required String closeLabel,
    int initialIndex = 0,
    String Function(int current, int total)? counterLabel,
  }) {
    final m = AppMotion.of(context);
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0x00000000),
        transitionDuration: m.emphasis,
        reverseTransitionDuration: m.exitFor(m.emphasis),
        pageBuilder: (context, _, _) => PhotoViewer(
          photos: photos,
          heroTagPrefix: heroTagPrefix,
          closeLabel: closeLabel,
          initialIndex: initialIndex,
          counterLabel: counterLabel,
        ),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: AppMotion.standardCurve),
          child: child,
        ),
      ),
    );
  }

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> with SingleTickerProviderStateMixin {
  /// The viewer is always dark, in both themes: photos read best on it.
  static const _backdrop = Color(0xFF151210);
  static const _onBackdrop = Color(0xFFF3EDE4);

  /// Past this drag, or a flick faster than 0.11 px/ms on average over the
  /// whole drag, the viewer closes: a flick is enough, no threshold to reach.
  static const _dismissDistance = 120.0;
  static const _dismissPxPerMs = 0.11;

  /// A flick still has to travel this far, so a jiggle doesn't close it.
  static const _flickMinDistance = 24.0;

  late final PageController _pages = PageController(initialPage: widget.initialIndex);

  /// Unbounded: drives [_dragY] back to 0 with a spring that keeps the
  /// release velocity. Stopped the moment a new drag starts.
  late final AnimationController _settle = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() => _dragY = _settle.value));
  // Gesture timestamps (not wall-clock), so drag speed is the finger's.
  Duration? _dragStartedAt;
  Duration? _dragLastAt;
  final Map<int, TransformationController> _zoom = {};
  late int _index = widget.initialIndex;
  double _dragY = 0;
  bool _zoomed = false;

  TransformationController _zoomFor(int i) => _zoom.putIfAbsent(i, () {
    final z = TransformationController();
    z.addListener(() {
      final zoomed = z.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _zoomed && i == _index) setState(() => _zoomed = zoomed);
    });
    return z;
  });

  @override
  void dispose() {
    _pages.dispose();
    _settle.dispose();
    for (final z in _zoom.values) {
      z.dispose();
    }
    super.dispose();
  }

  void _dragStart(DragStartDetails d) {
    // Catch the photo mid-settle: the finger takes over from where it is.
    _settle.stop();
    _dragStartedAt = _dragLastAt = d.sourceTimeStamp;
  }

  void _dragUpdate(DragUpdateDetails d) {
    _dragLastAt = d.sourceTimeStamp ?? _dragLastAt;
    setState(() => _dragY += d.delta.dy);
  }

  void _dragEnd(DragEndDetails d) {
    final start = _dragStartedAt;
    final last = _dragLastAt;
    final ms = (start == null || last == null) ? 1 << 30 : (last - start).inMilliseconds.clamp(1, 1 << 30);
    final flick = _dragY.abs() >= _flickMinDistance && _dragY.abs() / ms > _dismissPxPerMs;
    if (_dragY.abs() > _dismissDistance || flick) {
      Navigator.of(context).maybePop();
      return;
    }
    // Spring back, keeping the release velocity. Reduced motion: snap.
    if (AppMotion.of(context).reduced) {
      setState(() => _dragY = 0);
      return;
    }
    _settle
      ..value = _dragY
      ..animateWith(SpringSimulation(AppMotion.sheetSpring, _dragY, 0, d.primaryVelocity ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    final fade = (1 - _dragY.abs() / 400).clamp(0.0, 1.0);
    final total = widget.photos.length;
    final counter = widget.counterLabel?.call(_index + 1, total) ?? '${_index + 1} / $total';

    // Always dark, so placeholders and controls match the backdrop.
    final locale = switch (AppTypography.of(context).script) {
      AppScript.odia => const Locale('or'),
      AppScript.devanagari => const Locale('hi'),
      AppScript.latin => const Locale('en'),
    };
    return Theme(
      data: AppTheme.dark(locale),
      child: Scaffold(
        backgroundColor: _backdrop.withValues(alpha: fade),
        body: Stack(
          children: [
            GestureDetector(
              onVerticalDragStart: _zoomed ? null : _dragStart,
              onVerticalDragUpdate: _zoomed ? null : _dragUpdate,
              onVerticalDragEnd: _zoomed ? null : _dragEnd,
              child: Transform.translate(
                offset: Offset(0, _dragY),
                child: PageView.builder(
                  controller: _pages,
                  physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                  itemCount: total,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _zoomed = false;
                  }),
                  itemBuilder: (context, i) => Semantics(
                    image: true,
                    label: widget.photos[i].semanticLabel,
                    child: InteractiveViewer(
                      transformationController: _zoomFor(i),
                      maxScale: 4,
                      panEnabled: _zoomed,
                      child: Center(
                        child: Hero(
                          tag: '${widget.heroTagPrefix}-$i',
                          child: AspectRatio(
                            aspectRatio: 4 / 5,
                            child: _PhotoFill(photo: widget.photos[i], radius: BorderRadius.zero, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Opacity(
                opacity: fade,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                  child: Row(
                    children: [
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: widget.closeLabel,
                        variant: AppIconButtonVariant.plain,
                        color: _onBackdrop,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.s16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(counter, style: AppTypography.tabular(t.title).copyWith(color: _onBackdrop)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
