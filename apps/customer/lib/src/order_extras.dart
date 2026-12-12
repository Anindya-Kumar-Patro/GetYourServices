import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_customer/src/shop_screen.dart' show nowProvider;
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<OrderEvent>>, String> customerOrderEventsProvider = FutureProvider.autoDispose
    .family<Result<List<OrderEvent>>, String>((ref, id) => ref.watch(bookingRepositoryProvider).events(id));

final FutureProviderFamily<Result<List<OrderPhoto>>, String> customerOrderPhotosProvider = FutureProvider.autoDispose
    .family<Result<List<OrderPhoto>>, String>((ref, id) => ref.watch(bookingRepositoryProvider).photos(id));

final FutureProviderFamily<Result<List<OrderIssue>>, String> orderIssuesProvider = FutureProvider.autoDispose
    .family<Result<List<OrderIssue>>, String>((ref, id) => ref.watch(bookingRepositoryProvider).issues(id));

final FutureProviderFamily<Result<String>, String> _orderPhotoUrlProvider = FutureProvider.autoDispose
    .family<Result<String>, String>((ref, path) => ref.watch(bookingRepositoryProvider).photoUrl(path));

/// The latest ready-date change: (new date, reason), from "YYYY-MM-DD: reason".
(DateTime, String)? lastRevision(List<OrderEvent> events) {
  final e = events.where((e) => e.kind == 'date_revised').lastOrNull;
  final note = e?.note;
  if (note == null || note.length < 12 || note[10] != ':') return null;
  final d = DateTime.tryParse(note.substring(0, 10));
  return d == null ? null : (DateTime.utc(d.year, d.month, d.day), note.substring(11).trim());
}

/// Requested → Accepted → With the shop → In progress → Ready → Collected,
/// each with the time it happened. A request that stopped (declined,
/// cancelled, no reply) ends with that step. The ready step shows the
/// promised date, and a moved date with its reason.
class OrderProgress extends ConsumerWidget {
  const new({required this.order, super.key});

  final CustomerOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = GysFormat(l);
    final now = ref.watch(nowProvider)();
    final o = order;
    final events = switch (ref.watch(customerOrderEventsProvider(o.id))) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <OrderEvent>[],
    };
    DateTime? at(OrderStatus s) => s == OrderStatus.requested
        ? (events.where((e) => e.kind == 'created').firstOrNull?.createdAt ?? o.createdAt)
        : events.where((e) => e.toStatus == s && e.kind != 'revert').lastOrNull?.createdAt;
    final revision = lastRevision(events);
    final ready = o.revisedReadyDate ?? o.readyDate;

    const flow = [
      OrderStatus.requested,
      OrderStatus.accepted,
      OrderStatus.received,
      OrderStatus.inProgress,
      OrderStatus.ready,
      OrderStatus.delivered,
    ];
    final current = o.status.step;
    final steps = <TimelineStep>[];
    if (current != null) {
      for (var i = 0; i < flow.length; i++) {
        final s = flow[i];
        final state = i + 1 < current
            ? TimelineStepState.done
            : i + 1 == current
            ? TimelineStepState.current
            : TimelineStepState.upcoming;
        final when = at(s);
        final isReady = s == OrderStatus.ready;
        steps.add(
          TimelineStep(
            label: orderStatusView(l, s).label,
            state: state,
            dateLabel: state != TimelineStepState.upcoming && when != null
                ? f.dayTime(when, now: now)
                : isReady && ready != null
                ? f.readyByDate(ready, now: now)
                : null,
            revised: isReady && o.revisedReadyDate != null && state == TimelineStepState.upcoming,
            note: isReady && state == TimelineStepState.upcoming && revision != null
                ? l.readyMoved(f.date(revision.$1, now: now), revision.$2)
                : null,
          ),
        );
      }
    } else {
      // Stopped: the steps it reached, then how it ended.
      for (final s in flow) {
        final when = at(s);
        if (when == null) continue;
        steps.add(
          TimelineStep(
            label: orderStatusView(l, s).label,
            state: TimelineStepState.done,
            dateLabel: f.dayTime(when, now: now),
          ),
        );
      }
      final end = events.where((e) => e.toStatus == o.status).lastOrNull?.createdAt;
      steps.add(
        TimelineStep(
          label: orderStatusView(l, o.status).label,
          state: TimelineStepState.current,
          dateLabel: end == null ? null : f.dayTime(end, now: now),
        ),
      );
    }
    return StatusTimeline(steps: steps);
  }
}

