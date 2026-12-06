import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

/// Order detail with the status timeline and a revised ready date.
class OrderPreview extends StatelessWidget {
  const new({required this.copy, super.key});

  final PreviewCopy copy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = AppTypography.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () {}, tooltip: copy['back'], icon: const Icon(AppIcons.back)),
        title: Text(copy['orderDetail']),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s32),
        children: [
          Text(copy['orderItem'], style: t.h1),
          Text(copy['orderCode'], style: AppTypography.tabular(t.bodySm).copyWith(color: c.ink3)),
          const SizedBox(height: AppSpacing.s16),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              ReadyDateBadge(label: copy['orderReady'], revised: true, revisedLabel: copy['revised']),
              StatusPill(label: copy['inProgress'], tone: StatusTone.info),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),

          // Who is making it, and how to reach them.
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                child: Text('SL', style: t.title.copyWith(color: c.primary)),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(copy['shop1'], style: t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(copy['shop1Area'], style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                ),
              ),
              IconButton.outlined(
                onPressed: () {},
                tooltip: copy['callShop'],
                style: IconButton.styleFrom(side: BorderSide(color: c.border)),
                icon: const Icon(AppIcons.phone, size: 20),
              ),
              const SizedBox(width: AppSpacing.s8),
              IconButton.outlined(
                onPressed: () {},
                tooltip: copy['whatsappShop'],
                style: IconButton.styleFrom(side: BorderSide(color: c.border)),
                icon: const Icon(AppIcons.whatsapp, size: 20),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),

          Container(
            padding: const EdgeInsets.all(AppSpacing.card),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: c.border),
            ),
            child: StatusTimeline(
              steps: [
                TimelineStep(
                  label: copy['stepRequested'],
                  dateLabel: copy['stepRequestedDate'],
                  state: TimelineStepState.done,
                ),
                TimelineStep(
                  label: copy['stepConfirmed'],
                  dateLabel: copy['stepConfirmedDate'],
                  state: TimelineStepState.done,
                ),
                TimelineStep(
                  label: copy['stepMeasured'],
                  dateLabel: copy['stepMeasuredDate'],
                  state: TimelineStepState.done,
                ),
                TimelineStep(
                  label: copy['stepInProgress'],
                  dateLabel: copy['stepInProgressDate'],
                  note: copy['stepInProgressNote'],
                  revised: true,
                  state: TimelineStepState.current,
                ),
                TimelineStep(label: copy['stepTrial'], state: TimelineStepState.upcoming),
                TimelineStep(label: copy['stepReady'], state: TimelineStepState.upcoming),
                TimelineStep(label: copy['stepDelivered'], state: TimelineStepState.upcoming),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.all(AppSpacing.card),
            decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadius.mdAll),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(copy['amountLabel'], style: t.bodySm.copyWith(color: c.ink2)),
                      Text(copy['amount'], style: t.price),
                    ],
                  ),
                ),
                StatusPill(label: copy['payAtShop'], tone: StatusTone.neutral, icon: AppIcons.info),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          AppButton(label: copy['getHelp'], variant: AppButtonVariant.secondary, onPressed: () {}, expand: true),
        ],
      ),
    );
  }
}
