import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_gallery/gallery/demos.dart';
import 'package:gys_gallery/gallery/specimen.dart';
import 'package:gys_gallery/preview/fixtures.dart';
import 'package:material_ui/material_ui.dart';

void _noop() {}

/// Every component, every state. Rendered by the gallery app and, page by
/// page, by the golden matrix (light/dark × en/or/hi × 1.0/2.0).
final galleryGroups = <GalleryGroup>[
  const GalleryGroup(id: 'actions', title: 'Buttons & chips', icon: AppIcons.check, sections: _actions),
  const GalleryGroup(id: 'inputs', title: 'Inputs', icon: AppIcons.edit, sections: _inputs),
  const GalleryGroup(id: 'cards', title: 'Cards & status', icon: AppIcons.orders, sections: _cards),
  const GalleryGroup(id: 'media', title: 'Photos & reviews', icon: AppIcons.image, sections: _media),
  const GalleryGroup(id: 'overlays', title: 'Pickers & overlays', icon: AppIcons.language, sections: _overlays),
  const GalleryGroup(id: 'feedback', title: 'Empty, error, loading', icon: AppIcons.info, sections: _feedback),
  const GalleryGroup(id: 'navigation', title: 'Navigation & settings', icon: AppIcons.home, sections: _navigation),
];

List<Widget> _actions(BuildContext context, PreviewCopy k) => [
  GallerySection(
    title: 'AppButton',
    children: [
      Spec('primary', AppButton(label: k['bookVisit'], onPressed: _noop, expand: true)),
      Spec('primary · loading', AppButton(label: k['bookVisit'], onPressed: _noop, loading: true, expand: true)),
      Spec('primary · disabled', AppButton(label: k['bookVisit'], onPressed: null, expand: true)),
      Spec(
        'secondary · with icon',
        AppButton(label: k['callShop'], icon: AppIcons.phone, variant: AppButtonVariant.secondary, onPressed: _noop),
      ),
      Spec(
        'secondary · disabled',
        AppButton(label: k['sendQuote'], variant: AppButtonVariant.secondary, onPressed: null),
      ),
      Spec('ghost', AppButton(label: k['seeAll'], variant: AppButtonVariant.ghost, onPressed: _noop)),
      Spec('destructive', AppButton(label: k['cancelOrder'], variant: AppButtonVariant.destructive, onPressed: _noop)),
      Spec(
        'focused (keyboard / switch access)',
        AppButton(label: k['sendQuote'], variant: AppButtonVariant.secondary, onPressed: _noop, autofocus: true),
      ),
    ],
  ),
  GallerySection(
    title: 'AppIconButton',
    children: [
      Spec(
        'plain · outlined · filled · loading · disabled',
        Wrap(
          spacing: AppSpacing.s8,
          children: [
            AppIconButton(
              icon: AppIcons.bell,
              tooltip: k['notifications'],
              variant: AppIconButtonVariant.plain,
              onPressed: _noop,
            ),
            AppIconButton(icon: AppIcons.phone, tooltip: k['callShop'], onPressed: _noop),
            AppIconButton(
              icon: AppIcons.plus,
              tooltip: k['addOne'],
              variant: AppIconButtonVariant.filled,
              onPressed: _noop,
            ),
            AppIconButton(icon: AppIcons.whatsapp, tooltip: k['whatsappShop'], loading: true, onPressed: _noop),
            AppIconButton(icon: AppIcons.minus, tooltip: k['removeOne'], onPressed: null),
          ],
        ),
      ),
    ],
  ),
  GallerySection(
    title: 'AppChip · FilterChipRow',
    bleed: true,
    children: [Spec('selected · unselected · disabled', bleed: true, ChipRowDemo(copy: k))],
  ),
  GallerySection(
    title: 'SectionHeader',
    bleed: true,
    children: [SectionHeader(title: k['nearYou'], actionLabel: k['seeAll'], onAction: _noop)],
  ),
];

