import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show AdminShopScreen;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart'
    show BillSummary, externalLauncherProvider, orderLineText, orderStatusView, paymentModeText, reasonText;
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminOrderRow>>, (String?, String?)> adminOrdersProvider = FutureProvider
    .autoDispose
    .family<Result<List<AdminOrderRow>>, (String?, String?)>(
      (ref, key) => ref.watch(adminRepositoryProvider).orders(query: key.$1, filter: key.$2),
    );

final FutureProviderFamily<Result<AdminOrderDetail>, String> adminOrderProvider = FutureProvider.autoDispose
    .family<Result<AdminOrderDetail>, String>((ref, id) => ref.watch(adminRepositoryProvider).order(id));

void openAdminOrder(BuildContext context, String orderId) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AdminOrderScreen(orderId: orderId)));

/// Every order: search by code, shop, customer name or mobile; filter
/// active / done / problem. Newest first.
class OrdersPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  final _search = TextEditingController();
  String? _query;
  String? _filter;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final key = (_query, _filter);
    return AdminPage(
      title: l.orders,
      children: [
        AppTextField(
          label: l.ordersSearchHint,
          controller: _search,
          onChanged: (v) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 300), () => setState(() => _query = v.trim()));
          },
        ),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final (value, label) in [
              (null, l.filterAll),
              ('active', l.filterActive),
              ('done', l.filterDone),
              ('problem', l.filterProblem),
            ])
              AppChip(label: label, selected: _filter == value, onSelected: (_) => setState(() => _filter = value)),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(
          context,
          ref.watch(adminOrdersProvider(key)),
          () => ref.invalidate(adminOrdersProvider(key)),
          (rows) => rows.isEmpty
              ? Text(l.adminNothingHere)
              : SettingsGroup(
                  children: [
                    for (final r in rows)
                      InkWell(
                        key: ValueKey(r.id),
                        onTap: () => openAdminOrder(context, r.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${r.code} · ${r.shopName}', style: t.title.copyWith(color: c.ink)),
                                    Text(
                                      [r.customerName, ?r.customerPhone, f.dayTime(r.createdAt)].join(' · '),
                                      style: t.bodySm.copyWith(color: c.ink2),
                                    ),
                                  ],
                                ),
                              ),
                              if (r.problem) ...[
                                StatusPill(label: l.filterProblem, tone: StatusTone.warning, icon: AppIcons.alert),
                                const SizedBox(width: AppSpacing.s8),
                              ],
                              StatusPill(
                                label: orderStatusView(l, r.status).label,
                                tone: orderStatusView(l, r.status).tone,
                                icon: orderStatusView(l, r.status).icon,
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              SizedBox(
                                width: 88,
                                child: Text(
                                  r.totalPaise == null ? '' : GysFormat.rupees(r.totalPaise!),
                                  textAlign: TextAlign.end,
                                  style: AppTypography.tabular(t.body),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// One order as Dwaartak sees it: status, shop and customer, history with
/// who did what, items, bill and payment, photos, problem reports.
class AdminOrderScreen extends ConsumerWidget {
  const new({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    return Scaffold(
      appBar: AppBar(title: Text(l.orders)),
      body: asyncBody(
        context,
        ref.watch(adminOrderProvider(orderId)),
        () => ref.invalidate(adminOrderProvider(orderId)),
        (d) {
          final o = d.order;
          final s = orderStatusView(l, o.status);
          Widget section(String title, List<Widget> children) => Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text(title, style: t.h3)),
                const SizedBox(height: AppSpacing.s8),
                ...children,
              ],
            ),
          );
          Widget line(String text, {Color? color}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
            child: SelectableText(text, style: t.body.copyWith(color: color ?? c.ink)),
          );
          return AdminPage(
            title: l.orderCode(o.code),
            actions: [
              AppButton(
                label: l.openShop,
                variant: AppButtonVariant.ghost,
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: o.shopId))),
              ),
            ],
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  StatusPill(label: s.label, tone: s.tone, icon: s.icon),
                  if (o.status == OrderStatus.disputed)
                    StatusPill(label: l.orderOnHold, tone: StatusTone.warning, icon: AppIcons.alert),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              line('${o.shopName} · ${o.customerName ?? ''}'),
              if (o.pickupAddress case final a?) line(a, color: c.ink2),
              if (o.notes case final n? when n.trim().isNotEmpty) line(n, color: c.ink2),
              if (o.statusNote case final n? when n.trim().isNotEmpty)
                line(l.declineReason(reasonText(l, n)), color: c.ink2),
              section(l.historyTitle, [
                for (final e in d.events)
                  line(
                    [
                      f.dayTime(e.createdAt),
                      switch (e.kind) {
                        'created' => l.eventCreated,
                        'date_revised' => l.eventDateRevised(e.note ?? ''),
                        'amount' => l.eventAmount,
                        'revert' => l.eventRevert(e.note ?? ''),
                        _ => e.toStatus == null ? l.statusUpdated : orderStatusView(l, e.toStatus!).label,
                      },
                      ?e.actorRole,
                      ?e.employeeCode,
                    ].join(' · '),
                  ),
              ]),
              section(l.orderItemsTitle, [
                for (final line0 in o.lines)
                  line([orderLineText(l, line0, 'en'), if (line0.tagNo case final tag?) l.tagShort(tag)].join(' · ')),
              ]),
              section(o.bill.isFinal ? l.billTitle : l.estimateTitle, [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: BillSummary(bill: o.bill, showPickup: o.handOver == HandOver.pickup),
                ),
                if (o.amountPaidPaise case final paid?)
                  line(l.paidLine(GysFormat.rupees(paid), paymentModeText(l, o.paymentMode))),
              ]),
              if (d.photos.isNotEmpty)
                section(l.orderPhotosTitle, [
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      for (final p in d.photos)
                        AppButton(
                          label: p.stage == 'damage' ? l.damagePhoto : l.orderPhotosTitle,
                          icon: AppIcons.image,
                          variant: AppButtonVariant.secondary,
                          onPressed: () =>
                              openPrivateLink(context, ref, ref.read(adminRepositoryProvider).orderPhotoLink(p.path)),
                        ),
                    ],
                  ),
                ]),
              if (d.issues.isNotEmpty)
                section(l.tabOrderProblems, [for (final i in d.issues) IssueTile(issue: i, showOrder: false)]),
            ],
          );
        },
      ),
    );
  }
}

