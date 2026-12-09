import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/home.dart' show setupChecklistProvider;
import 'package:gys_partner/src/media_picker.dart';
import 'package:gys_partner/src/photos.dart' show uploadProblem;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<ShopDocument>>, String> shopDocumentsProvider = FutureProvider.autoDispose
    .family<Result<List<ShopDocument>>, String>(
      (ref, partnerId) => ref.watch(shopMediaRepositoryProvider).documents(partnerId),
    );

final FutureProviderFamily<Result<AgreementState>, String> agreementProvider = FutureProvider.autoDispose
    .family<Result<AgreementState>, String>(
      (ref, partnerId) => ref.watch(shopMediaRepositoryProvider).agreement(partnerId),
    );

/// 1000 → "10", 850 → "8.5".
String ratePercent(int bps) => bps % 100 == 0 ? '${bps ~/ 100}' : (bps / 100).toStringAsFixed(1);

StatusPill docPill(AppLocalizations l, ShopDocument? d) {
  final (label, tone) = switch (d?.status) {
    null => (l.docNotUploaded, StatusTone.neutral),
    DocStatus.pending => (l.docPending, StatusTone.info),
    DocStatus.approved => (l.docApproved, StatusTone.success),
    DocStatus.rejected => (l.docRejected, StatusTone.warning),
  };
  return StatusPill(label: label, tone: tone, semanticsPrefix: l.statusWord);
}