List<Widget> _inputs(BuildContext context, PreviewCopy k) => [
  GallerySection(
    title: 'AppTextField',
    children: [
      AppTextField(label: k['fieldName'], hint: k['fieldNameHint']),
      AppTextField(
        label: k['fieldPrice'],
        initialValue: '450',
        prefixText: '₹',
        helper: k['fieldPriceHelper'],
        keyboardType: TextInputType.number,
      ),
      AppTextField(
        label: k['fieldPhone'],
        initialValue: '98765',
        prefixText: '+91',
        keyboardType: TextInputType.phone,
        error: k['fieldPhoneError'],
      ),
      AppTextField(
        label: k['fieldNote'],
        hint: k['fieldNoteHint'],
        initialValue: k['stepInProgressNote'],
        maxLength: 120,
        maxLines: 3,
      ),
      AppTextField(label: k['orderCodeLabel'], initialValue: k['orderCode'], enabled: false),
    ],
  ),
  GallerySection(
    title: 'OtpField',
    children: [
      Spec('empty', OtpField(semanticLabel: k['otpLabel'])),
      Spec('partly filled', OtpDemo(copy: k, initial: '4829')),
      Spec('error', OtpDemo(copy: k, initial: '482913', error: true)),
      Spec('disabled', OtpField(semanticLabel: k['otpLabel'], enabled: false)),
    ],
  ),
  GallerySection(
    title: 'MeasurementField · BodyDiagram',
    children: [MeasurementDemo(copy: k)],
  ),
  GallerySection(
    title: 'QuantityStepper · KgInput',
    children: [
      Spec('at minimum · middle · at maximum', StepperDemo(copy: k)),
      KgDemo(copy: k),
    ],
  ),
];

List<Widget> _cards(BuildContext context, PreviewCopy k) => [
  GallerySection(
    title: 'PartnerCard · row',
    children: [
      PartnerCard(
        name: k['shop1'],
        area: k['shop1Area'],
        verified: true,
        verifiedLabel: k['verified'],
        rating: '4.8 (126)',
        onTimeLabel: k['onTime96'],
        priceLabel: k['shop1Price'],
        readyDateLabel: k['shop1Ready'],
        action: SaveToggle(saved: false, onChanged: (_) {}, saveLabel: k['saveShop'], savedLabel: k['shopSaved']),
        onTap: _noop,
      ),
      Spec(
        'long name, long area, ₹1,25,000, new shop (no rating yet), saved',
        PartnerCard(
          name: k['longShop'],
          area: k['longArea'],
          verified: true,
          verifiedLabel: k['verified'],
          priceLabel: k['longPrice'],
          readyDateLabel: k['shop2Ready'],
          action: SaveToggle(saved: true, onChanged: (_) {}, saveLabel: k['saveShop'], savedLabel: k['shopSaved']),
          onTap: _noop,
        ),
      ),
    ],
  ),
  GallerySection(
    title: 'PartnerCard · portrait',
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: PartnerCard(
              layout: PartnerCardLayout.portrait,
              name: k['shop2'],
              area: k['shop2Area'],
              verified: true,
              verifiedLabel: k['verified'],
              rating: '4.9 (88)',
              priceLabel: k['shop2Price'],
              readyDateLabel: k['shop2Ready'],
              photoPlaceholderLabel: k['noPhotos'],
              onTap: _noop,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: PartnerCard(
              layout: PartnerCardLayout.portrait,
              name: k['longShop'],
              area: k['shop4Area'],
              priceLabel: k['shop4Price'],
              readyDateLabel: k['shop4Ready'],
              photoPlaceholderLabel: k['noPhotos'],
              onTap: _noop,
            ),
          ),
        ],
      ),
    ],
  ),
  GallerySection(
    title: 'OrderCard',
    children: [
      OrderCard(
        title: k['orderItem'],
        shopName: k['shop1'],
        statusLabel: k['inProgress'],
        statusTone: StatusTone.info,
        readyLabel: k['orderReady'],
        stepsDone: 4,
        stepsTotal: 7,
        progressLabel: k['stepProgress'],
        revised: true,
        onTap: _noop,
      ),
    ],
  ),
  GallerySection(
    title: 'StatusPill',
    children: [
      Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        children: [
          StatusPill(label: k['statusRequested'], tone: StatusTone.neutral, semanticsPrefix: k['statusWord']),
          StatusPill(label: k['inProgress'], tone: StatusTone.info, semanticsPrefix: k['statusWord']),
          StatusPill(label: k['statusReady'], tone: StatusTone.success, semanticsPrefix: k['statusWord']),
          StatusPill(label: k['statusDueSoon'], tone: StatusTone.warning, semanticsPrefix: k['statusWord']),
          StatusPill(label: k['statusOverdue'], tone: StatusTone.error, semanticsPrefix: k['statusWord']),
        ],
      ),
    ],
  ),
  GallerySection(
    title: 'ReadyDateBadge',
    children: [
      Spec('pill', ReadyDateBadge(label: k['shop1Ready'])),
      Spec('revised', ReadyDateBadge(label: k['orderReady'], revised: true, revisedLabel: k['revised'])),
      Spec('compact, in cards', ReadyDateBadge(label: k['shop3Ready'], compact: true)),
    ],
  ),
  GallerySection(
    title: 'StatusTimeline',
    children: [
      StatusTimeline(
        steps: [
          TimelineStep(label: k['stepRequested'], dateLabel: k['stepRequestedDate'], state: TimelineStepState.done),
          TimelineStep(label: k['stepMeasured'], dateLabel: k['stepMeasuredDate'], state: TimelineStepState.done),
          TimelineStep(
            label: k['stepInProgress'],
            dateLabel: k['stepInProgressDate'],
            note: k['stepInProgressNote'],
            revised: true,
            state: TimelineStepState.current,
          ),
          TimelineStep(label: k['stepTrial'], state: TimelineStepState.upcoming),
          TimelineStep(label: k['stepReady'], state: TimelineStepState.upcoming),
        ],
      ),
    ],
  ),
  GallerySection(
    title: 'PriceListSection · ServicePriceRow',
    children: [
      PriceListSection(
        title: k['stitching'],
        footnote: k['priceFootnote'],
        rows: [
          ServicePriceRow(name: k['priceBlouse'], detail: k['priceBlouseDetail'], priceLabel: '₹450', onTap: _noop),
          ServicePriceRow(name: k['priceSalwar'], detail: k['priceSalwarDetail'], priceLabel: '₹750'),
          ServicePriceRow(name: k['priceLehenga'], detail: k['priceLehengaDetail'], priceLabel: '₹1,25,000'),
        ],
      ),
    ],
  ),
];

