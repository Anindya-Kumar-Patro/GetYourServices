import 'dart:convert' show jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart' show backAppBar, externalLauncherProvider, mapsUri;
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminShop>>, (ShopStatus?, String)> adminShopsProvider = FutureProvider
    .autoDispose
    .family<Result<List<AdminShop>>, (ShopStatus?, String)>(
      (ref, key) => ref.watch(adminRepositoryProvider).shops(status: key.$1, query: key.$2.isEmpty ? null : key.$2),
    );

final FutureProviderFamily<Result<AdminShopDetail>, String> adminShopProvider = FutureProvider.autoDispose
    .family<Result<AdminShopDetail>, String>((ref, id) => ref.watch(adminRepositoryProvider).shop(id));

String _rate(int bps) => bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(1);

/// One shop row for lists (Shops, GST & documents).
class AdminShopTile extends StatelessWidget {
  const new({required this.shop, required this.onTap, this.extra, super.key});

  final AdminShop shop;
  final VoidCallback onTap;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lines = [
      l.adminShopLine(shop.area, shop.code, [shop.ownerName ?? l.noName, ?shop.ownerPhone].join(' ')),
      ?extra,
      if (shop.documentsPending > 0) l.adminDocsPending(shop.documentsPending),
      if (shop.reportsOpen > 0) l.adminReportsOpen(shop.reportsOpen),
      if (shop.reviewRequestedAt != null) l.dashReviewRequests,
    ];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shop.name, style: t.title.copyWith(color: c.ink)),
                  for (final line in lines) Text(line, style: t.bodySm.copyWith(color: c.ink2)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            adminShopPill(l, shop.status),
          ],
        ),
      ),
    );
  }
}

class ShopsPage extends ConsumerStatefulWidget {
  const new({this.initialStatus, super.key});

  final ShopStatus? initialStatus;

  @override
  ConsumerState<ShopsPage> createState() => _ShopsPageState();
}

class _ShopsPageState extends ConsumerState<ShopsPage> {
  late ShopStatus? _status = widget.initialStatus;
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final key = (_status, _query);
    final filters = <(ShopStatus?, String)>[
      (null, l.allStatuses),
      (ShopStatus.submitted, l.shopStatusSubmitted),
      (ShopStatus.underReview, l.shopStatusUnderReview),
      (ShopStatus.live, l.shopStatusLive),
      (ShopStatus.draft, l.shopStatusDraft),
      (ShopStatus.rejected, l.shopStatusRejected),
      (ShopStatus.suspended, l.shopStatusSuspended),
    ];
    return AdminPage(
      title: l.navShops,
      children: [
        AppTextField(
          label: l.adminSearchShops,
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) => setState(() => _query = v.trim()),
        ),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final (s, label) in filters)
              AppChip(label: label, selected: _status == s, onSelected: (_) => setState(() => _status = s)),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(
          context,
          ref.watch(adminShopsProvider(key)),
          () => ref.invalidate(adminShopsProvider(key)),
          (shops) => shops.isEmpty
              ? Text(l.adminNothingHere)
              : SettingsGroup(
                  children: [
                    for (final s in shops)
                      AdminShopTile(
                        key: ValueKey(s.id),
                        shop: s,
                        onTap: () async {
                          await Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => AdminShopScreen(partnerId: s.id)));
                          ref.invalidate(adminShopsProvider(key));
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Everything about one shop, with the admin's actions.
class AdminShopScreen extends ConsumerWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminShopProvider(partnerId));
    void reload() => ref.invalidate(adminShopProvider(partnerId));
    return Scaffold(
      appBar: backAppBar(context, maxWidth: adminMaxWidth),
      body: asyncBody(context, state, reload, (d) => _ShopDetail(detail: d, reload: reload)),
    );
  }
}

class _ShopDetail extends ConsumerWidget {
  const new({required this.detail, required this.reload});

  final AdminShopDetail detail;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final repo = ref.read(adminRepositoryProvider);
    final s = detail.shop;
    final p = detail.partner;
    final image = ref.watch(adminImageProvider);

