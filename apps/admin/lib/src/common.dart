import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart' show externalLauncherProvider, roleLabel;
import 'package:material_ui/material_ui.dart';

/// How a stored photo is drawn; tests draw nothing.
final adminImageProvider = Provider<ImageProvider? Function(String url)>((ref) => NetworkImage.new);

/// Admin pages are wider than the apps' forms.
const double adminMaxWidth = 1100;

/// A page body: centred, padded, scrollable.
class AdminPage extends StatelessWidget {
  const new({required this.title, required this.children, this.actions = const [], super.key});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = AppTypography.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final side = ((box.maxWidth - adminMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.s24, side, AppSpacing.s40),
          children: [
            Wrap(
              spacing: AppSpacing.s12,
              runSpacing: AppSpacing.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Semantics(header: true, child: Text(title, style: t.h2)),
                if (actions.isNotEmpty) Wrap(spacing: AppSpacing.s8, children: actions),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
            ...children,
          ],
        );
      },
    );
  }
}

/// Loading, error with retry, or the content.
Widget asyncBody<T>(BuildContext context, AsyncValue<Result<T>> state, VoidCallback retry, Widget Function(T) build) {
  final l = context.l10n;
  return switch (state) {
    AsyncValue(value: Ok(:final value)) => build(value),
    AsyncValue(value: Err()) ||
    AsyncError() => ErrorState(title: l.somethingWrong, body: l.adminLoadError, retryLabel: l.retry, onRetry: retry),
    _ => SkeletonScope(semanticLabel: l.adminTitle, child: const SkeletonCard()),
  };
}

/// Asks why (required, saved in the audit log). Null when cancelled.
Future<String?> askReason(BuildContext context, {String? title, String? body}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(title: title, body: body),
);

class _ReasonDialog extends StatefulWidget {
  const new({this.title, this.body});

  final String? title;
  final String? body;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _ok() {
    setState(() => _tried = true);
    if (_reason.text.trim().length < 2) return;
    Navigator.of(context).pop(_reason.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.title ?? l.reasonTitle, style: t.h3),
                const SizedBox(height: AppSpacing.s8),
                Text(widget.body ?? l.reasonBody, style: t.bodySm.copyWith(color: c.ink2)),
                const SizedBox(height: AppSpacing.s16),
                AppTextField(
                  label: l.fieldReason,
                  controller: _reason,
                  maxLines: 3,
                  maxLength: 500,
                  autofocus: true,
                  error: _tried && _reason.text.trim().length < 2 ? l.reasonError : null,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.s16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    AppButton(
                      label: l.cancel,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    AppButton(label: l.confirmAction, onPressed: _ok),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for a reason, runs [action], says how it went, then [after].
Future<bool> runAdminAction(
  BuildContext context,
  Future<AdminResult> Function(String reason) action, {
  String? title,
  String? body,
  VoidCallback? after,
}) async {
  final l = context.l10n;
  final reason = await askReason(context, title: title, body: body);
  if (reason == null || !context.mounted) return false;
  final result = await action(reason);
  if (!context.mounted) return false;
  switch (result) {
    case Ok():
      AppToast.show(context, message: l.adminDone, tone: AppToastTone.success);
      after?.call();
      return true;
    case Err(:final failure):
      final why = refusalMessage(failure);
      AppToast.show(context, message: why == null ? l.adminFailed : l.adminRefused(why), tone: AppToastTone.error);
      return false;
  }
}

/// Opens a private document in a new tab through a 5-minute link.
Future<void> openDocument(BuildContext context, WidgetRef ref, String path) async {
  final l = context.l10n;
  final link = await ref.read(adminRepositoryProvider).documentLink(path);
  if (!context.mounted) return;
  switch (link) {
    case Ok(:final value):
      final ok = await ref.read(externalLauncherProvider)(Uri.parse(value));
      if (!ok && context.mounted) AppToast.show(context, message: l.couldNotOpen, tone: AppToastTone.error);
    case Err():
      AppToast.show(context, message: l.adminFailed, tone: AppToastTone.error);
  }
}

StatusPill adminShopPill(AppLocalizations l, ShopStatus status) {
  final (label, tone) = switch (status) {
    ShopStatus.draft => (l.shopStatusDraft, StatusTone.neutral),
    ShopStatus.submitted => (l.shopStatusSubmitted, StatusTone.info),
    ShopStatus.underReview => (l.shopStatusUnderReview, StatusTone.info),
    ShopStatus.live => (l.shopStatusLive, StatusTone.success),
    ShopStatus.rejected => (l.shopStatusRejected, StatusTone.warning),
    ShopStatus.suspended => (l.shopStatusSuspended, StatusTone.error),
  };
  return StatusPill(label: label, tone: tone, semanticsPrefix: l.statusWord);
}

String memberStatusLabel(AppLocalizations l, MemberStatus s) => switch (s) {
  MemberStatus.active => l.memberActive,
  MemberStatus.paused => l.memberPaused,
  MemberStatus.removed => l.memberRemoved,
};

String adminRoleLabel(AppLocalizations l, String role) => roleLabel(l, role);

String reportReasonLabel(AppLocalizations l, String reason) => switch (reason) {
  'closed_or_moved' => l.reportReasonClosed,
  'wrong_details' => l.reportReasonDetails,
  'rude_or_unsafe' => l.reportReasonRude,
  'fake_or_stolen' => l.reportReasonFake,
  _ => l.reportReasonOther,
};