/// Opens a short-lived private link in the browser; says so if it can't.
Future<void> openPrivateLink(BuildContext context, WidgetRef ref, Future<Result<String>> link) async {
  final l = context.l10n;
  final r = await link;
  if (!context.mounted) return;
  switch (r) {
    case Ok(value: final url):
      final ok = await ref.read(externalLauncherProvider)(Uri.parse(url));
      if (!ok && context.mounted) AppToast.show(context, message: l.couldNotOpen, tone: AppToastTone.error);
    case Err():
      AppToast.show(context, message: l.adminFailed, tone: AppToastTone.error);
  }
}

/// A problem report: what, when, the note, its status, and the actions.
class IssueTile extends ConsumerWidget {
  const new({required this.issue, this.showOrder = true, this.onChanged, super.key});

  final AdminIssue issue;
  final bool showOrder;
  final VoidCallback? onChanged;

  String _reason(AppLocalizations l, IssueReason r) => switch (r) {
    IssueReason.late => l.issueLate,
    IssueReason.poorWork => l.issuePoorWork,
    IssueReason.damaged => l.issueDamaged,
    IssueReason.overcharged => l.issueOvercharged,
    IssueReason.lostItem => l.issueLostItem,
    IssueReason.noShow => l.issueNoShow,
    IssueReason.other => l.issueOther,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final i = issue;
    final repo = ref.read(adminRepositoryProvider);
    void after() {
      ref
        ..invalidate(adminOrderProvider(i.orderId))
        ..invalidate(adminOrdersProvider);
      onChanged?.call();
    }

    final (label, tone) = switch (i.status) {
      IssueStatus.open => (l.issueOpen, StatusTone.info),
      IssueStatus.inReview => (l.issueInReview, StatusTone.warning),
      IssueStatus.resolved => (l.issueResolved, StatusTone.success),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                [if (showOrder) '${i.orderCode} · ${i.shopName}', _reason(l, i.reason)].join(' · '),
                style: t.title.copyWith(color: c.ink),
              ),
              StatusPill(label: label, tone: tone, icon: AppIcons.info),
              if (i.orderStatus == OrderStatus.disputed)
                StatusPill(label: l.orderOnHold, tone: StatusTone.warning, icon: AppIcons.alert),
            ],
          ),
          Text('${i.customerName} · ${f.dayTime(i.createdAt)}', style: t.bodySm.copyWith(color: c.ink2)),
          if (i.note case final n?) SelectableText(n, style: t.body.copyWith(color: c.ink)),
          if (i.resolution case final r?) Text(l.issueAnswer(r), style: t.bodySm.copyWith(color: c.ink2)),
          Wrap(
            spacing: AppSpacing.s8,
            children: [
              if (showOrder)
                AppButton(
                  label: l.openOrder,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => openAdminOrder(context, i.orderId),
                ),
              for (final p in i.photoPaths)
                AppButton(
                  label: l.orderPhotosTitle,
                  icon: AppIcons.image,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => openPrivateLink(context, ref, repo.orderPhotoLink(p)),
                ),
              if (i.status == IssueStatus.open)
                AppButton(
                  label: l.issueReview,
                  variant: AppButtonVariant.ghost,
                  onPressed: () =>
                      runAdminAction(context, (why) => repo.updateIssue(i.id, IssueStatus.inReview, why), after: after),
                ),
              if (i.status != IssueStatus.resolved)
                AppButton(
                  label: l.issueResolve,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => runAdminAction(
                    context,
                    (answer) => repo.updateIssue(i.id, IssueStatus.resolved, answer),
                    title: l.issueResolveTitle,
                    body: l.issueResolveBody,
                    after: after,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