    Future<void> status(String to) =>
        runAdminAction(context, (why) => repo.setShopStatus(s.id, to, why), after: reload);

    Widget section(String title, List<Widget> children, {Widget? action}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text(title, style: t.h3)),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          ...children,
        ],
      ),
    );
    Widget line(String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: SelectableText(text, style: t.body.copyWith(color: color ?? c.ink)),
    );

    final actions = <Widget>[
      if (s.status == ShopStatus.submitted)
        AppButton(label: l.startReview, variant: AppButtonVariant.secondary, onPressed: () => status('under_review')),
      if (s.status == ShopStatus.submitted || s.status == ShopStatus.underReview) ...[
        AppButton(label: l.approveShop, onPressed: () => status('live')),
        AppButton(label: l.rejectShop, variant: AppButtonVariant.secondary, onPressed: () => status('rejected')),
      ],
      if (s.status == ShopStatus.live) ...[
        if (s.reviewRequestedAt != null)
          AppButton(
            label: l.clearReview,
            variant: AppButtonVariant.secondary,
            onPressed: () => runAdminAction(context, (why) => repo.clearReview(s.id, why), after: reload),
          ),
        AppButton(label: l.pauseShop, variant: AppButtonVariant.secondary, onPressed: () => status('suspended')),
      ],
      if (s.status == ShopStatus.suspended)
        AppButton(label: l.reopenShop, variant: AppButtonVariant.secondary, onPressed: () => status('live')),
      if (s.status != ShopStatus.submitted && s.status != ShopStatus.underReview)
        AppButton(label: l.closeShop, variant: AppButtonVariant.destructive, onPressed: () => status('closed')),
    ];

    final serves = [
      for (final x in (p['serves'] as List? ?? const []))
        switch (x) {
          'women' => l.serveWomen,
          'men' => l.serveMen,
          _ => l.serveKids,
        },
    ].join(', ');
    final languages = (p['languages'] as List? ?? const []).map((x) => languageEndonyms[x] ?? x).join(', ');

    return AdminPage(
      title: s.name,
      children: [
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            adminShopPill(l, s.status),
            Text(s.code, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
        if ((s.statusReason ?? '').isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(l.statusReason(s.statusReason!), style: t.body.copyWith(color: c.ink)),
        ],
        const SizedBox(height: AppSpacing.s16),
        Wrap(spacing: AppSpacing.s8, runSpacing: AppSpacing.s8, children: actions),

        section(
          l.sectionDetails,
          action: AppButton(
            label: l.editAction,
            icon: AppIcons.edit,
            variant: AppButtonVariant.ghost,
            onPressed: () => _editShop(context, ref, detail, reload),
          ),
          [
            line(p['address'] as String? ?? ''),
            if (p['landmark'] case final String lm) line(lm, color: c.ink2),
            line(l.adminShopLine(s.area, s.code, [s.ownerName ?? l.noName, ?s.ownerPhone].join(' ')), color: c.ink2),
            if (p['phone_public'] case final String ph) line(ph),
            if (p['description'] case final String d) line(d, color: c.ink2),
            if (languages.isNotEmpty) line(languages, color: c.ink2),
            if (serves.isNotEmpty) line(serves, color: c.ink2),
            if (p['lat'] != null && p['lng'] != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  label: l.openInMaps,
                  icon: AppIcons.pin,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => ref.read(externalLauncherProvider)(
                    mapsUri((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()),
                  ),
                ),
              ),
            if (p['women_tailors_declared'] == true) ...[
              line(
                '${l.womenTailorsDeclared} · ${p['women_tailors_verified_at'] == null ? l.docPending : l.docApproved}',
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  label: p['women_tailors_verified_at'] == null ? l.verifyWomenTailors : l.removeWomenBadge,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => runAdminAction(
                    context,
                    (why) =>
                        repo.verifyWomenTailors(s.id, verified: p['women_tailors_verified_at'] == null, reason: why),
                    after: reload,
                  ),
                ),
              ),
            ],
          ],
        ),

        section(l.sectionPhotos, [
          if (detail.photos.isEmpty)
            line(l.noneYet, color: c.ink2)
          else
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final (kind, url) in detail.photos)
                  SizedBox(
                    width: 160,
                    height: 120,
                    child: Semantics(
                      image: true,
                      label: kind,
                      child: switch (image(url)) {
                        final ImageProvider provider => ClipRRect(
                          borderRadius: AppRadius.smAll,
                          child: Image(
                            image: provider,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const PhotoPlaceholder(),
                          ),
                        ),
                        null => const PhotoPlaceholder(),
                      },
                    ),
                  ),
              ],
            ),
        ]),

        section(l.sectionDocuments, [
          if (detail.documents.isEmpty) line(l.noneYet, color: c.ink2),
          for (final d in detail.documents)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${switch (d.kind) {
                      'id_proof' => l.docKindIdProof,
                      'shop_proof' => l.docKindShopProof,
                      _ => l.docKindOther,
                    }} · ${f.day(d.createdAt)}',
                    style: t.body.copyWith(color: c.ink),
                  ),
                  StatusPill(
                    label: switch (d.status) {
                      DocStatus.pending => l.docPending,
                      DocStatus.approved => l.docApproved,
                      DocStatus.rejected => l.docRejected,
                    },
                    tone: switch (d.status) {
                      DocStatus.pending => StatusTone.info,
                      DocStatus.approved => StatusTone.success,
                      DocStatus.rejected => StatusTone.warning,
                    },
                    semanticsPrefix: l.statusWord,
                  ),
                  AppButton(
                    label: l.openDocument,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => openDocument(context, ref, d.path),
                  ),
                  if (d.status == DocStatus.pending) ...[
                    AppButton(
                      label: l.approveDocument,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => runAdminAction(
                        context,
                        (why) => repo.reviewDocument(d.id, DocStatus.approved, why),
                        after: reload,
                      ),
                    ),
                    AppButton(
                      label: l.rejectDocument,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => runAdminAction(
                        context,
                        (why) => repo.reviewDocument(d.id, DocStatus.rejected, why),
                        after: reload,
                      ),
                    ),
                  ],
                  if ((d.note ?? '').isNotEmpty) Text(l.statusReason(d.note!), style: t.bodySm.copyWith(color: c.ink2)),
                ],
              ),
            ),
        ]),

        section(
          l.sectionTaxIds,
          action: AppButton(
            label: l.editAction,
            icon: AppIcons.edit,
            variant: AppButtonVariant.ghost,
            onPressed: () => _editTax(context, ref, detail, reload),
          ),
          [
            line('${l.fieldGst}: ${s.gst ?? l.notSet}'),
            line('${l.fieldUdyam}: ${s.udyam ?? l.notSet}'),
            line('${l.fieldUpi}: ${detail.upi ?? l.notSet}'),
          ],
        ),

        section(
          l.sectionMoney,
          action: Wrap(
            spacing: AppSpacing.s8,
            children: [
              AppButton(
                label: l.changeCommission,
                variant: AppButtonVariant.ghost,
                onPressed: () => _changeCommission(context, ref, s.id, reload),
              ),
              AppButton(
                label: l.changeDiscount,
                variant: AppButtonVariant.ghost,
                onPressed: () => _changeDiscount(context, ref, s.id, reload),
              ),
            ],
          ),
          [
            line(detail.commissionBps == null ? l.notSet : l.commissionLine(_rate(detail.commissionBps!))),
            line(l.discountLine((detail.partner['app_discount_pct'] as num?)?.toInt() ?? 0)),
            line(switch (detail.agreement) {
              final Map<String, dynamic> a => l.agreementLine(
                a['version'] as String,
                f.day(DateTime.parse(a['accepted_at'] as String)),
                _rate((a['rate_bps'] as num).toInt()),
              ),
              null => '${l.setupAgreement}: ${l.noneYet}',
            }, color: c.ink2),
          ],
        ),

        section(l.commissionByMonth, [
          switch (ref.watch(_shopCommissionProvider(s.id))) {
            AsyncData(value: Ok(:final value)) when value.isEmpty => line(l.noneYet, color: c.ink2),
            AsyncData(value: Ok(:final value)) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final m in value)
                  line(
                    l.commissionRow(
                      f.monthYear(m.month!),
                      m.orders,
                      GysFormat.rupees(m.basePaise),
                      GysFormat.rupees(m.commissionPaise),
                    ),
                  ),
              ],
            ),
            _ => const SizedBox.shrink(),
          },
        ]),

        section(l.sectionPrices, [
          if (detail.services.isEmpty) line(l.noneYet, color: c.ink2),
          for (final sv in detail.services)
            line(
              [
                sv['name'] as String,
                if (sv['price_paise'] case final num price)
                  '${sv['mode'] == 'from' ? '${l.fromPrice('')} ' : ''}${GysFormat.rupees(price.toInt())}'.trim()
                else
                  l.priceOnQuote,
                l.turnaroundDays((sv['days'] as num).toInt()),
                if (sv['active'] != true) l.hiddenFromCustomers,
              ].join(' · '),
            ),
          if (detail.hours.isNotEmpty)
            line({for (final h in detail.hours) f.weekday(h.weekday)}.join(', '), color: c.ink2),
        ]),

        section(l.sectionStaffAdmin, [for (final m in detail.staff) _StaffRow(member: m, reload: reload)]),

        if (detail.reports.isNotEmpty)
          section(l.sectionComplaints, [
            for (final r in detail.reports)
              line(
                '${reportReasonLabel(l, r.reason)} · ${f.day(r.createdAt)} · ${switch (r.status) {
                  'actioned' => l.reportActioned,
                  'dismissed' => l.reportDismissed,
                  _ => l.reportOpen,
                }}${(r.note ?? '').isEmpty ? '' : ' · ${r.note}'}',
              ),
          ]),
      ],
    );
  }
}

