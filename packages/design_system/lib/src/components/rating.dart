import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:gys_design_system/src/components/avatar.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Five stars. Display mode shows halves; input mode takes whole stars.
///
/// Stars are painted (not a font glyph) so a half star is exact and the
/// fill is kansa gold, which is decorative: the number is always in text
/// beside the stars or in [semanticLabel].
class RatingStars extends StatelessWidget {
  /// Read-only, e.g. 4.5.
  const new({required this.value, required this.semanticLabel, this.size = 16, super.key})
    : onChanged = null,
      starLabels = null;

  /// Tap a star to rate. Each star is a 48 dp target.
  const new input({
    required int this.value,
    required ValueChanged<int> this.onChanged,
    required List<String> this.starLabels,
    required this.semanticLabel,
    this.size = 36,
    super.key,
  }) : assert(starLabels.length == 5, 'one label per star');

  /// 0–5.
  final num value;

  /// e.g. "Rated 4.5 out of 5" (display) or "Your rating" (input).
  final String semanticLabel;
  final double size;
  final ValueChanged<int>? onChanged;

  /// e.g. ["1 star, poor", …, "5 stars, excellent"].
  final List<String>? starLabels;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final v = value.clamp(0, 5).toDouble();

    Widget star(int i) => CustomPaint(
      size: Size.square(size),
      painter: _StarPainter(fill: (v - i).clamp(0.0, 1.0), color: c.accent, outline: c.ink3),
    );

    if (onChanged == null) {
      return Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++) ...[if (i > 0) SizedBox(width: size * 0.12), star(i)],
          ],
        ),
      );
    }

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Semantics(
              button: true,
              selected: i + 1 == value,
              label: starLabels![i],
              excludeSemantics: true,
              child: InkResponse(
                radius: AppSpacing.minTouch / 2 + 4,
                onTap: () {
                  unawaited(HapticFeedback.selectionClick());
                  onChanged!(i + 1);
                },
                child: SizedBox.square(
                  dimension: math.max(AppSpacing.minTouch, size + 8),
                  child: Center(child: star(i)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  new({required this.fill, required this.color, required this.outline});

  /// 0 empty … 1 full.
  final double fill;
  final Color color;
  final Color outline;

  Path _star(Size s) {
    final cx = s.width / 2;
    final cy = s.height / 2 + s.height * 0.03;
    final outer = s.width / 2;
    final inner = outer * 0.48;
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(cx + r * math.cos(a), cy + r * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _star(size);
    if (fill > 0) {
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0, 0, size.width * fill, size.height))
        ..drawPath(path, Paint()..color = color)
        ..restore();
    }
    if (fill < 1) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fill > 0 ? color : outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, size.width / 18)
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.fill != fill || old.color != color || old.outline != outline;
}

/// A customer review, optionally with the shop's reply.
class ReviewCard extends StatelessWidget {
  const new({
    required this.author,
    required this.dateLabel,
    required this.rating,
    required this.ratingLabel,
    this.body,
    this.serviceLabel,
    this.replyTitle,
    this.reply,
    super.key,
  });

  /// Shown as given; the app shows first name + initial only.
  final String author;

  /// e.g. "12 Nov".
  final String dateLabel;
  final num rating;

  /// e.g. "Rated 5 out of 5".
  final String ratingLabel;

  /// Null or empty: a rating without words.
  final String? body;

  /// e.g. "Blouse stitching".
  final String? serviceLabel;

  /// e.g. "Reply from the shop".
  final String? replyTitle;
  final String? reply;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.card),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(name: author, size: 36),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author, style: t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      serviceLabel == null ? dateLabel : '$serviceLabel · $dateLabel',
                      style: t.bodySm.copyWith(color: c.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          RatingStars(value: rating, semanticLabel: ratingLabel, size: 14),
          if (body case final b? when b.isNotEmpty) ...[const SizedBox(height: AppSpacing.s8), Text(b, style: t.body)],
          if (reply != null) ...[
            const SizedBox(height: AppSpacing.s12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadius.smAll),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (replyTitle != null) Text(replyTitle!, style: t.title),
                  Text(reply!, style: t.bodySm.copyWith(color: c.ink2)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
