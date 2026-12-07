import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/filters_sheet.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

String reportReasonLabel(AppLocalizations l, ShopReportReason r) => switch (r) {
  ShopReportReason.closedOrMoved => l.reportClosedOrMoved,
  ShopReportReason.wrongDetails => l.reportWrongDetails,
  ShopReportReason.rudeOrUnsafe => l.reportRudeOrUnsafe,
  ShopReportReason.fakeOrStolen => l.reportFakeOrStolen,
  ShopReportReason.other => l.reportOther,
};

/// "Report this shop": pick a reason, optionally say more, send. Reports go
/// to the admin queue only (user, 2026-12-07).
Future<void> showReportSheet(BuildContext context, WidgetRef ref, String shopId) async {
  final l = context.l10n;
  final outcome = await showAppBottomSheet<Result<void>>(context, builder: (_) => _ReportSheet(shopId));
  if (outcome == null || !context.mounted) return;
  AppToast.show(
    context,
    message: switch (outcome) {
      Ok() => l.reportSent,
      Err(failure: ConflictFailure()) => l.reportAlready,
      Err() => l.reportFailed,
    },
    tone: switch (outcome) {
      Ok() || Err(failure: ConflictFailure()) => AppToastTone.success,
      Err() => AppToastTone.error,
    },
  );
}

class _ReportSheet extends ConsumerStatefulWidget {
  const new(this.shopId);

  final String shopId;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _note = TextEditingController();
  ShopReportReason? _reason;
  bool _sending = false;
  bool _showNoteError = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _noteMissing => _reason == ShopReportReason.other && _note.text.trim().isEmpty;

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) return;
    if (_noteMissing) {
      setState(() => _showNoteError = true);
      return;
    }
    setState(() => _sending = true);
    final r = await ref.read(shopRepositoryProvider).report(widget.shopId, reason, note: _note.text);
    if (!mounted) return;
    // A network error keeps the sheet open so nothing typed is lost.
    if (r case Err(failure: NetworkFailure())) {
      setState(() => _sending = false);
      AppToast.show(context, message: context.l10n.reportFailed, tone: AppToastTone.error);
      return;
    }
    Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return AppBottomSheet(
      title: l.reportTitle,
      closeLabel: l.close,
      action: AppButton(
        label: l.sendReport,
        expand: true,
        loading: _sending,
        onPressed: _reason == null ? null : _send,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in ShopReportReason.values)
              ChoiceRow(
                label: reportReasonLabel(l, r),
                selected: r == _reason,
                onTap: () => setState(() {
                  _reason = r;
                  _showNoteError = false;
                }),
              ),
            const SizedBox(height: AppSpacing.s12),
            AppTextField(
              label: _reason == ShopReportReason.other ? l.reportNoteRequired : l.reportNoteHint,
              controller: _note,
              maxLines: 3,
              maxLength: 500,
              textInputAction: TextInputAction.newline,
              error: _showNoteError && _noteMissing ? l.reportNoteRequired : null,
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(l.reportPrivacyNote, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}