/// The shop's photos of the items (and damage it noted), full screen on tap.
class OrderPhotosSection extends ConsumerWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final photos = switch (ref.watch(customerOrderPhotosProvider(orderId))) {
      AsyncData(value: Ok(:final value)) => [
        for (final p in value)
          if (p.stage != 'reference') p,
      ],
      _ => const <OrderPhoto>[],
    };
    if (photos.isEmpty) return const SizedBox.shrink();
    final app = [
      for (final p in photos)
        AppPhoto(
          semanticLabel: p.stage == 'damage' ? l.photoOfDamage : l.photoOfItems,
          image: switch (ref.watch(_orderPhotoUrlProvider(p.path))) {
            AsyncData(value: Ok(value: final url)) => NetworkImage(url),
            _ => null,
          },
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.section, bottom: AppSpacing.s12),
          child: Semantics(header: true, child: Text(l.orderPhotosTitle, style: t.h3)),
        ),
        if (photos.any((p) => p.stage == 'damage')) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.alert, size: 20, color: c.warning),
              const SizedBox(width: AppSpacing.s8),
              Expanded(child: Text(l.damageNoted, style: t.body)),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        PhotoGrid(
          photos: app,
          heroTagPrefix: 'order-$orderId',
          moreLabel: l.morePhotos,
          onOpen: (i) => unawaited(
            PhotoViewer.open(
              context,
              photos: app,
              heroTagPrefix: 'order-$orderId',
              initialIndex: i,
              closeLabel: l.closePhotos,
              counterLabel: l.photoCounter,
            ),
          ),
        ),
      ],
    );
  }
}

String issueReasonText(AppLocalizations l, IssueReason r) => switch (r) {
  IssueReason.late => l.issueLate,
  IssueReason.poorWork => l.issuePoorWork,
  IssueReason.damaged => l.issueDamaged,
  IssueReason.overcharged => l.issueOvercharged,
  IssueReason.lostItem => l.issueLostItem,
  IssueReason.noShow => l.issueNoShow,
  IssueReason.other => l.issueOther,
};

/// The customer's latest report on this order, with its status.
class OrderIssueCard extends ConsumerWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final issue = switch (ref.watch(orderIssuesProvider(orderId))) {
      AsyncData(value: Ok(:final value)) => value.firstOrNull,
      _ => null,
    };
    if (issue == null) return const SizedBox.shrink();
    final (label, tone) = switch (issue.status) {
      IssueStatus.open => (l.issueOpen, StatusTone.info),
      IssueStatus.inReview => (l.issueInReview, StatusTone.warning),
      IssueStatus.resolved => (l.issueResolved, StatusTone.success),
    };
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.section),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l.yourReportTitle, style: t.title)),
                  StatusPill(label: label, tone: tone, icon: AppIcons.info),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(issueReasonText(l, issue.reason), style: t.body),
              if (issue.note case final n?) Text(n, style: t.body.copyWith(color: c.ink2)),
              if (issue.resolutionNote case final a?) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(l.issueAnswer(a), style: t.body),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Get help with this order": chat with the shop, or report a problem to
