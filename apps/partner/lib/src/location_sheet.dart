import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/home.dart' show setupChecklistProvider;
import 'package:material_ui/material_ui.dart';

/// "I'm at the shop": takes the phone's exact location once and saves it as
/// the shop's spot (for shops registered away from the shop).
Future<void> setShopLocation(BuildContext context, String partnerId) =>
    showAppBottomSheet<void>(context, builder: (_) => _LocationSheet(partnerId: partnerId));

class _LocationSheet extends ConsumerStatefulWidget {
  const new({required this.partnerId});

  final String partnerId;

  @override
  ConsumerState<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends ConsumerState<_LocationSheet> {
  bool _busy = false;
  LocationProblem? _problem;
  bool _saveFailed = false;

  Future<void> _locate() async {
    final l = context.l10n;
    setState(() {
      _busy = true;
      _problem = null;
      _saveFailed = false;
    });
    final spot = await ref.read(locationServiceProvider).precisePosition();
    if (!mounted) return;
    switch (spot) {
      case LocationFound(:final lat, :final lng):
        final saved = await ref.read(shopSetupRepositoryProvider).saveLocation(widget.partnerId, lat, lng);
        if (!mounted) return;
        if (saved.isOk) {
          ref.invalidate(setupChecklistProvider(widget.partnerId));
          AppToast.show(context, message: l.shopSpotSaved, tone: AppToastTone.success);
          Navigator.of(context).pop();
          return;
        }
        setState(() => _saveFailed = true);
      case LocationMissing(:final problem):
        setState(() => _problem = problem);
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final problem = _problem;
    final message = _saveFailed
        ? l.saveChangesFailed
        : switch (problem) {
            null => null,
            LocationProblem.serviceOff => l.locationServiceOff,
            LocationProblem.denied || LocationProblem.deniedForever => l.shopSpotDenied,
            LocationProblem.imprecise => l.shopSpotImprecise,
            LocationProblem.unavailable => l.shopSpotUnavailable,
          };
    final canFix = problem != null && problem != LocationProblem.unavailable && problem != LocationProblem.denied;
    return AppBottomSheet(
      title: l.shopSpotTitle,
      closeLabel: l.close,
      action: AppButton(label: l.useShopSpot, icon: AppIcons.locate, expand: true, loading: _busy, onPressed: _locate),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.shopSpotBody, style: t.body.copyWith(color: c.ink2)),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.s16),
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(AppIcons.alert, size: 18, color: c.warning),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(message, style: t.bodySm.copyWith(color: c.ink)),
                    ),
                  ],
                ),
              ),
              if (canFix)
                AppButton(
                  label: l.openSettings,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => ref.read(locationServiceProvider).openSettings(problem),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
