// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get home => 'Home';

  @override
  String get search => 'Search';

  @override
  String get orders => 'Orders';

  @override
  String get profile => 'Profile';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get seeAll => 'See all';

  @override
  String get notifications => 'Notifications';

  @override
  String get verified => 'Verified';

  @override
  String get bookVisit => 'Book visit';

  @override
  String get sendQuote => 'Send quote';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get keepOrder => 'Keep order';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get callShop => 'Call shop';

  @override
  String get whatsappShop => 'WhatsApp shop';

  @override
  String get retry => 'Try again';

  @override
  String get undo => 'Undo';

  @override
  String get getHelp => 'Get help with this order';

  @override
  String get statusWord => 'Status';

  @override
  String get inProgress => 'In progress';

  @override
  String get statusRequested => 'Requested';

  @override
  String get statusReady => 'Ready';

  @override
  String get revised => 'revised';

  @override
  String get payAtShop => 'Pay at shop';

  @override
  String get chooseArea => 'Choose your area';

  @override
  String get areaSheetTitle => 'Your area';

  @override
  String get areaSearch => 'Search area or PIN';

  @override
  String get areaNoResults => 'No area matches. Try a nearby locality or PIN.';

  @override
  String get fieldName => 'Your name';

  @override
  String get fieldPhone => 'Mobile number';

  @override
  String get fieldPhoneError => 'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.';

  @override
  String get otpError => 'That code is wrong or has expired. Check WhatsApp and try again.';

  @override
  String get emptyOrdersTitle => 'No orders yet';

  @override
  String get emptyOrdersBody => 'Book a visit with a shop and your order will show here.';

  @override
  String get findShop => 'Find a shop';

  @override
  String get errorTitle => 'Couldn’t load shops';

  @override
  String get errorBody => 'Check your connection and try again. Your saved details are safe.';

  @override
  String get offline => 'You’re offline. Showing saved details.';

  @override
  String get loadingShops => 'Loading shops';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsHelp => 'Help';

  @override
  String get logout => 'Log out';

  @override
  String get removeOne => 'Remove one';

  @override
  String get addOne => 'Add one';

  @override
  String get closePhotos => 'Close photos';

  @override
  String get noPhotos => 'No photos yet';

  @override
  String get unitIn => 'in';

  @override
  String get unitCm => 'cm';

  @override
  String get kgUnit => 'kg';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String readyBy(String date) {
    return 'Ready by $date';
  }

  @override
  String fromPrice(String price) {
    return 'from $price';
  }

  @override
  String perKg(String price) {
    return '$price/kg';
  }

  @override
  String stepOfTotal(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String ratedOutOf5(String rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String otpSentTo(String phone) {
    return 'Enter the 6-digit code we sent on WhatsApp to $phone';
  }

  @override
  String morePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count more photos', one: '1 more photo');
    return '$_temp0';
  }

  @override
  String get readyToday => 'Ready today';

  @override
  String get readyTomorrow => 'Ready tomorrow';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get continueLabel => 'Continue';

  @override
  String get changeLaterHint => 'You can change this later in Profile.';

  @override
  String get shop => 'Shop';

  @override
  String get customerHomeTitle => 'Shops near you are on their way';

  @override
  String get customerHomeBody => 'We’re adding tailors, laundries and fabric shops in your area. Check back soon.';

  @override
  String get partnerHomeTitle => 'No requests yet';

  @override
  String get partnerHomeBody => 'When a customer books a visit, it shows up here.';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get maintenanceTitle => 'We’re doing some upkeep';

  @override
  String get maintenanceBody => 'The app will be back shortly. Your orders and saved details are safe.';

  @override
  String get updateTitle => 'Update needed';

  @override
  String get updateBody => 'This version is too old to use. Update from the Play Store to continue.';

  @override
  String get updateAction => 'Update';

  @override
  String get signInTitle => 'Sign in with your mobile';

  @override
  String get signInBody => 'We’ll send a 6-digit code on WhatsApp.';

  @override
  String get phoneHint => '10-digit number';

  @override
  String get sendCodeWhatsApp => 'Send code on WhatsApp';

  @override
  String get termsNotice => 'By continuing, you agree to Dwaartak’s Terms and Privacy Policy.';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String get otpSemantic => '6-digit code';

  @override
  String resendIn(int seconds) {
    return 'Resend code in $seconds s';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get codeResent => 'New code sent on WhatsApp.';

  @override
  String get changeNumber => 'Change number';

  @override
  String get verifyCode => 'Verify';

  @override
  String get tooManyTries => 'Too many tries. Wait a minute and try again.';

  @override
  String get whatsappUnavailable => 'WhatsApp codes aren’t available right now. Please try again later.';

  @override
  String get somethingWrong => 'Something went wrong. Please try again.';

  @override
  String get setupTitle => 'Tell us about you';

  @override
  String get setupBody => 'Shops see your name on your orders.';

  @override
  String get nameError => 'Enter your name.';

  @override
  String get areaError => 'Choose your area.';

  @override
  String get whatsappConsent => 'Send me order updates on WhatsApp';

  @override
  String get whatsappConsentHelper => 'You can turn this off any time in Profile.';

  @override
  String get joinShopTitle => 'Join your shop';

  @override
  String get joinShopBody =>
      'Ask the shop owner for your 8-character invite code. It works only with this mobile number.';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String get inviteCodeError => 'That code isn’t valid for this number. Ask the owner for a new one.';

  @override
  String get joinShop => 'Join shop';

  @override
  String get registerShopSoon => 'Own a shop? Registering a new shop opens in the next update.';

  @override
  String get signOutConfirmTitle => 'Log out?';

  @override
  String get signOutConfirmBody => 'You’ll need a WhatsApp code to sign in again.';

  @override
  String get cancel => 'Cancel';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteConfirmTitle => 'Delete your account?';

  @override
  String get deleteConfirmBody =>
      'Your profile, family and measurements are deleted after 24 hours. You can cancel until then.';

  @override
  String get deleteScheduled => 'Your account will be deleted in 24 hours.';

  @override
  String get deleteBlockedOrders => 'You have orders in progress. Finish or cancel them first.';

  @override
  String get deleteBlockedShop => 'You own a shop. Close it or transfer it first (contact support).';

  @override
  String get keepAccount => 'Keep my account';

  @override
  String get deletionCancelled => 'Your account will not be deleted.';

  @override
  String get profileLoadError => 'Couldn’t load your profile. Check your connection and try again.';

  @override
  String get brandName => 'Dwaartak';

  @override
  String get brandTagline => 'Craft, Closer to You.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get signInOr => 'or';

  @override
  String get googleSignInError => 'Couldn’t sign in with Google. Try again, or use your mobile number.';

  @override
  String get confirmPhoneTitle => 'Confirm your mobile';

  @override
  String get confirmPhoneBody => 'Shops send order updates to this number. We’ll send a 6-digit code on WhatsApp.';

  @override
  String get phoneInUseTitle => 'This number already has a Dwaartak account';

  @override
  String get phoneInUseBody =>
      'Verify it with a WhatsApp code and we’ll add Google to that account. Your orders and measurements stay with it.';

  @override
  String get useExistingAccount => 'Verify and add Google';

  @override
  String get useDifferentNumber => 'Use a different number';

  @override
  String get linkGoogleNote => 'After this code, Google is added to your account.';

  @override
  String get googleLinked => 'Google added. Next time, sign in either way.';

  @override
  String get googleLinkFailed => 'Signed in. Google couldn’t be added, so use your mobile next time.';

  @override
  String get homeSearchHint => 'Search tailors, laundry, shoe care…';

  @override
  String get moreCategories => 'More';

  @override
  String get allServicesTitle => 'All services';

  @override
  String get shopsNearYou => 'Shops near you';

  @override
  String get useMyLocation => 'Use my current location';

  @override
  String get findingArea => 'Finding your area…';

  @override
  String get locationDenied => 'Location is off for Dwaartak. Pick your area, or allow it in Settings.';

  @override
  String get locationServiceOff => 'Location is switched off on your phone.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get outsideCity => 'You seem to be outside Bhubaneswar. Pick an area to browse shops.';

  @override
  String get locationUnavailable => 'Couldn’t find your location. Pick your area instead.';

  @override
  String areaDetected(String area) {
    return 'Showing shops near $area';
  }

  @override
  String distanceKm(String km) {
    return '$km km';
  }

  @override
  String distanceM(String m) {
    return '$m m';
  }

  @override
  String areaAndDistance(String area, String distance) {
    return '$area · $distance';
  }

  @override
  String ratingWithCount(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String get newOnDwaartak => 'New on Dwaartak';

  @override
  String onTimePct(int pct) {
    return '$pct% on time';
  }

  @override
  String replyStats(int pct, int minutes) {
    return 'Replies to $pct% · usually within $minutes min';
  }

  @override
  String replyRateOnly(int pct) {
    return 'Replies to $pct%';
  }

  @override
  String get closedNow => 'Closed now';

  @override
  String get notTakingRequests => 'Not taking requests';

  @override
  String get womenTailorsVerified => 'Women tailors · verified';

  @override
  String get noShopsTitle => 'No shops here yet';

  @override
  String get noShopsBody => 'Try another area or service.';

  @override
  String noSearchResults(String query) {
    return 'No shops match “$query”';
  }

  @override
  String get noSearchResultsBody => 'Try a shorter word, like “blouse” or “dry clean”.';

  @override
  String get shopsLoadError => 'Couldn’t load shops';

  @override
  String get shopsLoadErrorBody => 'Check your connection and try again.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get chooseAreaToBrowse => 'Choose your area to see shops near you.';

  @override
  String get sortTitle => 'Sort by';

  @override
  String sortChip(String sort) {
    return 'Sort: $sort';
  }

  @override
  String get sortRecommended => 'Recommended';

  @override
  String get sortNearest => 'Nearest';

  @override
  String get sortRating => 'Highest rated';

  @override
  String get sortOnTime => 'Most on time';

  @override
  String get sortReply => 'Quickest to reply';

  @override
  String get filters => 'Filters';

  @override
  String filtersCount(int count) {
    return 'Filters · $count';
  }

  @override
  String get filterOpenNow => 'Open now';

  @override
  String get filterWomenTailors => 'Women tailors (verified)';

  @override
  String get filterHomeMeasurement => 'Home measurement';

  @override
  String get filterPickup => 'Pickup & drop';

  @override
  String get filterExpress => 'Express';

  @override
  String get filterRating => 'Rating';

  @override
  String get ratingAny => 'Any';

  @override
  String ratingAtLeast(String rating) {
    return '$rating+';
  }

  @override
  String get showShops => 'Show shops';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get noFilterResults => 'No shops match these filters';

  @override
  String get noFilterResultsBody => 'Try turning a filter off.';

  @override
  String openUntil(String time) {
    return 'Open now · closes $time';
  }

  @override
  String closedOpensAt(String day, String time) {
    return 'Closed · opens $day, $time';
  }

  @override
  String onLeaveUntil(String date) {
    return 'On leave until $date';
  }

  @override
  String get directions => 'Directions';

  @override
  String get openInMaps => 'Open in Google Maps';

  @override
  String get couldNotOpen => 'Couldn’t open that on this phone.';

  @override
  String get aboutShop => 'About';

  @override
  String get goodToKnow => 'Good to know';

  @override
  String get priceList => 'Price list';

  @override
  String get openingHours => 'Opening hours';

  @override
  String get addressTitle => 'Address';

  @override
  String get reviewsTitle => 'Reviews';

  @override
  String feeWithinKm(String fee, int km) {
    return '$fee · within $km km';
  }

  @override
  String freeWithinKm(int km) {
    return 'Free · within $km km';
  }

  @override
  String expressSurcharge(int pct) {
    return '+$pct% for a faster date';
  }

  @override
  String get makesFor => 'Makes for';

  @override
  String get serveWomen => 'Women';

  @override
  String get serveMen => 'Men';

  @override
  String get serveKids => 'Kids';

  @override
  String get speaks => 'Speaks';

  @override
  String perMetre(String price) {
    return '$price/m';
  }

  @override
  String perPiece(String price) {
    return '$price each';
  }

  @override
  String perSet(String price) {
    return '$price/set';
  }

  @override
  String get priceOnQuote => 'On quote';

  @override
  String turnaroundDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
      zero: 'Same day',
    );
    return '$_temp0';
  }

  @override
  String get expressAvailable => 'Express available';

  @override
  String get stockLow => 'Low stock';

  @override
  String get stockOut => 'Out of stock';

  @override
  String get closedAllDay => 'Closed';

  @override
  String hoursRange(String opens, String closes) {
    return '$opens – $closes';
  }

  @override
  String leaveRange(String from, String to) {
    return 'On leave $from – $to';
  }

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count reviews', one: '1 review');
    return '$_temp0';
  }

  @override
  String seeAllReviews(int count) {
    return 'See all $count reviews';
  }

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String get noReviewsBody => 'Reviews come from customers after a finished order.';

  @override
  String get replyFromShop => 'Reply from the shop';

  @override
  String ratedOutOfFive(String rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String starsCount(int stars, int count) {
    return '$stars stars: $count';
  }

  @override
  String get reportShop => 'Report this shop';

  @override
  String get reportTitle => 'What’s wrong?';

  @override
  String get reportClosedOrMoved => 'Closed or wrong address';

  @override
  String get reportWrongDetails => 'Wrong prices or details';

  @override
  String get reportRudeOrUnsafe => 'Rude or unsafe behaviour';

  @override
  String get reportFakeOrStolen => 'Fake shop or someone else’s photos';

  @override
  String get reportOther => 'Something else';

  @override
  String get reportNoteHint => 'Tell us more (optional)';

  @override
  String get reportNoteRequired => 'Tell us what’s wrong';

  @override
  String get reportPrivacyNote => 'Only the Dwaartak team sees this. The shop isn’t told who reported it.';

  @override
  String get sendReport => 'Send report';

  @override
  String get reportSent => 'Thanks. Our team will look into it.';

  @override
  String get reportAlready => 'You’ve already reported this shop. We’re looking into it.';

  @override
  String get reportFailed => 'Couldn’t send. Check your connection and try again.';

  @override
  String get shopUnavailableTitle => 'This shop isn’t available';

  @override
  String get shopUnavailableBody => 'It may have closed or paused. Try another shop nearby.';

  @override
  String get shopLoadError => 'Couldn’t load this shop';

  @override
  String get moreReviewsError => 'Couldn’t load more reviews.';

  @override
  String get loadMore => 'Load more';

  @override
  String get saveShop => 'Save shop';

  @override
  String get shopSaved => 'Saved';

  @override
  String get savedShops => 'Saved shops';

  @override
  String get removedFromSaved => 'Removed from saved shops';

  @override
  String get saveFailed => 'Couldn’t save the shop. Check your connection and try again.';

  @override
  String get unsaveFailed => 'Couldn’t remove the shop. Try again.';

  @override
  String get noSavedShops => 'No saved shops yet';

  @override
  String get noSavedShopsBody => 'Tap the heart on a shop to keep it here for next time.';

  @override
  String get findShops => 'Find shops';

  @override
  String closedOpensToday(String time) {
    return 'Closed · opens at $time';
  }

  @override
  String closedOpensTomorrow(String time) {
    return 'Closed · opens tomorrow, $time';
  }

  @override
  String get loadingReviews => 'Loading reviews';

  @override
  String get chooseShopTitle => 'Choose a shop';

  @override
  String get chooseShopBody => 'You work at more than one shop. You can switch any time from Profile.';

  @override
  String get switchShop => 'Switch shop';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleStaff => 'Staff';

  @override
  String get roleRunner => 'Runner';

  @override
  String membershipLine(String role, String code) {
    return '$role · $code';
  }

  @override
  String get shopStatusDraft => 'Setting up';

  @override
  String get shopStatusSubmitted => 'Sent for approval';

  @override
  String get shopStatusUnderReview => 'Being checked';

  @override
  String get shopStatusLive => 'Live';

  @override
  String get shopStatusRejected => 'Changes needed';

  @override
  String get shopStatusSuspended => 'Paused by Dwaartak';

  @override
  String get shopSetupTitle => 'Finish setting up your shop';

  @override
  String get shopSetupBody => 'Customers can find you once Dwaartak approves your shop.';

  @override
  String setupProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get setupStaffBody => 'The owner is setting up the shop. Requests show up here once it’s live.';

  @override
  String get reviewTitle => 'We’re checking your shop';

  @override
  String get reviewBody =>
      'We’ll look at your details, photos and documents, and tell you here once it’s approved. Nothing to do for now.';

  @override
  String get rejectedTitle => 'Some changes are needed';

  @override
  String get rejectedBody => 'Fix these, then send your shop again.';

  @override
  String statusReason(String reason) {
    return 'Reason from Dwaartak: $reason';
  }

  @override
  String get suspendedTitle => 'Your shop is paused';

  @override
  String get suspendedBody =>
      'Customers can’t find your shop or send requests. Contact Dwaartak support to sort it out.';

  @override
  String get checklistTitle => 'Before approval';

  @override
  String get setupLocation => 'Shop location';

  @override
  String get setupHours => 'Opening hours';

  @override
  String get setupServices => 'Price list';

  @override
  String get setupFrontPhoto => 'Photo of the shop front';

  @override
  String get setupInsidePhoto => 'Photo inside the shop';

  @override
  String get setupWorkPhotos => 'Photos of your work';

  @override
  String get setupIdProof => 'Your ID proof';

  @override
  String get setupShopProof => 'Shop proof';

  @override
  String get setupAgreement => 'Partner agreement';

  @override
  String setupCount(int have, int need) {
    return '$have of $need';
  }

  @override
  String get setupOptional => 'Optional';

  @override
  String get setupDone => 'Done';

  @override
  String get setupToDo => 'To do';

  @override
  String get loadingChecklist => 'Loading your checklist';

  @override
  String get checklistLoadError => 'Couldn’t load your checklist. Check your connection and try again.';

  @override
  String get startTitle => 'Get started';

  @override
  String get startBody => 'Register your shop, or join a shop you work at.';

  @override
  String get ownShopOption => 'I own a shop';

  @override
  String get ownShopOptionSub => 'Register it and send it for approval';

  @override
  String get workAtShopOption => 'I work at a shop';

  @override
  String get workAtShopOptionSub => 'Join with the invite code from the owner';

  @override
  String get registerTitle => 'Register your shop';

  @override
  String get registerBody => 'Customers see these details. You can change them later.';

  @override
  String get fieldShopName => 'Shop name';

  @override
  String get shopNameError => 'Enter your shop’s name.';

  @override
  String get whatYouOffer => 'What you offer';

  @override
  String get offerError => 'Choose at least one.';

  @override
  String get shopAreaLabel => 'Area of the shop';

  @override
  String get fieldAddress => 'Shop address';

  @override
  String get addressHelper => 'Shop or plot number, street, locality';

  @override
  String get addressError => 'Enter the shop’s address.';

  @override
  String get fieldLandmark => 'Landmark (optional)';

  @override
  String get landmarkHelper => 'For example: opposite the bus stand';

  @override
  String get fieldShopPhone => 'Shop phone (optional)';

  @override
  String get shopPhoneHelper => 'Customers can call this number. Leave it empty to hide it.';

  @override
  String get shopPhoneError => 'Enter a 10-digit phone number.';

  @override
  String get shopSpotTitle => 'Shop location';

  @override
  String get shopSpotBody =>
      'Stand at your shop and tap below, so customers see the right distance. Not there now? Set it later from Home.';

  @override
  String get useShopSpot => 'I’m at the shop: use this spot';

  @override
  String get shopSpotSaved => 'Location set';

  @override
  String get shopSpotRetake => 'Take it again';

  @override
  String shopSpotFar(String km, String area) {
    return 'This spot is $km km from $area. Are you at the shop?';
  }

  @override
  String get shopSpotImprecise =>
      'Your phone gave only an approximate location. Turn on Precise location for Dwaartak Pro, step near the shop door and try again.';

  @override
  String get shopSpotDenied => 'Location is off for Dwaartak Pro. Allow it in Settings, or set the location later.';

  @override
  String get shopSpotUnavailable => 'Couldn’t get the location. Try again in the open, or set it later.';

  @override
  String get createShop => 'Create shop';

  @override
  String get createShopFailed => 'Couldn’t create the shop. Check your connection and try again.';

  @override
  String get findingSpot => 'Finding your location';

  @override
  String get chooseShopArea => 'Choose the shop’s area';

  @override
  String get shopTabBody => 'What customers see about your shop.';

  @override
  String get shopDetailsTitle => 'Shop details';

  @override
  String get shopDetailsBody =>
      'About the shop, languages, who you make for and the visits you offer. Customers see this on your shop page.';

  @override
  String get notFilledIn => 'Not filled in yet';

  @override
  String get staffCantEditShop => 'Only the owner or a manager can change the shop’s details.';

  @override
  String get shopDetailsLoadError => 'Couldn’t load your shop’s details.';

  @override
  String get fieldAbout => 'About your shop';

  @override
  String get aboutHelper => 'What you’re known for, since when, your specialities';

  @override
  String get languagesLabel => 'Languages you speak';

  @override
  String get servesLabel => 'Who you make for';

  @override
  String get homeMeasureSub => 'Go to the customer’s home to take measurements';

  @override
  String get pickupSub => 'Collect clothes from the customer and bring them back';

  @override
  String get expressSub => 'Finish sooner than usual for an extra charge';

  @override
  String get fieldRadius => 'How far you go';

  @override
  String get kmUnit => 'km';

  @override
  String get radiusError => 'Enter 1 to 50 km.';

  @override
  String get fieldVisitFee => 'Fee for the visit';

  @override
  String get visitFeeHelper => 'Leave empty if it’s free';

  @override
  String get fieldExpressPct => 'Extra charge for express';

  @override
  String get expressPctError => 'Enter 0 to 200 %.';

  @override
  String get detailsSaved => 'Shop details saved';

  @override
  String get saveChanges => 'Save';

  @override
  String get saveChangesFailed => 'Couldn’t save. Check your connection and try again.';

  @override
  String get discardTitle => 'Discard your changes?';

  @override
  String get discardBody => 'What you changed here won’t be saved.';

  @override
  String get discardAction => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get hoursBody => 'When customers can visit. Add a break if you close for lunch.';

  @override
  String get hoursNotSet => 'Not set';

  @override
  String hoursSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Open $count days a week',
      one: 'Open 1 day a week',
    );
    return '$_temp0';
  }

  @override
  String get hoursSaved => 'Opening hours saved';

  @override
  String get hoursNeedOneDay => 'Open the shop on at least one day.';

  @override
  String hoursOnDay(String day) {
    return 'Hours on $day';
  }

  @override
  String get openThisDay => 'Open on this day';

  @override
  String get opensLabel => 'Opens';

  @override
  String get closesLabel => 'Closes';

  @override
  String get addBreak => 'Add a break';

  @override
  String get removeTimes => 'Remove these times';

  @override
  String get closeAfterOpen => 'Closing time must be after opening time.';

  @override
  String get timesOverlap => 'These times overlap.';

  @override
  String get alsoUseFor => 'Use the same hours on';

  @override
  String get doneAction => 'Done';

  @override
  String get leaveTitle => 'Holidays and leave';

  @override
  String get leaveBody => 'Days the shop is closed. Customers can’t choose these days and see when you reopen.';

  @override
  String get noLeave => 'No holidays or leave planned';

  @override
  String leaveSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count coming up', one: '1 coming up');
    return '$_temp0';
  }

  @override
  String get addLeave => 'Add holiday or leave';

  @override
  String get pickDates => 'Choose the dates';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get leaveNote => 'Note for customers (optional)';

  @override
  String get leaveNoteHelper => 'For example: Raja festival';

  @override
  String get addAction => 'Add';

  @override
  String get leaveAdded => 'Leave added';

  @override
  String get leaveOverlap => 'These days overlap leave you’ve already added.';

  @override
  String get leaveTooLong => 'Leave can be at most 90 days.';

  @override
  String get leaveAddFailed => 'Couldn’t add the leave. Check your connection and try again.';

  @override
  String get removeLeaveTitle => 'Remove this leave?';

  @override
  String get removeLeaveBody => 'Customers will be able to choose these days again.';

  @override
  String get removeAction => 'Remove';

  @override
  String get leaveRemoved => 'Leave removed';

  @override
  String get leaveRemoveFailed => 'Couldn’t remove the leave. Try again.';

  @override
  String removeLeaveFor(String dates) {
    return 'Remove leave $dates';
  }

  @override
  String get priceListBody => 'What you do and what it costs. Customers see this on your shop page.';

  @override
  String get priceListEmpty => 'Nothing on your price list yet';

  @override
  String get priceListEmptyBody => 'Add what you do, with a price and how many days it takes.';

  @override
  String priceListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Nothing added yet',
    );
    return '$_temp0';
  }

  @override
  String get addService => 'Add a service';

  @override
  String get editService => 'Edit service';

  @override
  String get addStockItem => 'Add stock item';

  @override
  String get editStockItem => 'Edit stock item';

  @override
  String get hiddenFromCustomers => 'Hidden from customers';

  @override
  String get categoryLabel => 'Category';

  @override
  String get whatLabel => 'What you make or do';

  @override
  String get somethingElse => 'Something else';

  @override
  String get fieldServiceName => 'Name customers see';

  @override
  String get serviceNameHelper => 'Optional. For example: Designer blouse';

  @override
  String get serviceNameError => 'Choose one above or type a name.';

  @override
  String get priceTypeLabel => 'How you charge';

  @override
  String get modeFixed => 'Fixed price';

  @override
  String get modeFrom => 'Starting price';

  @override
  String get modePerKg => 'Per kg';

  @override
  String get modePerMetre => 'Per metre';

  @override
  String get modePerPiece => 'Per piece';

  @override
  String get modeQuote => 'After seeing the work';

  @override
  String get fieldPrice => 'Price';

  @override
  String get priceError => 'Enter the price in rupees.';

  @override
  String get turnaroundLabel => 'Days to finish';

  @override
  String get turnaroundHelper => '0 means ready the same day';

  @override
  String get dailyCapacityLabel => 'How many you take a day';

  @override
  String get dailyCapacityHelper => 'When a day is full, the next free day is offered';

  @override
  String get capacityError => 'Enter 1 to 1000.';

  @override
  String dailyCount(int count) {
    return '$count a day';
  }

  @override
  String get expressForService => 'Express for this service';

  @override
  String get expressOffHint => 'Turn on express in Shop details first.';

  @override
  String get priceChangeNote => 'A new price applies to new orders. Orders already placed keep their price.';

  @override
  String get serviceAdded => 'Added to your price list';

  @override
  String get serviceSaved => 'Service saved';

  @override
  String get hideService => 'Hide from customers';

  @override
  String get showService => 'Show to customers again';

  @override
  String get serviceHiddenToast => 'Hidden from customers';

  @override
  String get serviceShownToast => 'Shown to customers again';

  @override
  String get hideNote => 'Hidden services stay in past orders. You can show them again any time.';

  @override
  String get noPricePermission => 'The owner hasn’t allowed you to change prices.';

  @override
  String get priceListLoadError => 'Couldn’t load your price list.';

  @override
  String get capacityDaysTitle => 'One-day changes';

  @override
  String get capacityDaysBody =>
      'Take more or fewer on one day, like a festival rush or a day you can’t take this work.';

  @override
  String get addCapacityDay => 'Change one day';

  @override
  String takingOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Taking $count',
      one: 'Taking 1',
      zero: 'Not taking any',
    );
    return '$_temp0';
  }

  @override
  String get fieldDayCapacity => 'How many on that day';

  @override
  String get dayCapacityHelper => '0 means not taking this work that day';

  @override
  String get pickDay => 'Choose the day';

  @override
  String capacityDaySaved(String date) {
    return 'Saved for $date';
  }

  @override
  String removeChangeFor(String date) {
    return 'Remove the change for $date';
  }

  @override
  String get fieldItemName => 'Item name';

  @override
  String get itemNameError => 'Enter the item’s name.';

  @override
  String get soldBy => 'Sold by';

  @override
  String get unitMetre => 'Metre';

  @override
  String get unitPiece => 'Piece';

  @override
  String get unitSet => 'Set';

  @override
  String get stockLabel => 'Stock';

  @override
  String get stockIn => 'In stock';

  @override
  String get itemSaved => 'Stock item saved';
}
