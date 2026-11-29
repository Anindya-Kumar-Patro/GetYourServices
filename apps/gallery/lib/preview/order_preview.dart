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
        leading: IconButton(onPressed: () {}, tooltip: 'Back', icon: const Icon(AppIcons.back)),
        title: Text(copy['orderDetail']),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.s8, AppSpacing.screen, AppSpacing.s32),
        children: [
          Text(copy['orderTitle'], style: t.h2),
          const SizedBox(height: AppSpacing.s4),
          Text(copy['shopName'], style: t.body.copyWith(color: c.ink2)),
          const SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              ReadyDateBadge(label: copy['orderReady'], revised: true),
              const SizedBox(width: AppSpacing.s8),
              StatusPill(label: copy['inProgress'], tone: StatusTone.info),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          Container(
            padding: const EdgeInsets.all(AppSpacing.card),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: c.border),
            ),
            child: StatusTimeline(
              steps: [
                TimelineStep(label: copy['stepRequested'], dateLabel: copy['stepRequestedDate'], state: TimelineStepState.done),
                TimelineStep(label: copy['stepConfirmed'], dateLabel: copy['stepConfirmedDate'], state: TimelineStepState.done),
                TimelineStep(label: copy['stepMeasured'], dateLabel: copy['stepMeasuredDate'], state: TimelineStepState.done),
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
          const SizedBox(height: AppSpacing.s16),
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
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: copy['callShop'],
                  icon: AppIcons.phone,
                  variant: AppButtonVariant.secondary,
                  onPressed: () {},
                  expand: true,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: AppButton(
                  label: copy['getHelp'],
                  variant: AppButtonVariant.ghost,
                  onPressed: () {},
                  expand: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
