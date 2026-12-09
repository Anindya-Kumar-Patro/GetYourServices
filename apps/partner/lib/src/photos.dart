import 'dart:typed_data' show Uint8List;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:gys_partner/src/home.dart' show setupChecklistProvider;
import 'package:gys_partner/src/media_picker.dart';
import 'package:gys_partner/src/price_list.dart' show priceListProvider;
import 'package:gys_shell/gys_shell.dart';
import 'package:material_ui/material_ui.dart';

/// The shop's photos (front, inside, work in order).
final FutureProviderFamily<Result<List<ShopPhoto>>, String> shopPhotosProvider = FutureProvider.autoDispose
    .family<Result<List<ShopPhoto>>, String>(
      (ref, partnerId) => ref.watch(shopMediaRepositoryProvider).photos(partnerId),
    );

/// How a stored photo is drawn; tests draw a placeholder instead.
final photoImageProvider = Provider<ImageProvider? Function(String url)>((ref) => NetworkImage.new);

/// Message for a refused or failed upload.
String uploadProblem(AppLocalizations l, AppFailure f, {required int maxMb}) => switch (f) {
  FileRefused(problem: FileProblem.tooBig) => l.fileTooBig(maxMb),
  FileRefused(problem: FileProblem.wrongType) => l.fileWrongType,
  _ => l.uploadFailed,
};

/// Camera or gallery. Returns null when dismissed.
Future<bool?> askCamera(BuildContext context) {
  final l = context.l10n;
  return showAppBottomSheet<bool>(
    context,
    builder: (context) => AppBottomSheet(
      closeLabel: l.close,
      child: SettingsGroup(
        children: [
          SettingsTile(icon: AppIcons.camera, title: l.takePhoto, onTap: () => Navigator.of(context).pop(true)),
          SettingsTile(icon: AppIcons.image, title: l.chooseFromGallery, onTap: () => Navigator.of(context).pop(false)),
        ],
      ),
    ),
  );
}

/// Shop front, inside, and the work gallery: add (camera or gallery),
/// replace, reorder, tag with a garment, remove. Each change saves at once.
class PhotosScreen extends ConsumerStatefulWidget {
  const new({required this.partnerId, super.key});

  final String partnerId;

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  /// What's uploading now: front, inside, or how many work photos.
  PhotoKind? _uploadingKind;
  int _uploadingCount = 0;

  void _refresh() => ref
    ..invalidate(shopPhotosProvider(widget.partnerId))
    ..invalidate(setupChecklistProvider(widget.partnerId));

  Future<void> _add(PhotoKind kind, {required int haveWork}) async {
    final camera = await askCamera(context);
    if (camera == null || !mounted) return;
    final room = maxWorkPhotos - haveWork;
    final picked = await ref
        .read(mediaPickerProvider)
        .photos(camera: camera, limit: kind == PhotoKind.work ? room.clamp(1, 20) : 1);
    if (picked.isEmpty || !mounted) return;
    await _upload(kind, picked.take(kind == PhotoKind.work ? room : 1).toList(), haveWork: haveWork);
    if (mounted) _refresh();
  }

  Future<void> _upload(PhotoKind kind, List<Uint8List> files, {required int haveWork}) async {
    final l = context.l10n;
    final repo = ref.read(shopMediaRepositoryProvider);
    setState(() {
      _uploadingKind = kind;
      _uploadingCount = files.length;
    });
    var added = 0;
    AppFailure? problem;
    for (final (i, bytes) in files.indexed) {
      final result = await repo.addPhoto(widget.partnerId, kind, bytes, sort: haveWork + i);
      switch (result) {
        case Ok():
          added++;
        case Err(:final failure):
          problem ??= failure;
      }
      if (mounted) setState(() => _uploadingCount = files.length - i - 1);
    }
    if (!mounted) return;
    setState(() => _uploadingKind = null);
    if (added > 0) AppToast.show(context, message: l.photosAdded(added), tone: AppToastTone.success);
    if (problem != null) {
      AppToast.show(context, message: uploadProblem(l, problem, maxMb: 5), tone: AppToastTone.error);
    }
  }

  Future<void> _openWork(List<ShopPhoto> work, int index) async {
    await showAppBottomSheet<void>(
      context,
      builder: (_) => _WorkPhotoSheet(partnerId: widget.partnerId, work: work, index: index),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final state = ref.watch(shopPhotosProvider(widget.partnerId));
    final image = ref.watch(photoImageProvider);

    Widget heading(String text, {String? detail}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Wrap(
        spacing: AppSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(text, style: t.h3),
          if (detail != null) Text(detail, style: t.bodySm.copyWith(color: c.ink2)),
        ],
      ),
    );

    return FormPage(
      title: l.photosTitle,
      body: l.photosBody,
      leading: const FormBackButton(),
      children: [
        switch (state) {
          AsyncValue(value: Ok(value: final photos)) => Builder(
            builder: (context) {
              final work = [
                for (final p in photos)
                  if (p.kind == PhotoKind.work) p,
              ];
              ShopPhoto? one(PhotoKind k) => photos.where((p) => p.kind == k).firstOrNull;
              final uploadingWork = _uploadingKind == PhotoKind.work;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (kind, title) in [
                    (PhotoKind.front, l.setupFrontPhoto),
                    (PhotoKind.inside, l.setupInsidePhoto),
                  ]) ...[
                    heading(title),
                    _SinglePhoto(
                      photo: one(kind),
                      image: image,
                      label: title,
                      uploading: _uploadingKind == kind,
                      onAdd: _uploadingKind != null ? null : () => _add(kind, haveWork: work.length),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                  ],
                  heading(
                    l.setupWorkPhotos,
                    detail: work.length < minWorkPhotos
                        ? l.workPhotosProgress(work.length, minWorkPhotos)
                        : l.workPhotosCount(work.length),
                  ),
                  if (uploadingWork) _Uploading(count: _uploadingCount),
                  PhotoGrid(
                    photos: [
                      for (final (i, p) in work.indexed)
                        AppPhoto(semanticLabel: l.workPhotoLabel(i + 1), image: image(p.url)),
                    ],
                    heroTagPrefix: 'work',
                    maxVisible: maxWorkPhotos + 1,
                    addLabel: work.length < maxWorkPhotos ? l.addPhotos : null,
                    onAdd: _uploadingKind != null || work.length >= maxWorkPhotos
                        ? null
                        : () => _add(PhotoKind.work, haveWork: work.length),
                    onOpen: (i) => _openWork(work, i),
                  ),
                  if (work.length >= maxWorkPhotos) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(l.workPhotoLimit(maxWorkPhotos), style: t.bodySm.copyWith(color: c.ink2)),
                  ],
                ],
              );
            },
          ),
          AsyncValue(value: Err()) || AsyncError() => ErrorState(
            title: l.somethingWrong,
            body: l.photosLoadError,
            retryLabel: l.retry,
            onRetry: () => ref.invalidate(shopPhotosProvider(widget.partnerId)),
          ),
          _ => SkeletonScope(semanticLabel: l.photosTitle, child: const SkeletonCard()),
        },
      ],
    );
  }
}