List<Widget> _media(BuildContext context, PreviewCopy k) {
  List<AppPhoto> photos(int n) => [for (var i = 0; i < n; i++) AppPhoto(semanticLabel: '${k['workPhoto']} ${i + 1}')];
  return [
    GallerySection(
      title: 'RatingStars',
      children: [
        Spec(
          'display · 4.5 · 3 · none',
          Wrap(
            spacing: AppSpacing.s24,
            runSpacing: AppSpacing.s8,
            children: [
              RatingStars(value: 4.5, semanticLabel: k['rated45']),
              RatingStars(value: 3, semanticLabel: k['rated3']),
              RatingStars(value: 0, semanticLabel: k['rated0']),
            ],
          ),
        ),
        Spec('input', RatingInputDemo(copy: k)),
      ],
    ),
    GallerySection(
      title: 'ReviewCard',
      children: [
        ReviewCard(
          author: k['reviewAuthor'],
          dateLabel: k['reviewDate'],
          serviceLabel: k['priceBlouse'],
          rating: 4,
          ratingLabel: k['rated45'],
          body: k['reviewBody'],
          replyTitle: k['reviewReplyTitle'],
          reply: k['reviewReply'],
        ),
      ],
    ),
    GallerySection(
      title: 'PhotoGrid',
      children: [
        Spec('no photos', PhotoGrid(photos: const [], heroTagPrefix: 'g0', emptyLabel: k['noPhotos'])),
        Spec(
          'partner · add tile',
          PhotoGrid(photos: photos(2), heroTagPrefix: 'g1', addLabel: k['addPhoto'], onAdd: _noop),
        ),
        Spec(
          '9 photos, 6 shown',
          PhotoGrid(
            photos: photos(9),
            heroTagPrefix: 'g2',
            moreLabel: k.morePhotos,
            onOpen: (i) => PhotoViewer.open(
              context,
              photos: photos(9),
              heroTagPrefix: 'g2',
              initialIndex: i,
              closeLabel: k['closePhotos'],
            ),
          ),
        ),
      ],
    ),
    GallerySection(
      title: 'PhotoViewer',
      children: [
        Spec(
          'drag down to close, pinch to zoom',
          Frame(
            height: 360,
            child: PhotoViewer(photos: photos(6), heroTagPrefix: 'v', initialIndex: 1, closeLabel: k['closePhotos']),
          ),
        ),
      ],
    ),
  ];
}

List<AreaOption> galleryAreas(PreviewCopy k) => [
  AreaOption(id: 'sn', name: k['area'], detail: '751007', keywords: const ['Saheed Nagar', 'ସହିଦ ନଗର']),
  AreaOption(id: 'np', name: k['areaNayapalli'], detail: '751012', keywords: const ['Nayapalli']),
  AreaOption(id: 'pt', name: k['areaPatia'], detail: '751024', keywords: const ['Patia']),
  AreaOption(id: 'ot', name: k['areaOldTown'], detail: '751002', keywords: const ['Old Town']),
  AreaOption(id: 'kg', name: k['areaKhandagiri'], detail: '751030', keywords: const ['Khandagiri']),
];