/// ID proof and shop proof: a photo or a PDF each, private to the owner and
/// the Dwaartak team. Owner only.
class DocumentsScreen extends ConsumerWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  Future<void> _upload(BuildContext context, WidgetRef ref, DocKind kind) async {
    final l = context.l10n;
    final camera = await showAppBottomSheet<bool>(
      context,
      builder: (context) => AppBottomSheet(
        closeLabel: l.close,
        child: SettingsGroup(
          children: [
            SettingsTile(icon: AppIcons.camera, title: l.takePhoto, onTap: () => Navigator.of(context).pop(true)),
            SettingsTile(icon: AppIcons.image, title: l.chooseFile, onTap: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
    if (camera == null || !context.mounted) return;
    final picked = await ref.read(mediaPickerProvider).document(camera: camera);
    if (picked == null || !context.mounted) return;
    final result = switch (picked) {
      PickedTooBig() => const Err<void>(FileRefused(FileProblem.tooBig)),
      PickedBytes(:final bytes) => await ref.read(shopMediaRepositoryProvider).addDocument(partnerId, kind, bytes),
    };
    if (!context.mounted) return;
    ref
      ..invalidate(shopDocumentsProvider(partnerId))
      ..invalidate(setupChecklistProvider(partnerId));
    switch (result) {
      case Ok():
        AppToast.show(context, message: l.docUploaded, tone: AppToastTone.success);
      case Err(:final failure):
        AppToast.show(context, message: uploadProblem(l, failure, maxMb: 10), tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final state = ref.watch(shopDocumentsProvider(partnerId));

    Widget card(DocKind kind, String title, String help, List<ShopDocument> docs) {
      final d = docs.where((x) => x.kind == kind).firstOrNull;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s24),
        child: SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.h3),
                  const SizedBox(height: AppSpacing.s4),
                  Text(help, style: t.bodySm.copyWith(color: c.ink2)),
                  const SizedBox(height: AppSpacing.s12),
                  docPill(l, d),
                  if (d != null) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(l.docUploadedOn(f.date(d.uploadedAt)), style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                  if (d?.status == DocStatus.rejected && (d?.note ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(l.statusReason(d!.note!.trim()), style: t.body.copyWith(color: c.ink)),
                  ],
                  if (d?.status != DocStatus.approved) ...[
                    const SizedBox(height: AppSpacing.s12),
                    AppButton(
                      label: d == null ? l.uploadAction : l.uploadAgain,
                      icon: AppIcons.addPhoto,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _upload(context, ref, kind),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return FormPage(
      title: l.documentsTitle,
      body: l.documentsBody,
      leading: const FormBackButton(),
      children: [
        switch (state) {
          AsyncValue(value: Ok(value: final docs)) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card(DocKind.idProof, l.setupIdProof, l.idProofHelp, docs),
              card(DocKind.shopProof, l.setupShopProof, l.shopProofHelp, docs),
            ],
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.documentsLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopDocumentsProvider(partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.documentsTitle, child: const SkeletonCard()),
        },
      ],
    );
  }
}

/// The partner agreement: plain-language points, the current rate, accept.
/// Owner only.
class AgreementScreen extends ConsumerStatefulWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  ConsumerState<AgreementScreen> createState() => _AgreementScreenState();
}

class _AgreementScreenState extends ConsumerState<AgreementScreen> {
  bool _agreed = false;
  bool _tried = false;
  bool _busy = false;

  Future<void> _accept() async {
    final l = context.l10n;
    setState(() => _tried = true);
    if (!_agreed) return;
    setState(() => _busy = true);
    // Device facts only (no personal data); the database adds the IP.
    final info = <String, Object>{
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      'app': 'pro',
      'app_version': ref.read(appVersionProvider).value ?? '',
      'language': Localizations.localeOf(context).languageCode,
    };
    final result = await ref.read(shopMediaRepositoryProvider).acceptAgreement(widget.partnerId, info);
    if (!mounted) return;
    setState(() => _busy = false);
    ref
      ..invalidate(agreementProvider(widget.partnerId))
      ..invalidate(setupChecklistProvider(widget.partnerId));
    switch (result) {
      case Ok():
        AppToast.show(context, message: l.agreementDone, tone: AppToastTone.success);
        Navigator.of(context).pop();
      case Err():
        AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final state = ref.watch(agreementProvider(widget.partnerId));
    final a = state.value?.valueOrNull;

    return FormPage(
      title: l.setupAgreement,
      body: l.agreementIntro,
      leading: const FormBackButton(),
      action: a != null && a.needed
          ? AppButton(label: l.acceptAction, expand: true, loading: _busy, onPressed: _accept)
          : null,
      children: [
        switch (state) {
          AsyncValue(value: Ok(value: final a)) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, point) in [
                l.agreementP1(ratePercent(a.rateBps)),
                l.agreementP2,
                l.agreementP3,
                l.agreementP4,
                l.agreementP5,
                l.agreementP6,
                l.agreementP7,
                l.agreementP8,
              ].indexed) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: AppSpacing.s24,
                      child: Text('${i + 1}.', style: t.body.copyWith(color: c.ink2)),
                    ),
                    Expanded(
                      child: Text(point, style: t.body.copyWith(color: c.ink)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
              const SizedBox(height: AppSpacing.s8),
              Text(l.agreementDraftNote(agreementVersion), style: t.bodySm.copyWith(color: c.ink2)),
              const SizedBox(height: AppSpacing.s24),
              if (!a.needed && a.acceptedVersion != null && a.acceptedAt != null)
                Row(
                  children: [
                    Icon(AppIcons.checkCircle, size: 20, color: c.success),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        l.agreementAcceptedOn(a.acceptedVersion!, GysFormat(l).date(a.acceptedAt!)),
                        style: t.body.copyWith(color: c.ink),
                      ),
                    ),
                  ],
                )
              else ...[
                SettingsGroup(
                  children: [
                    CheckboxListTile(
                      value: _agreed,
                      onChanged: (v) => setState(() => _agreed = v ?? false),
                      title: Text(l.agreeCheck, style: t.body.copyWith(color: c.ink)),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                ),
                if (_tried && !_agreed) AppFieldError(l.agreeFirst),
              ],
            ],
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.agreementLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(agreementProvider(widget.partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.setupAgreement, child: const SkeletonCard()),
        },
      ],
    );
  }
}