/// Dwaartak.
Future<void> showHelpSheet(BuildContext context, WidgetRef ref, CustomerOrder o) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheet) {
    final l = sheet.l10n;
    final c = AppColors.of(sheet);
    final t = AppTypography.of(sheet);
    Widget option(IconData icon, String title, String body, VoidCallback onTap) => Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 24, color: c.primary),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.title),
                    Text(body, style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, size: 20, color: c.ink3),
            ],
          ),
        ),
      ),
    );
    return AppBottomSheet(
      title: l.helpTitle,
      closeLabel: l.cancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(AppIcons.reply, l.chatWithShop, l.helpChatBody, () {
            Navigator.of(sheet).pop();
            unawaited(openChatVia(context, () => ref.read(chatRepositoryProvider).openOrderChat(o.id)));
          }),
          Divider(height: 1, color: c.border),
          option(AppIcons.alert, l.helpReport, l.helpReportBody, () {
            Navigator.of(sheet).pop();
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReportProblemScreen(orderId: o.id)));
          }),
        ],
      ),
    );
  },
);

/// What went wrong, a note, up to 3 photos → Dwaartak support.
class ReportProblemScreen extends ConsumerStatefulWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends ConsumerState<ReportProblemScreen> {
  IssueReason? _reason;
  final _note = TextEditingController();
  final _photos = <Uint8List>[];
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _noteOk => _reason != IssueReason.other || _note.text.trim().length >= 2;

  Future<void> _addPhoto() async {
    final bytes = await ref.read(chatPhotoPickerProvider)(camera: false);
    if (bytes != null && mounted) setState(() => _photos.add(bytes));
  }

  Future<void> _send() async {
    final l = context.l10n;
    setState(() => _tried = true);
    final reason = _reason;
    if (reason == null || !_noteOk) return;
    setState(() => _busy = true);
    final r = await ref
        .read(bookingRepositoryProvider)
        .reportProblem(widget.orderId, reason, note: _note.text, photos: _photos);
    if (!mounted) return;
    setState(() => _busy = false);
    ref.invalidate(orderIssuesProvider(widget.orderId));
    switch (r) {
      case Ok():
        Navigator.of(context).pop();
        AppToast.show(context, message: l.issueSent, tone: AppToastTone.success);
      case Err(failure: ConflictFailure()):
        AppToast.show(context, message: l.issueAlreadyOpen, tone: AppToastTone.error);
      case Err():
        AppToast.show(context, message: l.issueFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.helpReport)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s12),
          child: AppButton(label: l.issueSend, expand: true, loading: _busy, onPressed: _busy ? null : _send),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
            children: [
              Text(l.helpReportBody, style: t.bodySm.copyWith(color: c.ink2)),
              const SizedBox(height: AppSpacing.s16),
              Semantics(header: true, child: Text(l.issueTitle, style: t.h3)),
              const SizedBox(height: AppSpacing.s8),
              for (final r in IssueReason.values)
                Semantics(
                  selected: _reason == r,
                  inMutuallyExclusiveGroup: true,
                  button: true,
                  child: InkWell(
                    onTap: () => setState(() => _reason = r),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
                      child: Row(
                        children: [
                          Icon(
                            _reason == r ? AppIcons.checkCircle : AppIcons.radioOff,
                            size: 24,
                            color: _reason == r ? c.primary : c.ink3,
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(child: Text(issueReasonText(l, r), style: t.bodyLg)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_tried && _reason == null) AppFieldError(l.issueReasonError),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                label: l.issueNoteLabel,
                hint: l.issueNoteHint,
                controller: _note,
                maxLength: 1000,
                maxLines: 4,
                error: _tried && !_noteOk ? l.chatReportNoteError : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(l.issuePhotosNote, style: t.bodySm.copyWith(color: c.ink2)),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (i, p) in _photos.indexed)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: AppRadius.smAll,
                          child: Image.memory(
                            p,
                            width: 88,
                            height: 88,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 88,
                              height: 88,
                              color: c.surfaceSunken,
                              alignment: Alignment.center,
                              child: Icon(AppIcons.image, color: c.ink3),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          top: 0,
                          end: 0,
                          child: AppIconButton(
                            icon: AppIcons.close,
                            tooltip: l.deleteAddressAction,
                            onPressed: () => setState(() => _photos.removeAt(i)),
                          ),
                        ),
                      ],
                    ),
                  if (_photos.length < 3)
                    AppButton(
                      label: l.issueAddPhoto,
                      icon: AppIcons.addPhoto,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => unawaited(_addPhoto()),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