const galleryLanguages = [
  LanguageOption(code: 'or', nativeName: 'ଓଡ଼ିଆ', englishName: 'Odia'),
  LanguageOption(code: 'hi', nativeName: 'हिन्दी', englishName: 'Hindi'),
  LanguageOption(code: 'en', nativeName: 'English', englishName: 'English'),
];

List<Widget> _overlays(BuildContext context, PreviewCopy k) {
  final c = AppColors.of(context);
  final sheetShape = Theme.of(context).bottomSheetTheme.shape;
  Widget sheet(Widget child, double height) => Frame(
    height: height,
    color: c.scrim,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: c.surface,
        shape: sheetShape,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Stands in for the theme's drag handle.
            Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.s16 - 2),
              width: 32,
              height: 4,
              decoration: BoxDecoration(color: c.border, borderRadius: AppRadius.fullAll),
            ),
            Flexible(child: child),
          ],
        ),
      ),
    ),
  );

  return [
    GallerySection(
      title: 'AreaPicker',
      children: [
        Spec(
          'chosen · not chosen',
          Wrap(
            spacing: AppSpacing.s16,
            children: [
              AreaPicker(
                areas: galleryAreas(k),
                selectedId: 'sn',
                onSelected: (_) {},
                placeholder: k['chooseArea'],
                sheetTitle: k['areaSheetTitle'],
                searchHint: k['areaSearch'],
                noResultsLabel: k['areaNoResults'],
                closeLabel: k['close'],
              ),
              AreaPicker(
                areas: galleryAreas(k),
                onSelected: (_) {},
                placeholder: k['chooseArea'],
                sheetTitle: k['areaSheetTitle'],
                searchHint: k['areaSearch'],
                noResultsLabel: k['areaNoResults'],
                closeLabel: k['close'],
              ),
            ],
          ),
        ),
        Spec(
          'sheet',
          sheet(
            SizedBox(
              height: 400,
              child: AreaPickerSheet(
                areas: galleryAreas(k),
                selectedId: 'sn',
                title: k['areaSheetTitle'],
                searchHint: k['areaSearch'],
                noResultsLabel: k['areaNoResults'],
                closeLabel: k['close'],
                onSelected: (_) {},
              ),
            ),
            470,
          ),
        ),
        Spec(
          'sheet · no results',
          sheet(
            SizedBox(
              height: 260,
              child: AreaPickerSheet(
                areas: galleryAreas(k),
                title: k['areaSheetTitle'],
                searchHint: k['areaSearch'],
                noResultsLabel: k['areaNoResults'],
                closeLabel: k['close'],
                initialQuery: 'Cuttack',
                onSelected: (_) {},
              ),
            ),
            330,
          ),
        ),
      ],
    ),
    GallerySection(
      title: 'LanguageSwitcher',
      children: [LanguageDemo(initial: k.languageCode)],
    ),
    GallerySection(
      title: 'AppBottomSheet',
      children: [
        sheet(
          AppBottomSheet(
            title: k['sheetBookTitle'],
            closeLabel: k['close'],
            action: AppButton(label: k['bookVisit'], onPressed: _noop, expand: true),
            child: Text(k['sheetBookBody'], style: AppTypography.of(context).body.copyWith(color: c.ink2)),
          ),
          300,
        ),
      ],
    ),
    GallerySection(
      title: 'AppDialog',
      children: [
        Frame(
          color: c.scrim,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
            child: AppDialog(
              title: k['dialogCancelTitle'],
              body: k['dialogCancelBody'],
              confirmLabel: k['cancelOrder'],
              cancelLabel: k['keepOrder'],
              destructive: true,
              icon: AppIcons.alert,
            ),
          ),
        ),
      ],
    ),
    GallerySection(
      title: 'AppToast (bottom snackbar)',
      children: [
        Spec('success', ToastSpecimen(message: k['toastSaved'], tone: AppToastTone.success)),
        Spec('neutral · with action', ToastSpecimen(message: k['toastSent'], actionLabel: k['undo'])),
        Spec(
          'error · with action',
          ToastSpecimen(message: k['toastFailed'], tone: AppToastTone.error, actionLabel: k['retry']),
        ),
        Spec(
          'live',
          Builder(
            builder: (context) => AppButton(
              label: k['toastSaved'],
              variant: AppButtonVariant.secondary,
              onPressed: () => AppToast.show(context, message: k['toastSent'], actionLabel: k['undo'], onAction: () {}),
            ),
          ),
        ),
      ],
    ),
  ];
}

