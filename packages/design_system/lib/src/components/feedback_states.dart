import 'package:gys_design_system/src/components/app_button.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/foundation/ikat_motif.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Nothing here yet: a band of the ikat motif, a title that says what will
/// appear, a line on how to get there, and one action.
class EmptyState extends StatelessWidget {
  const new({required this.title, required this.body, this.actionLabel, this.onAction, super.key});

  /// e.g. "No orders yet".
  final String title;

  /// e.g. "Book a visit with a shop and your order will show here."
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: AppRadius.lgAll,
              child: SizedBox(
                width: 176,
                height: 72,
                child: ColoredBox(color: c.surfaceSunken, child: const IkatMotif(opacity: 0.12)),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Semantics(
            header: true,
            child: Text(title, style: t.h2, textAlign: TextAlign.center),
          ),
          const SizedBox(height: AppSpacing.s8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              body,
              style: t.body.copyWith(color: c.ink2),
              textAlign: TextAlign.center,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpacing.s24),
            AppButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

/// Something failed. Says what happened and offers one way forward.
class ErrorState extends StatelessWidget {
  const new({
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
    this.retrying = false,
    this.icon = AppIcons.serverError,
    super.key,
  });

  /// e.g. "Couldn't load shops".
  final String title;

  /// e.g. "Check your connection. Your saved details are safe."
  final String body;
  final String retryLabel;
  final VoidCallback? onRetry;
  final bool retrying;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: c.errorSoft, shape: BoxShape.circle),
            child: Icon(icon, size: 26, color: c.error),
          ),
          const SizedBox(height: AppSpacing.s16),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(title, style: t.h3, textAlign: TextAlign.center),
          ),
          const SizedBox(height: AppSpacing.s8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              body,
              style: t.body.copyWith(color: c.ink2),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.s20),
          AppButton(
            label: retryLabel,
            icon: AppIcons.retry,
            variant: AppButtonVariant.secondary,
            loading: retrying,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// A slim bar under the app bar while the phone is offline. Slides in and
/// out; with reduced motion it simply appears.
class OfflineBanner extends StatelessWidget {
  const new({required this.visible, required this.message, super.key});

  final bool visible;

  /// e.g. "You're offline. Showing saved details."
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final m = AppMotion.of(context);
    return AnimatedSize(
      duration: visible ? m.standard : m.exitFor(m.standard),
      curve: AppMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                color: c.surfaceSunken,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s8 + 2),
                child: Row(
                  children: [
                    InlineIcon(AppIcons.offline, size: 16, color: c.ink),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(message, style: t.bodySm.copyWith(color: c.ink)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
