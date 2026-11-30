import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Initials in a maroon-soft circle, or a photo when one exists.
/// Used for shops and reviewers. Never a stock face.
class AppAvatar extends StatelessWidget {
  const new({required this.name, this.photo, this.size = 44, super.key});

  /// Full name; the first letters of the first two words are shown.
  final String name;
  final ImageProvider? photo;
  final double size;

  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    String first(String w) => String.fromCharCode(w.runes.first);
    return words.length == 1 ? first(words[0]) : first(words[0]) + first(words[1]);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.primarySoft,
          shape: BoxShape.circle,
          image: photo == null ? null : DecorationImage(image: photo!, fit: BoxFit.cover),
        ),
        child: photo != null
            ? null
            : MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Text(
                  initialsOf(name).toUpperCase(),
                  style: t.label.copyWith(color: c.primary, fontSize: size * 0.34),
                ),
              ),
      ),
    );
  }
}