List<Widget> _feedback(BuildContext context, PreviewCopy k) => [
  GallerySection(
    title: 'EmptyState',
    children: [
      Frame(
        child: EmptyState(
          title: k['emptyOrdersTitle'],
          body: k['emptyOrdersBody'],
          actionLabel: k['findShop'],
          onAction: _noop,
        ),
      ),
    ],
  ),
  GallerySection(
    title: 'ErrorState',
    children: [
      Spec(
        'ready to retry',
        Frame(
          child: ErrorState(title: k['errorTitle'], body: k['errorBody'], retryLabel: k['retry'], onRetry: _noop),
        ),
      ),
      Spec(
        'retrying',
        Frame(
          child: ErrorState(
            title: k['errorTitle'],
            body: k['errorBody'],
            retryLabel: k['retry'],
            onRetry: _noop,
            retrying: true,
          ),
        ),
      ),
    ],
  ),
  GallerySection(
    title: 'OfflineBanner',
    children: [
      Frame(child: OfflineBanner(visible: true, message: k['offline'])),
      Spec('toggle', OfflineDemo(copy: k)),
    ],
  ),
  GallerySection(
    title: 'Skeleton',
    children: [
      Spec(
        'line · box',
        SkeletonScope(
          semanticLabel: k['loadingShops'],
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(widthFactor: 0.7, height: 16),
              SizedBox(height: AppSpacing.s8),
              SkeletonLine(widthFactor: 0.45),
              SizedBox(height: AppSpacing.s16),
              SkeletonBox(width: 112, height: 112, borderRadius: AppRadius.mdAll),
            ],
          ),
        ),
      ),
      Spec('card list', SkeletonList(semanticLabel: k['loadingShops'], count: 2)),
    ],
  ),
];

List<AppNavDestination> galleryDestinations(PreviewCopy k) => [
  AppNavDestination(icon: AppIcons.home, label: k['home']),
  AppNavDestination(icon: AppIcons.search, label: k['search']),
  AppNavDestination(icon: AppIcons.orders, label: k['orders'], badge: '2'),
  AppNavDestination(icon: AppIcons.profile, label: k['profile']),
];

List<Widget> _navigation(BuildContext context, PreviewCopy k) {
  Widget scrollDemo(double offset) => Frame(
    height: 260,
    child: CustomScrollView(
      controller: ScrollController(initialScrollOffset: offset),
      slivers: [
        AppTopBar(
          title: k['ordersTitle'],
          actions: [
            AppIconButton(
              icon: AppIcons.bell,
              tooltip: k['notifications'],
              variant: AppIconButtonVariant.plain,
              onPressed: _noop,
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.s8),
          sliver: SliverList.separated(
            itemCount: 4,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
            itemBuilder: (_, _) => OrderCard(
              title: k['orderItem'],
              shopName: k['shop1'],
              statusLabel: k['inProgress'],
              statusTone: StatusTone.info,
              readyLabel: k['orderReady'],
              stepsDone: 4,
              stepsTotal: 7,
              progressLabel: k['stepProgress'],
            ),
          ),
        ),
      ],
    ),
  );

  return [
    GallerySection(
      title: 'AppTopBar',
      children: [Spec('expanded', scrollDemo(0)), Spec('collapsed after scrolling', scrollDemo(400))],
    ),
    GallerySection(
      title: 'AppBottomNav',
      children: [
        Frame(
          child: AppBottomNav(destinations: galleryDestinations(k), selectedIndex: 0, onSelected: (_) {}),
        ),
      ],
    ),
    GallerySection(
      title: 'AppNavScaffold · rail from 600 dp',
      children: [
        Frame(
          height: 320,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: const Size(700, 320)),
            child: AppNavScaffold(
              destinations: galleryDestinations(k),
              selectedIndex: 2,
              onSelected: (_) {},
              body: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    ),
    GallerySection(
      title: 'SettingsTile · SettingsGroup',
      children: [SettingsDemo(copy: k)],
    ),
    GallerySection(
      title: 'ChecklistTile',
      children: [
        SettingsGroup(
          title: k['checklistTitle'],
          children: [
            ChecklistTile(title: k['setupHours'], done: true, stateLabel: k['setupDone']),
            ChecklistTile(
              title: k['setupWorkPhotos'],
              done: false,
              stateLabel: k['setupToDo'],
              detail: k['setupWorkCount'],
              onTap: () {},
            ),
            ChecklistTile(
              title: k['setupLocation'],
              done: false,
              stateLabel: k['setupToDo'],
              detail: k['setupOptional'],
            ),
          ],
        ),
      ],
    ),
  ];
}
