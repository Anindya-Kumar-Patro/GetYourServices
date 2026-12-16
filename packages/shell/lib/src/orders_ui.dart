import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Items, app discount, pickup and the total to pay the shop. The same
/// lines the shop sees (`get_order_bill`), so both sides agree.
class BillSummary extends StatelessWidget {
  const new({required this.bill, this.showPickup = false, super.key});

  final Bill bill;

  /// Show the pickup line (free or the fee) even when it is zero.
  final bool showPickup;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final items = bill.itemsPaise;
    final total = bill.totalPaise;
    final discount = bill.discountPaise;

    Widget row(String label, String value, {TextStyle? style, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: (style ?? t.body).copyWith(color: color ?? c.ink2)),
          ),
          const SizedBox(width: AppSpacing.s12),
          // Amounts line up on the card's end edge.
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypography.tabular(style ?? t.body).copyWith(color: color ?? c.ink),
              ),
            ),
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row(l.billItems, items == null ? l.billSetByShop : GysFormat.rupees(items)),
            if (bill.expressPct > 0)
              row(
                l.billExpress(bill.expressPct),
                bill.expressPaise == null ? '+${bill.expressPct}%' : '+ ${GysFormat.rupees(bill.expressPaise!)}',
              ),
            if (bill.discountPct > 0)
              row(
                l.billDiscount(bill.discountPct),
                discount == null ? '−${bill.discountPct}%' : '− ${GysFormat.rupees(discount)}',
                color: c.success,
              ),
            if (showPickup || bill.pickupFeePaise > 0)
              row(l.billPickup, bill.pickupFeePaise == 0 ? l.pickupFree : GysFormat.rupees(bill.pickupFeePaise)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
              child: Divider(height: 1, color: c.border),
            ),
            row(l.billTotal, total == null ? l.billSetByShop : GysFormat.rupees(total), style: t.title),
            const SizedBox(height: AppSpacing.s8),
            Text(l.billNote, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}

/// Label, tone and icon for an order's status: never colour alone.
({String label, StatusTone tone, IconData icon}) orderStatusView(AppLocalizations l, OrderStatus s) => switch (s) {
  OrderStatus.requested => (label: l.statusRequested, tone: StatusTone.info, icon: AppIcons.waiting),
  OrderStatus.accepted => (label: l.statusAccepted, tone: StatusTone.success, icon: AppIcons.checkCircle),
  OrderStatus.declined => (label: l.statusDeclined, tone: StatusTone.error, icon: AppIcons.close),
  OrderStatus.expired => (label: l.statusExpired, tone: StatusTone.warning, icon: AppIcons.clock),
  OrderStatus.received => (label: l.statusReceived, tone: StatusTone.info, icon: AppIcons.shop),
  OrderStatus.inProgress => (label: l.statusInProgress, tone: StatusTone.info, icon: AppIcons.stitching),
  OrderStatus.ready => (label: l.statusReady, tone: StatusTone.success, icon: AppIcons.checkCircle),
  OrderStatus.delivered ||
  OrderStatus.completed => (label: l.statusCollected, tone: StatusTone.neutral, icon: AppIcons.check),
  OrderStatus.noShow => (label: l.statusNoShow, tone: StatusTone.neutral, icon: AppIcons.alert),
  OrderStatus.cancelledByCustomer ||
  OrderStatus.cancelledByPartner => (label: l.statusCancelled, tone: StatusTone.neutral, icon: AppIcons.close),
  OrderStatus.disputed => (label: l.statusProblem, tone: StatusTone.warning, icon: AppIcons.alert),
  OrderStatus.resolved => (label: l.statusResolved, tone: StatusTone.neutral, icon: AppIcons.check),
  OrderStatus.other => (label: l.statusUpdated, tone: StatusTone.neutral, icon: AppIcons.info),
};

/// A cancel / decline note in the reader's language: known codes become
/// sentences, anything else is shown as typed.
String reasonText(AppLocalizations l, String note) => switch ((CancelReason.parse(note), DeclineReason.parse(note))) {
  (CancelReason.changedMind, _) => l.cancelChangedMind,
  (CancelReason.bookedElsewhere, _) => l.cancelBookedElsewhere,
  (CancelReason.wrongDetails, _) => l.cancelWrongDetails,
  (CancelReason.timeDoesNotSuit, _) => l.cancelTimeDoesNotSuit,
  (_, DeclineReason.tooBusy) => l.declineTooBusy,
  (_, DeclineReason.notOffered) => l.declineNotOffered,
  (_, DeclineReason.outsideArea) => l.declineOutsideArea,
  (_, DeclineReason.timeUnavailable) => l.declineTimeUnavailable,
  _ => note,
};

/// Cash, UPI or other.
String paymentModeText(AppLocalizations l, PaymentMode? m) => switch (m) {
  PaymentMode.cash => l.modeCash,
  PaymentMode.upi => l.modeUpi,
  _ => l.modeOther,
};

/// "Home", "Office", or the customer's own name.
String addressTitle(AppLocalizations l, SavedAddress a) => switch (a.kind) {
  AddressKind.home => l.addressHome,
  AddressKind.office => l.addressOffice,
  AddressKind.other => a.name ?? l.addressOther,
};

/// "2.5", "3": one decimal at most.
String kgText(int grams) {
  final s = (grams / 1000).toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// "Wash & iron · about 2.5 kg", "Fall & pico × 3".
String orderLineText(AppLocalizations l, OrderLine line, String lang) {
  final name = line.nameFor(lang);
  final g = line.weightG;
  if (line.mode == PricingMode.perKg && g != null) return l.itemAboutKg(name, kgText(g));
  final q = line.qty;
  final count = q == q.roundToDouble() ? '${q.toInt()}' : '$q';
  return l.itemCount(name, count);
}
