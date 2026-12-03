import 'package:gys_design_system/src/components/app_button.dart';
import 'package:gys_design_system/src/foundation/app_icons.dart';
import 'package:gys_design_system/src/tokens/app_colors.dart';
import 'package:gys_design_system/src/tokens/app_metrics.dart';
import 'package:gys_design_system/src/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// The content frame of a bottom sheet: title row with a close button,
/// body, and an optional action pinned under it.
///
/// Open it with [showAppBottomSheet]; the drag handle comes from the theme.
class AppBottomSheet extends StatelessWidget {
  const new({required this.child, this.title, this.closeLabel, this.action, this.scrollable = false, super.key});

  final String? title;

  /// When set, a close button is shown next to the title.
  final String? closeLabel;
  final Widget child;

  /// Usually one [AppButton], expanded.
  final Widget? action;

  /// Body fills the remaining height (lists); otherwise it hugs its content.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: child,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: scrollable ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.screen, end: AppSpacing.s8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(header: true, child: Text(title!, style: t.h2)),
                    ),
                    if (closeLabel != null)
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: closeLabel!,
                        variant: AppIconButtonVariant.plain,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.s8),
            if (scrollable) Expanded(child: body) else Flexible(child: body),
            if (action != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s16, AppSpacing.screen, AppSpacing.s8),
                child: action,
              ),
            const SizedBox(height: AppSpacing.s16),
          ],
        ),
      ),
    );
  }
}

/// Opens a modal bottom sheet with the brand curve. Entrances use the
/// emphasis token; exits run at 80%; reduced motion makes both instant.
/// Drag-to-dismiss and its fling physics are Material's.
Future<T?> showAppBottomSheet<T>(BuildContext context, {required WidgetBuilder builder, bool tall = false}) {
  final m = AppMotion.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: m.reduced
        ? AnimationStyle.noAnimation
        : AnimationStyle(duration: m.emphasis, reverseDuration: m.exitFor(m.emphasis), curve: AppMotion.emphasisCurve),
    builder: (context) => tall ? FractionallySizedBox(heightFactor: 0.9, child: builder(context)) : builder(context),
  );
}

/// A confirmation. Use it only when the action needs protected focus:
/// cancelling an order, deleting saved measurements. Everything else is a
/// sheet or inline.
class AppDialog extends StatelessWidget {
  const new({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.cancelLabel,
    this.onConfirm,
    this.destructive = false,
    this.icon,
    super.key,
  });

  final String title;
  final String body;

  /// A verb: "Cancel order", "Delete".
  final String confirmLabel;

  /// e.g. "Keep order".
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final bool destructive;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return AlertDialog(
      icon: icon == null ? null : Icon(icon, size: 28, color: destructive ? c.error : c.ink2),
      title: Text(title, style: t.h2, textAlign: icon == null ? TextAlign.start : TextAlign.center),
      content: Text(body, style: t.body.copyWith(color: c.ink2)),
      actionsOverflowAlignment: OverflowBarAlignment.end,
      actionsOverflowDirection: VerticalDirection.up,
      actions: [
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(context).maybePop(false),
        ),
        AppButton(
          label: confirmLabel,
          variant: destructive ? AppButtonVariant.destructive : AppButtonVariant.primary,
          onPressed: () {
            Navigator.of(context).maybePop(true);
            onConfirm?.call();
          },
        ),
      ],
    );
  }

  /// Resolves true when confirmed.
  static Future<bool> show(BuildContext context, AppDialog dialog) async {
    final m = AppMotion.of(context);
    final result = await showDialog<bool>(
      context: context,
      animationStyle: m.reduced
          ? AnimationStyle.noAnimation
          : AnimationStyle(
              duration: m.standard,
              reverseDuration: m.exitFor(m.standard),
              curve: AppMotion.standardCurve,
            ),
      builder: (_) => dialog,
    );
    return result ?? false;
  }
}

enum AppToastTone { neutral, success, error }

/// Short confirmations: "Saved", "Order sent to Sample Ladies Tailors".
///
/// Rendered as a floating Material snackbar at the bottom (agreed in
/// docs/DECISIONS.md), above the bottom nav, so it never covers the app
/// bar and is reachable for the Undo thumb.
abstract final class AppToast {
  static const Duration _short = Duration(seconds: 4);

  /// With an action the toast stays a little longer.
  static const Duration _withAction = Duration(seconds: 7);

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context, {
    required String message,
    AppToastTone tone = AppToastTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    return messenger.showSnackBar(
      SnackBar(
        content: AppToastBody(message: message, tone: tone),
        duration: actionLabel == null ? _short : _withAction,
        persist: false,
        action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
  }
}

/// The inside of a toast: tone icon + message. Public so the gallery can
/// render it statically.
class AppToastBody extends StatelessWidget {
  const new({required this.message, this.tone = AppToastTone.neutral, super.key});

  final String message;
  final AppToastTone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    // Snackbars are inverted (ink on light, light on dark), so the icon
    // uses the inverse surface's foreground plus a shape that differs per
    // tone, never colour alone.
    final fg = c.bg;
    final icon = switch (tone) {
      AppToastTone.neutral => AppIcons.info,
      AppToastTone.success => AppIcons.checkCircle,
      AppToastTone.error => AppIcons.error,
    };
    return Row(
      children: [
        InlineIcon(icon, size: 18, color: fg),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Text(message, style: t.body.copyWith(color: fg)),
        ),
      ],
    );
  }
}