class _Uploading extends StatelessWidget {
  const new({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
        child: Row(
          children: [
            SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.primary)),
            const SizedBox(width: AppSpacing.s8),
            Text(count > 1 ? '${l.uploading} $count' : l.uploading, style: t.bodySm.copyWith(color: c.ink2)),
          ],
        ),
      ),
    );
  }
}

/// The front or inside photo, or a big "Add photo" tile.
class _SinglePhoto extends StatelessWidget {
  const new({required this.photo, required this.image, required this.label, required this.uploading, this.onAdd});

  final ShopPhoto? photo;
  final ImageProvider? Function(String url) image;
  final String label;
  final bool uploading;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = photo;
    if (uploading) return const _Uploading(count: 1);
    if (p == null) {
      return AppButton(
        label: l.addPhoto,
        icon: AppIcons.addPhoto,
        variant: AppButtonVariant.secondary,
        expand: true,
        onPressed: onAdd,
      );
    }
    final provider = image(p.url);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Semantics(
            image: true,
            label: label,
            child: provider == null
                ? const PhotoPlaceholder()
                : ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: Image(
                      image: provider,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, _) => const PhotoPlaceholder(),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: l.replacePhoto,
            icon: AppIcons.camera,
            variant: AppButtonVariant.ghost,
            onPressed: onAdd,
          ),
        ),
      ],
    );
  }
}

/// One work photo: move earlier / later, what it shows, remove.
class _WorkPhotoSheet extends ConsumerStatefulWidget {
  const new({required this.partnerId, required this.work, required this.index});

  final String partnerId;
  final List<ShopPhoto> work;
  final int index;

  @override
  ConsumerState<_WorkPhotoSheet> createState() => _WorkPhotoSheetState();
}

class _WorkPhotoSheetState extends ConsumerState<_WorkPhotoSheet> {
  late int? _garment = widget.work[widget.index].garmentTypeId;

  Future<void> _move(int by) async {
    final l = context.l10n;
    final ids = [for (final p in widget.work) p.id];
    final id = ids.removeAt(widget.index);
    ids.insert(widget.index + by, id);
    final result = await ref.read(shopMediaRepositoryProvider).arrangeWorkPhotos(ids);
    if (!mounted) return;
    if (!result.isOk) AppToast.show(context, message: l.saveChangesFailed, tone: AppToastTone.error);
    Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    final l = context.l10n;
    final ok = await AppDialog.show(
      context,
      AppDialog(
        title: l.removePhotoTitle,
        body: l.removePhotoBody,
        confirmLabel: l.removeAction,
        cancelLabel: l.cancel,
        destructive: true,
      ),
    );
    if (!ok || !mounted) return;
    final result = await ref.read(shopMediaRepositoryProvider).removePhoto(widget.work[widget.index]);
    if (!mounted) return;
    AppToast.show(
      context,
      message: result.isOk ? l.photoRemoved : l.saveChangesFailed,
      tone: result.isOk ? AppToastTone.success : AppToastTone.error,
    );
    Navigator.of(context).pop();
  }

  Future<void> _tag(int? garment) async {
    setState(() => _garment = garment);
    await ref.read(shopMediaRepositoryProvider).setPhotoGarment(widget.work[widget.index].id, garment);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final garments =
        ref.watch(priceListProvider(widget.partnerId)).value?.valueOrNull?.garments ?? const <GarmentOption>[];
    final i = widget.index;
    return AppBottomSheet(
      title: l.workPhotoLabel(i + 1),
      closeLabel: l.close,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                if (i > 0)
                  AppButton(
                    label: l.moveEarlier,
                    icon: AppIcons.chevronLeft,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _move(-1),
                  ),
                if (i < widget.work.length - 1)
                  AppButton(
                    label: l.moveLater,
                    icon: AppIcons.chevronRight,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _move(1),
                  ),
              ],
            ),
            if (garments.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s24),
              Text(l.photoGarment, style: t.label.copyWith(color: c.ink)),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final g in garments)
                    AppChip(
                      label: g.nameFor(lang),
                      selected: _garment == g.id,
                      onSelected: (on) => _tag(on ? g.id : null),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.s24),
            AppButton(
              label: l.removePhoto,
              icon: AppIcons.delete,
              variant: AppButtonVariant.destructive,
              expand: true,
              onPressed: _remove,
            ),
          ],
        ),
      ),
    );
  }
}
