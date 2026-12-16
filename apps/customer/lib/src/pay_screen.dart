import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<PayInfo>, String> payInfoProvider = FutureProvider.autoDispose
    .family<Result<PayInfo>, String>((ref, id) => ref.watch(bookingRepositoryProvider).payInfo(id));

/// "What to pay": the same bill the shop sees, then pay the shop directly:
/// "Pay the shop by UPI" opens the UPI app with the shop's UPI ID and the
/// amount filled in, or copy the UPI ID, or pay cash. The money never goes
/// through Dwaartak.
class WhatToPayScreen extends ConsumerWidget {
  const new({required this.order, super.key});

  final CustomerOrder order;

  Future<void> _payByUpi(BuildContext context, WidgetRef ref, Uri link) async {
    final ok = await ref.read(externalLauncherProvider)(link);
    if (!ok && context.mounted) {
      AppToast.show(context, message: context.l10n.upiOpenFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final o = order;
    final info = ref.watch(payInfoProvider(o.id)).value?.valueOrNull;
    final upi = info?.upiId;
    final link = info?.upiLink(o.code);
    final paid = o.amountPaidPaise;
    final beforeReceipt = o.status == OrderStatus.requested || o.status == OrderStatus.accepted;

    return Scaffold(
      appBar: AppBar(title: Text(l.billTitle)),
      bottomNavigationBar: link == null || paid != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s12),
                child: AppButton(
                  label: l.payByUpi,
                  icon: AppIcons.send,
                  expand: true,
                  onPressed: () => unawaited(_payByUpi(context, ref, link)),
                ),
              ),
            ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = ((box.maxWidth - AppSpacing.contentMaxWidth) / 2).clamp(AppSpacing.screen, double.infinity);
          return ListView(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.s8, side, AppSpacing.s40),
            children: [
              Text('${o.shopName} · ${l.orderCode(o.code)}', style: t.body.copyWith(color: c.ink2)),
              const SizedBox(height: AppSpacing.s12),
              BillSummary(bill: o.bill, showPickup: o.handOver == HandOver.pickup),
              const SizedBox(height: AppSpacing.s16),
              if (paid != null)
                Row(
                  children: [
                    Icon(AppIcons.checkCircle, size: 20, color: c.success),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        l.paidLine(GysFormat.rupees(paid), paymentModeText(l, o.paymentMode)),
                        style: t.title,
                      ),
                    ),
                  ],
                )
              else ...[
                Text(l.payDirectNote, style: t.body),
                const SizedBox(height: AppSpacing.s16),
                if (beforeReceipt)
                  Text(l.payAfterReceive, style: t.body.copyWith(color: c.ink2))
                else if (info != null && upi == null)
                  Text(l.upiNotSet, style: t.body.copyWith(color: c.ink2))
                else if (upi != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: c.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.card, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.upiIdLabel, style: t.bodySm.copyWith(color: c.ink2)),
                                SelectableText(upi, style: t.title),
                              ],
                            ),
                          ),
                          AppIconButton(
                            icon: AppIcons.copy,
                            tooltip: l.copyUpi,
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: upi));
                              if (context.mounted) AppToast.show(context, message: l.upiCopied);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