class _StaffRow extends ConsumerWidget {
  const new({required this.member, required this.reload});

  final AdminStaff member;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final m = member;
    final repo = ref.read(adminRepositoryProvider);
    Future<void> set(MemberStatus status) => runAdminAction(
      context,
      (why) => repo.setMember(m.memberId, role: m.role, status: status, permissions: m.permissions, reason: why),
      after: reload,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText([m.name ?? l.noName, ?m.phone].join(' · '), style: t.title.copyWith(color: c.ink)),
          Text(
            [
              l.memberLineAdmin(m.code, adminRoleLabel(l, m.role), memberStatusLabel(l, m.status)),
              if (m.idLast4 != null) l.idOnFile(m.idLast4!),
              if (m.hasPassword) l.passwordSet,
              if (m.idDeleteAfter != null) l.idDeletesOn(f.day(m.idDeleteAfter!)),
            ].join(' · '),
            style: t.bodySm.copyWith(color: c.ink2),
          ),
          Wrap(
            spacing: AppSpacing.s8,
            children: [
              if (m.idPath != null)
                AppButton(
                  label: l.openId,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => openDocument(context, ref, m.idPath!),
                ),
              if (m.role != 'owner') ...[
                if (m.status == MemberStatus.active)
                  AppButton(
                    label: l.pauseEmployee,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => set(MemberStatus.paused),
                  ),
                if (m.status != MemberStatus.active)
                  AppButton(
                    label: l.resumeEmployee,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => set(MemberStatus.active),
                  ),
                if (m.status != MemberStatus.removed)
                  AppButton(
                    label: l.removeEmployee,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => set(MemberStatus.removed),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Edit form in a dialog; returns the changed fields only.
Future<Map<String, Object?>?> editFields(
  BuildContext context,
  String title,
  List<(String key, String label, String value, int maxLines)> fields,
) => showDialog<Map<String, Object?>>(
  context: context,
  builder: (context) => _EditDialog(title: title, fields: fields),
);

class _EditDialog extends StatefulWidget {
  const new({required this.title, required this.fields});

  final String title;
  final List<(String, String, String, int)> fields;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final f in widget.fields) f.$1: TextEditingController(text: f.$3),
  };

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTypography.of(context);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.title, style: t.h3),
                const SizedBox(height: AppSpacing.s16),
                for (final f in widget.fields) ...[
                  AppTextField(label: f.$2, controller: _controllers[f.$1], maxLines: f.$4),
                  const SizedBox(height: AppSpacing.s12),
                ],
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.s8,
                  children: [
                    AppButton(
                      label: l.cancel,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    AppButton(
                      label: l.saveChanges,
                      onPressed: () => Navigator.of(context).pop({
                        for (final f in widget.fields)
                          if (_controllers[f.$1]!.text.trim() != f.$3.trim()) f.$1: _controllers[f.$1]!.text.trim(),
                      }),
                    ),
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

Future<void> _editShop(BuildContext context, WidgetRef ref, AdminShopDetail d, VoidCallback reload) async {
  final l = context.l10n;
  final p = d.partner;
  final changes = await editFields(context, l.editShopTitle, [
    ('shop_name', l.fieldShopName, p['shop_name'] as String? ?? '', 1),
    ('address', l.fieldAddress, p['address'] as String? ?? '', 2),
    ('landmark', l.fieldLandmark, p['landmark'] as String? ?? '', 1),
    ('phone_public', l.fieldShopPhone, p['phone_public'] as String? ?? '', 1),
    ('description', l.fieldDescription, p['description'] as String? ?? '', 3),
  ]);
  if (changes == null || changes.isEmpty || !context.mounted) return;
  await runAdminAction(
    context,
    (why) => ref.read(adminRepositoryProvider).updateShop(d.shop.id, changes, why),
    after: reload,
  );
}

Future<void> _editTax(BuildContext context, WidgetRef ref, AdminShopDetail d, VoidCallback reload) async {
  final l = context.l10n;
  final changes = await editFields(context, l.editTaxTitle, [
    ('gst_number', l.fieldGst, d.shop.gst ?? '', 1),
    ('udyam_number', l.fieldUdyam, d.shop.udyam ?? '', 1),
    ('upi_id', l.fieldUpi, d.upi ?? '', 1),
  ]);
  if (changes == null || changes.isEmpty || !context.mounted) return;
  await runAdminAction(
    context,
    (why) => ref.read(adminRepositoryProvider).updateShopPrivate(d.shop.id, changes, why),
    after: reload,
  );
}

final FutureProviderFamily<Result<List<CommissionRow>>, String> _shopCommissionProvider = FutureProvider.autoDispose
    .family<Result<List<CommissionRow>>, String>((ref, id) => ref.watch(adminRepositoryProvider).shopCommission(id));

Future<void> _changeDiscount(BuildContext context, WidgetRef ref, String partnerId, VoidCallback reload) async {
  final l = context.l10n;
  final changes = await editFields(context, l.changeDiscount, [('pct', l.fieldDiscount, '', 1)]);
  final pct = int.tryParse(changes?['pct']?.toString().trim() ?? '');
  if (changes == null || !context.mounted) return;
  if (pct == null || pct < 0 || pct > 30) {
    AppToast.show(context, message: l.appDiscountError, tone: AppToastTone.error);
    return;
  }
  await runAdminAction(
    context,
    (why) => ref.read(adminRepositoryProvider).setDiscount(partnerId, pct, why),
    after: reload,
  );
}

Future<void> _changeCommission(BuildContext context, WidgetRef ref, String partnerId, VoidCallback reload) async {
  final l = context.l10n;
  final changes = await editFields(context, l.changeCommission, [('rate', l.fieldCommission, '', 1)]);
  final rate = double.tryParse(changes?['rate']?.toString() ?? '');
  if (rate == null || !context.mounted) return;
  if (rate < 8 || rate > 12) {
    AppToast.show(context, message: l.commissionError, tone: AppToastTone.error);
    return;
  }
  await runAdminAction(
    context,
    (why) => ref.read(adminRepositoryProvider).setCommission(partnerId, (rate * 100).round(), todayInIndia(), why),
    body: l.commissionFrom,
    after: reload,
  );
}

/// For debugging displays of JSON in the audit log.
String shortJson(Object? v) {
  final s = v == null ? '' : jsonEncode(v);
  return s.length > 160 ? '${s.substring(0, 157)}…' : s;
}
