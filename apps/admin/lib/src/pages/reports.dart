import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/complaints.dart';
import 'package:gys_admin/src/pages/orders.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminIssue>>, bool> adminIssuesProvider = FutureProvider.autoDispose
    .family<Result<List<AdminIssue>>, bool>((ref, open) => ref.watch(adminRepositoryProvider).issues(openOnly: open));

final FutureProviderFamily<Result<List<AdminChatReport>>, bool> adminChatReportsProvider = FutureProvider.autoDispose
    .family<Result<List<AdminChatReport>>, bool>(
      (ref, open) => ref.watch(adminRepositoryProvider).chatReports(openOnly: open),
    );

final FutureProviderFamily<Result<List<ChatMessage>>, String> adminChatProvider = FutureProvider.autoDispose
    .family<Result<List<ChatMessage>>, String>((ref, id) => ref.watch(adminRepositoryProvider).chatMessages(id));

enum ReportsTab { orderProblems, chats, shops }

/// Everything people reported: order problems (customers), chat messages
/// (either side; the only way an admin reads a chat), and shops.
class ReportsPage extends ConsumerStatefulWidget {
  const new({this.initial = ReportsTab.orderProblems, super.key});

  final ReportsTab initial;

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  late ReportsTab _tab = widget.initial;
  bool _openOnly = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AdminPage(
      title: l.navReports,
      children: [
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final (tab, label) in [
              (ReportsTab.orderProblems, l.tabOrderProblems),
              (ReportsTab.chats, l.tabReportedChats),
              (ReportsTab.shops, l.tabShopComplaints),
            ])
              AppChip(label: label, selected: _tab == tab, onSelected: (_) => setState(() => _tab = tab)),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        if (_tab != ReportsTab.shops) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppChip(
              label: l.showClosed,
              selected: !_openOnly,
              onSelected: (v) => setState(() => _openOnly = !v),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
        switch (_tab) {
          ReportsTab.orderProblems => asyncBody(
            context,
            ref.watch(adminIssuesProvider(_openOnly)),
            () => ref.invalidate(adminIssuesProvider(_openOnly)),
            (items) => items.isEmpty
                ? Text(l.adminNothingHere)
                : SettingsGroup(
                    children: [
                      for (final i in items)
                        Padding(
                          key: ValueKey(i.id),
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                          child: IssueTile(issue: i, onChanged: () => ref.invalidate(adminIssuesProvider)),
                        ),
                    ],
                  ),
          ),
          ReportsTab.chats => asyncBody(
            context,
            ref.watch(adminChatReportsProvider(_openOnly)),
            () => ref.invalidate(adminChatReportsProvider(_openOnly)),
            (items) => items.isEmpty
                ? Text(l.adminNothingHere)
                : SettingsGroup(
                    children: [
                      for (final r in items)
                        Padding(
                          key: ValueKey(r.id),
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                          child: _ChatReportTile(report: r),
                        ),
                    ],
                  ),
          ),
          ReportsTab.shops => const ShopComplaintsSection(),
        },
      ],
    );
  }
}

String chatReasonLabel(AppLocalizations l, String reason) => switch (reason) {
  'abusive' => l.chatReportAbusive,
  'spam' => l.chatReportSpam,
  'unsafe' => l.chatReportUnsafe,
  _ => l.chatReportOther,
};

class _ChatReportTile extends ConsumerWidget {
  const new({required this.report});

  final AdminChatReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final r = report;
    final repo = ref.read(adminRepositoryProvider);
    void after() => ref.invalidate(adminChatReportsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [l.chatBetween(r.shopName, r.customerName), ?r.orderCode, chatReasonLabel(l, r.reason)].join(' · '),
            style: t.title.copyWith(color: c.ink),
          ),
          Text(
            '${r.byCustomer ? l.reportedByCustomer : l.reportedByShop} · ${f.dayTime(r.createdAt)}',
            style: t.bodySm.copyWith(color: c.ink2),
          ),
          if (r.note case final n?) Text(n, style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s8),
          DecoratedBox(
            decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadius.smAll),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.fromShop ? l.fromShopCode(r.employeeCode ?? '') : l.fromCustomer,
                    style: t.bodySm.copyWith(color: c.ink2),
                  ),
                  if (r.body case final b?) SelectableText(b, style: t.body.copyWith(color: c.ink)),
                  if (r.photoPath != null) Text(l.chatPhotoPreview, style: t.body.copyWith(color: c.ink)),
                ],
              ),
            ),
          ),
          if (r.resolution case final res?) Text(l.auditReason(res), style: t.bodySm.copyWith(color: c.ink2)),
          Wrap(
            spacing: AppSpacing.s8,
            children: [
              AppButton(
                label: l.showChat,
                variant: AppButtonVariant.ghost,
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AdminChatScreen(report: r))),
              ),
              if (r.photoPath case final p?)
                AppButton(
                  label: l.chatPhotoPreview,
                  icon: AppIcons.image,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => openPrivateLink(context, ref, repo.chatPhotoLink(p)),
                ),
              if (r.status == 'open') ...[
                AppButton(
                  label: l.reportActioned,
                  variant: AppButtonVariant.secondary,
                  onPressed: () =>
                      runAdminAction(context, (why) => repo.resolveChatReport(r.id, 'actioned', why), after: after),
                ),
                AppButton(
                  label: l.reportDismissed,
                  variant: AppButtonVariant.ghost,
                  onPressed: () =>
                      runAdminAction(context, (why) => repo.resolveChatReport(r.id, 'dismissed', why), after: after),
                ),
              ] else
                Text(
                  r.status == 'actioned' ? l.reportActioned : l.reportDismissed,
                  style: t.bodySm.copyWith(color: c.ink2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The reported chat, read-only, with the reported message marked.
class AdminChatScreen extends ConsumerWidget {
  const new({required this.report, super.key});

  final AdminChatReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final r = report;
    return Scaffold(
      appBar: AppBar(title: Text(l.chatBetween(r.shopName, r.customerName))),
      body: asyncBody(
        context,
        ref.watch(adminChatProvider(r.threadId)),
        () => ref.invalidate(adminChatProvider(r.threadId)),
        (messages) => AdminPage(
          title: r.orderCode == null ? l.chatQuestion : l.chatAboutOrder(r.orderCode!),
          children: [
            for (final m in messages)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: m.id == r.messageId ? c.warningSoft : c.surface,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: m.id == r.messageId ? c.warning : c.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [
                            if (m.fromShop) l.fromShopCode(m.employeeCode ?? '') else l.fromCustomer,
                            f.dayTime(m.createdAt),
                            if (m.id == r.messageId) chatReasonLabel(l, r.reason),
                          ].join(' · '),
                          style: t.bodySm.copyWith(color: c.ink2),
                        ),
                        if (m.body case final b?) SelectableText(b, style: t.body.copyWith(color: c.ink)),
                        if (m.photoPath != null) Text(l.chatPhotoPreview, style: t.body.copyWith(color: c.ink2)),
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
