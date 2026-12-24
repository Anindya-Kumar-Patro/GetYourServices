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
  String get brandTagline => 'Making life easier.';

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
      'Your phone gave only an approximate location. Turn on Precise location for Dwaartak, step near the shop door and try again.';

  @override
  String get shopSpotDenied => 'Location is off for Dwaartak. Allow it in Settings, or set the location later.';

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

  @override
  String get photosTitle => 'Shop photos';

  @override
  String get photosBody =>
      'Customers choose a shop by its photos. Add the shop front, the inside, and at least 5 photos of your work.';

  @override
  String workPhotosProgress(int count, int need) {
    return '$count of $need needed';
  }

  @override
  String workPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count photos', one: '1 photo');
    return '$_temp0';
  }

  @override
  String get addPhotos => 'Add photos';

  @override
  String get replacePhoto => 'Replace photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get chooseFile => 'Choose a photo or PDF';

  @override
  String get uploading => 'Uploading…';

  @override
  String photosAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count photos added', one: 'Photo added');
    return '$_temp0';
  }

  @override
  String get uploadFailed => 'Couldn’t upload. Check your connection and try again.';

  @override
  String fileTooBig(int mb) {
    return 'This file is over $mb MB. Choose a smaller one.';
  }

  @override
  String get fileWrongType => 'Choose a photo (JPG, PNG) or a PDF.';

  @override
  String workPhotoLabel(int n) {
    return 'Work photo $n';
  }

  @override
  String get moveEarlier => 'Move earlier';

  @override
  String get moveLater => 'Move later';

  @override
  String get photoGarment => 'What’s in this photo (optional)';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get removePhotoTitle => 'Remove this photo?';

  @override
  String get removePhotoBody => 'Customers won’t see it any more.';

  @override
  String get photoRemoved => 'Photo removed';

  @override
  String workPhotoLimit(int max) {
    return 'You can have up to $max work photos.';
  }

  @override
  String get documentsTitle => 'Documents';

  @override
  String get documentsBody => 'We check these before your shop goes live. Only you and the Dwaartak team can see them.';

  @override
  String get idProofHelp => 'Masked Aadhaar (shows only the last 4 digits), PAN, voter ID or driving licence';

  @override
  String get shopProofHelp =>
      'Trade licence, Udyam or GST certificate, rent agreement, or an electricity bill for the shop';

  @override
  String get docNotUploaded => 'Not uploaded';

  @override
  String get docPending => 'Being checked';

  @override
  String get docApproved => 'Approved';

  @override
  String get docRejected => 'Sent back';

  @override
  String docUploadedOn(String date) {
    return 'Uploaded $date';
  }

  @override
  String get uploadAction => 'Upload';

  @override
  String get uploadAgain => 'Upload again';

  @override
  String get docUploaded => 'Document uploaded';

  @override
  String get agreementIntro => 'Please read this before sending your shop for approval.';

  @override
  String agreementP1(String fee) {
    return 'Monthly fee: $fee a month, starting the month after your shop goes live (that first month is free). There is no commission on your orders, and walk-in orders you record yourself cost nothing extra.';
  }

  @override
  String get agreementP2 =>
      'Your prices: customers book against the prices and ready dates you show. Change them any time; orders already placed keep their price.';

  @override
  String get agreementP3 =>
      'Replying: answer new requests within the reply time shown in the app, or they expire and the customer is shown other shops.';

  @override
  String get agreementP4 =>
      'Customer details: use a customer’s phone number and measurements only for their order. Don’t share them or keep them for anything else.';

  @override
  String get agreementP5 => 'Photos: show only your own shop and your own work.';

  @override
  String get agreementP6 =>
      'Complaints: Dwaartak may pause a shop after serious or repeated complaints, and will tell you why.';

  @override
  String get agreementP7 =>
      'Leaving: you can stop using Dwaartak at any time. Orders you have already accepted must be finished, or cancelled with the customer.';

  @override
  String get agreementP8 => 'Changes: if the fee changes, you’ll be asked to accept again before it applies to you.';

  @override
  String agreementDraftNote(String version) {
    return 'Draft $version. A lawyer will review it before Dwaartak launches, and you’ll be asked to accept the final version.';
  }

  @override
  String get agreeCheck => 'I have read this and I agree';

  @override
  String get agreeFirst => 'Tick the box to agree first.';

  @override
  String get acceptAction => 'Accept';

  @override
  String agreementAcceptedOn(String version, String date) {
    return 'You accepted version $version on $date.';
  }

  @override
  String get agreementDone => 'Agreement accepted';

  @override
  String get agreementToAccept => 'To accept';

  @override
  String get agreementLoadError => 'Couldn’t load the agreement.';

  @override
  String get sendForApproval => 'Send for approval';

  @override
  String get submitTitle => 'Send your shop for approval?';

  @override
  String get submitBody => 'We’ll check your details, photos and documents and show the result here.';

  @override
  String get submitted => 'Sent for approval';

  @override
  String get submitFailed => 'Couldn’t send. Check your connection and try again.';

  @override
  String get submitNotReady => 'Finish every item marked To do to send your shop for approval.';

  @override
  String get ownerSubmits => 'Only the owner can send the shop for approval.';

  @override
  String get ownerOnlyDocuments => 'Only the owner can see and upload documents.';

  @override
  String get photosLoadError => 'Couldn’t load your photos.';

  @override
  String get documentsLoadError => 'Couldn’t load your documents.';

  @override
  String get shopCodeSignInLink => 'Shop phone? Sign in with shop code';

  @override
  String get shopCodeSignInTitle => 'Sign in with shop code';

  @override
  String get shopCodeSignInBody =>
      'For staff who have set a password. First time? Sign in with your mobile and set a password in Profile.';

  @override
  String get fieldShopCode => 'Shop code';

  @override
  String get fieldEmployeeId => 'EMP ID';

  @override
  String get employeeIdHint => 'EMP-02';

  @override
  String get fieldPassword => 'Password';

  @override
  String get signInAction => 'Sign in';

  @override
  String get staffLoginWrong => 'Shop code, EMP ID or password is wrong.';

  @override
  String get staffLoginLimited => 'Too many tries. Wait 15 minutes, or sign in with your mobile.';

  @override
  String get forgotPasswordHint => 'Forgot your password? Sign in with your mobile and set a new one in Profile.';

  @override
  String get useMobileInstead => 'Sign in with mobile instead';

  @override
  String get staffTitle => 'Staff';

  @override
  String get staffBody =>
      'Everyone who works at the shop, with their EMP ID. Each one signs in to the shop app with their own mobile.';

  @override
  String staffSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count people', one: 'Only you');
    return '$_temp0';
  }

  @override
  String shopCodeLabel(String code) {
    return 'Shop code: $code';
  }

  @override
  String get shopCodeHelp =>
      'Staff who set a password can sign in on a shared shop phone with this code, their EMP ID and password.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get codeCopied => 'Code copied';

  @override
  String get addEmployee => 'Add employee';

  @override
  String get youLabel => 'You';

  @override
  String get noName => 'No name yet';

  @override
  String get memberActive => 'Active';

  @override
  String get memberPaused => 'Paused';

  @override
  String get memberRemoved => 'Removed';

  @override
  String idOnFile(String last4) {
    return 'Aadhaar ••••$last4';
  }

  @override
  String get noIdYet => 'No ID yet';

  @override
  String get passwordSet => 'Password set';

  @override
  String get invitesTitle => 'Invites not used yet';

  @override
  String inviteLine(String role, String last4, String date) {
    return '$role · mobile ending $last4 · until $date';
  }

  @override
  String get cancelInvite => 'Cancel invite';

  @override
  String get inviteCancelled => 'Invite cancelled';

  @override
  String get staffLoadError => 'Couldn’t load your staff.';

  @override
  String get addEmployeeBody =>
      'They’ll sign in with their own mobile and this invite code. You can change what they can do later.';

  @override
  String get fieldEmployeeName => 'Their name';

  @override
  String get employeeNameError => 'Enter their name.';

  @override
  String get fieldEmployeeMobile => 'Their mobile number';

  @override
  String get employeeMobileHelper => 'They must sign in with this number to join';

  @override
  String get mobileError => 'Enter a 10-digit mobile number.';

  @override
  String get roleLabel => 'Role';

  @override
  String get managerHelp => 'Runs the shop day to day: requests, orders, hours';

  @override
  String get staffHelp => 'Takes requests and updates orders';

  @override
  String get allowLabel => 'They may also';

  @override
  String get allowEditPrices => 'Change prices';

  @override
  String get allowSendQuotes => 'Send quotes to customers';

  @override
  String get allowSeePhone => 'See customers’ phone numbers';

  @override
  String get createInvite => 'Create invite';

  @override
  String get alreadyWorksHere => 'This number already works at your shop.';

  @override
  String get inviteFailed => 'Couldn’t create the invite. Check your connection and try again.';

  @override
  String inviteReadyTitle(String name) {
    return 'Invite for $name';
  }

  @override
  String get inviteReadyBody =>
      'Ask them to open Dwaartak, sign in with their mobile, go to Profile → Register your shop → “I work at a shop” and enter this code within 48 hours. It works once, only for their number.';

  @override
  String get sendOnWhatsApp => 'Send on WhatsApp';

  @override
  String inviteMessage(String shop, String code) {
    return '$shop added you on Dwaartak. Sign in with this mobile, go to Profile → Register your shop → “I work at a shop” and enter code $code. It works for 48 hours.';
  }

  @override
  String get editEmployee => 'Edit employee';

  @override
  String get pauseEmployee => 'Pause';

  @override
  String get pauseHelp => 'Paused people can’t open the shop app until you resume them.';

  @override
  String get resumeEmployee => 'Resume';

  @override
  String get removeEmployee => 'Remove from shop';

  @override
  String removeEmployeeTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeEmployeeBody =>
      'They can’t use the shop app any more. Their EMP ID stays in your records; their ID copy is deleted after 90 days.';

  @override
  String employeePausedToast(String name) {
    return '$name paused';
  }

  @override
  String employeeResumedToast(String name) {
    return '$name can use the shop app again';
  }

  @override
  String employeeRemovedToast(String name) {
    return '$name removed';
  }

  @override
  String get employeeSaved => 'Saved';

  @override
  String get removedNote => 'Removed. Their EMP ID stays in your records.';

  @override
  String get bringBack => 'Bring back';

  @override
  String get idTitle => 'ID (masked Aadhaar)';

  @override
  String get idBody =>
      'Upload a masked Aadhaar: it shows only the last 4 digits. Download it from the UIDAI website or the mAadhaar app. Only the owner and the Dwaartak team can see it.';

  @override
  String get fieldLast4 => 'Last 4 digits of the Aadhaar number';

  @override
  String get last4Error => 'Enter exactly 4 digits.';

  @override
  String get idConsentSelf => 'I agree to share my masked Aadhaar with the shop owner and Dwaartak';

  @override
  String idConsentOwner(String name) {
    return '$name agreed to share their masked Aadhaar';
  }

  @override
  String get idConsentError => 'Tick the box first.';

  @override
  String get chooseIdFile => 'Choose the file and save';

  @override
  String get idSaved => 'ID saved';

  @override
  String get idRemoved => 'ID removed';

  @override
  String get removeId => 'Remove ID';

  @override
  String get replaceId => 'Replace ID';

  @override
  String idUploadedLine(String last4, String date) {
    return 'Aadhaar ••••$last4 · uploaded $date';
  }

  @override
  String myShopCodeLine(String code, String emp) {
    return 'Shop code $code · $emp';
  }

  @override
  String get passwordTitle => 'Password for the shop phone';

  @override
  String get passwordRowSub => 'Set or change it, to sign in with the shop code';

  @override
  String get passwordBody =>
      'With a password you can sign in on a shared shop phone with the shop code and your EMP ID, without a WhatsApp code.';

  @override
  String get fieldNewPassword => 'New password';

  @override
  String get passwordHelper => 'At least 8 characters. Don’t use your mobile number or name.';

  @override
  String get fieldRepeatPassword => 'Type it again';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get passwordMismatch => 'The two passwords don’t match.';

  @override
  String get passwordWeak => 'Choose a stronger password.';

  @override
  String get passwordSaved => 'Password saved';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get adminTitle => 'Dwaartak Admin';

  @override
  String get adminSignInBody => 'For the Dwaartak team only.';

  @override
  String get fieldEmail => 'Email';

  @override
  String get adminLoginWrong => 'Email or password is wrong.';

  @override
  String get adminEnrolTitle => 'Add an authenticator app';

  @override
  String get adminEnrolBody =>
      'Admin access needs a second step. Scan this code with Google Authenticator, Microsoft Authenticator or a similar app, then type the 6-digit code it shows.';

  @override
  String adminSecretLabel(String secret) {
    return 'Can’t scan? Type this key: $secret';
  }

  @override
  String get adminCodeTitle => 'Enter your authenticator code';

  @override
  String get adminCodeBody => 'Open your authenticator app and type the 6-digit code for Dwaartak Admin.';

  @override
  String get fieldSixDigits => '6-digit code';

  @override
  String get adminCodeWrong => 'That code didn’t work. Codes change every 30 seconds; try the current one.';

  @override
  String get verifyAction => 'Verify';

  @override
  String get adminNotAdminTitle => 'This account isn’t an admin';

  @override
  String get adminNotAdminBody => 'Ask the Dwaartak owner to grant admin access, then sign in again.';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navShops => 'Shops';

  @override
  String get navCustomers => 'Customers';

  @override
  String get navShopPeople => 'Owners & workers';

  @override
  String get navComplaints => 'Complaints';

  @override
  String get navGst => 'GST & documents';

  @override
  String get navAudit => 'Audit log';

  @override
  String get dashWaiting => 'Shops waiting for approval';

  @override
  String get dashDocs => 'Documents to check';

  @override
  String get dashReports => 'Open complaints';

  @override
  String get dashReviewRequests => 'Live shops that changed name or address';

  @override
  String get dashLive => 'Live shops';

  @override
  String get dashDraft => 'Shops being set up';

  @override
  String get dashSuspended => 'Paused shops';

  @override
  String get dashCustomers => 'Customers';

  @override
  String get dashShopPeople => 'Owners and workers';

  @override
  String get dashNewPeople => 'New sign-ups this week';

  @override
  String get dashMoneyLater => 'Earnings, payments and refunds arrive with booking and payments (Section 5).';

  @override
  String get adminLoadError => 'Couldn’t load this. Check your connection and try again.';

  @override
  String get adminSearchShops => 'Shop name, shop code or owner’s number';

  @override
  String get adminSearchPeople => 'Name, number or EMP ID';

  @override
  String get allStatuses => 'All';

  @override
  String get adminNothingHere => 'Nothing here';

  @override
  String adminShopLine(String area, String code, String owner) {
    return '$area · $code · owner $owner';
  }

  @override
  String adminDocsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents to check',
      one: '1 document to check',
    );
    return '$_temp0';
  }

  @override
  String adminReportsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open complaints',
      one: '1 open complaint',
    );
    return '$_temp0';
  }

  @override
  String get approveShop => 'Approve: go live';

  @override
  String get rejectShop => 'Send back with a reason';

  @override
  String get startReview => 'Start review';

  @override
  String get pauseShop => 'Pause shop';

  @override
  String get reopenShop => 'Make live again';

  @override
  String get closeShop => 'Close shop for good';

  @override
  String get clearReview => 'Name and address checked';

  @override
  String get reasonTitle => 'Why?';

  @override
  String get reasonBody => 'Saved in the audit log. When you send a shop back or pause it, the shop sees this reason.';

  @override
  String get fieldReason => 'Reason';

  @override
  String get reasonError => 'Write a reason.';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get adminDone => 'Done';

  @override
  String adminRefused(String message) {
    return 'Not done: $message';
  }

  @override
  String get adminFailed => 'Couldn’t do that. Check your connection and try again.';

  @override
  String get sectionDetails => 'Details';

  @override
  String get sectionPhotos => 'Photos';

  @override
  String get sectionDocuments => 'Documents';

  @override
  String get sectionPrices => 'Price list';

  @override
  String get sectionStaffAdmin => 'Owner and staff';

  @override
  String get sectionMoney => 'Fee and agreement';

  @override
  String get sectionTaxIds => 'GST, Udyam and UPI';

  @override
  String get sectionComplaints => 'Complaints';

  @override
  String get noneYet => 'None yet';

  @override
  String get notSet => 'Not set';

  @override
  String get openDocument => 'Open';

  @override
  String get approveDocument => 'Approve';

  @override
  String get rejectDocument => 'Send back';

  @override
  String get docKindIdProof => 'ID proof';

  @override
  String get docKindShopProof => 'Shop proof';

  @override
  String get docKindOther => 'Other document';

  @override
  String agreementLine(String version, String date) {
    return 'Agreement $version accepted $date';
  }

  @override
  String get womenTailorsDeclared => 'Says women tailors work here';

  @override
  String get verifyWomenTailors => 'Verify women tailors';

  @override
  String get removeWomenBadge => 'Remove the badge';

  @override
  String get editAction => 'Edit';

  @override
  String get editShopTitle => 'Edit shop details';

  @override
  String get editTaxTitle => 'Edit GST, Udyam and UPI';

  @override
  String get fieldGst => 'GST number';

  @override
  String get fieldUdyam => 'Udyam number';

  @override
  String get fieldUpi => 'UPI ID';

  @override
  String get fieldDescription => 'About the shop';

  @override
  String get fieldPersonName => 'Name';

  @override
  String get editPersonTitle => 'Edit name';

  @override
  String memberLineAdmin(String code, String role, String status) {
    return '$code · $role · $status';
  }

  @override
  String get openId => 'Open ID';

  @override
  String idDeletesOn(String date) {
    return 'ID copy deleted on $date';
  }

  @override
  String ordersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '1 order',
      zero: 'No orders',
    );
    return '$_temp0';
  }

  @override
  String joinedOn(String date) {
    return 'Joined $date';
  }

  @override
  String get openShop => 'Open shop';

  @override
  String get reportReasonClosed => 'Closed or wrong address';

  @override
  String get reportReasonDetails => 'Wrong prices or details';

  @override
  String get reportReasonRude => 'Rude or unsafe';

  @override
  String get reportReasonFake => 'Fake shop or stolen photos';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get reportActioned => 'Action taken';

  @override
  String get reportDismissed => 'Dismiss';

  @override
  String get reportOpen => 'Open';

  @override
  String get showClosed => 'Show closed ones too';

  @override
  String get gstHeader => 'Shops with GST or Udyam numbers and documents to check.';

  @override
  String gstLine(String gst, String udyam) {
    return 'GST $gst · Udyam $udyam';
  }

  @override
  String auditBefore(String value) {
    return 'Before: $value';
  }

  @override
  String auditAfter(String value) {
    return 'After: $value';
  }

  @override
  String auditReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get signOutAction => 'Sign out';

  @override
  String get refreshAction => 'Refresh';

  @override
  String bannerDiscount(int pct) {
    return 'Book in the app, save $pct%';
  }

  @override
  String get bannerFreePickup => 'Free pickup when you book in the app';

  @override
  String get bannerNote => 'Prices include GST. You pay the shop directly.';

  @override
  String get bookNow => 'Book now';

  @override
  String get newRequestTitle => 'New request';

  @override
  String get whatNeedsDoing => 'What needs doing?';

  @override
  String get oneKindNote => 'One request is for one kind of work. Book other kinds separately.';

  @override
  String get addToRequest => 'Add';

  @override
  String removeFromRequest(String item) {
    return 'Remove $item';
  }

  @override
  String get approxWeight => 'Approximate weight';

  @override
  String get weighedAtShop => 'The shop weighs it when it gets your clothes. You pay for the actual weight.';

  @override
  String get handOverTitle => 'Drop off or pickup?';

  @override
  String get dropOffOption => 'I’ll take it to the shop';

  @override
  String get pickupOption => 'Pick it up from me';

  @override
  String get pickupFree => 'Free';

  @override
  String pickupFeeLabel(String fee) {
    return '$fee pickup fee';
  }

  @override
  String get pickupAddressLabel => 'Pickup address';

  @override
  String get pickupAddressHint => 'House, street, landmark';

  @override
  String get pickupAddressHelper => 'Only this shop sees it, and only for this order.';

  @override
  String get pickupAddressError => 'Enter the address (at least 5 letters).';

  @override
  String get whenDropOff => 'When will you drop it off?';

  @override
  String get whenPickup => 'When should the shop come?';

  @override
  String get chooseTimeError => 'Choose a time.';

  @override
  String get noOpenTimes => 'This shop has no open times in the next week.';

  @override
  String timeWindow(String from, String to) {
    return '$from – $to';
  }

  @override
  String get readyTitle => 'Ready by';

  @override
  String get readyEarliestNote => 'The earliest this shop can do it. You can choose a later date.';

  @override
  String readyLaterNote(String date) {
    return 'You chose a later date than the earliest ($date).';
  }

  @override
  String get readyPickItems => 'Add items and choose a time to see the date.';

  @override
  String get changeDate => 'Change date';

  @override
  String get notesLabel => 'Notes for the shop (optional)';

  @override
  String get notesHint => 'Stains to look at, starch, how to fold…';

  @override
  String get estimateTitle => 'Estimate';

  @override
  String get billTitle => 'What to pay';

  @override
  String get billItems => 'Items';

  @override
  String billDiscount(int pct) {
    return 'App discount ($pct%)';
  }

  @override
  String get billPickup => 'Pickup';

  @override
  String get billTotal => 'To pay the shop';

  @override
  String get billSetByShop => 'Set by the shop';

  @override
  String get billNote =>
      'Prices include GST. The shop confirms the final amount when it gets your items. Pay the shop directly, in cash or by UPI.';

  @override
  String get sendRequest => 'Send request';

  @override
  String get addItemsError => 'Add at least one item.';

  @override
  String get fixToSend => 'Check the highlighted parts and send again.';

  @override
  String get bookShopUnavailable => 'This shop isn’t taking requests right now.';

  @override
  String get bookServiceUnavailable => 'Something you picked is no longer offered. Check the list and send again.';

  @override
  String get bookReadyMoved => 'The shop’s earliest date has changed. Check the new date and send again.';

  @override
  String get bookTimePassed => 'That time has passed. Choose another.';

  @override
  String get bookFullyBooked => 'This shop is fully booked. Try another shop.';

  @override
  String get bookNoPickup => 'This shop no longer picks up. Choose to take it to the shop.';

  @override
  String get bookFailed => 'Couldn’t send the request. Try again.';

  @override
  String get requestSent => 'Request sent';

  @override
  String waitingForShop(String shop) {
    return 'Waiting for $shop to reply';
  }

  @override
  String replyByTime(String time) {
    return 'They reply by $time.';
  }

  @override
  String get replyExpiryNote => 'If they don’t reply by then, the request closes and you can book another shop.';

  @override
  String shopAccepted(String shop) {
    return '$shop accepted';
  }

  @override
  String shopDeclined(String shop) {
    return '$shop can’t take this';
  }

  @override
  String declineReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get requestExpiredBody => 'The shop didn’t reply in time. Try another shop.';

  @override
  String orderCode(String code) {
    return 'Order $code';
  }

  @override
  String dropOffAt(String when) {
    return 'Drop off: $when';
  }

  @override
  String pickupAt(String when) {
    return 'Pickup: $when';
  }

  @override
  String get orderItemsTitle => 'Items';

  @override
  String itemCount(String name, String count) {
    return '$name × $count';
  }

  @override
  String itemAboutKg(String name, String kg) {
    return '$name · about $kg kg';
  }

  @override
  String moreItems(String first, int count) {
    return '$first + $count more';
  }

  @override
  String get ordersActive => 'Active';

  @override
  String get ordersPast => 'Past';

  @override
  String get ordersLoadError => 'Couldn’t load your orders';

  @override
  String get orderLoadError => 'Couldn’t load this order';

  @override
  String get orderNotFound => 'This order isn’t available.';

  @override
  String bookedOn(String date) {
    return 'Booked $date';
  }

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusExpired => 'No reply';

  @override
  String get statusReceived => 'With the shop';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusCollected => 'Collected';

  @override
  String get statusNoShow => 'Not dropped off';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusProblem => 'Problem reported';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get statusUpdated => 'Updated';

  @override
  String get expressOption => 'Express';

  @override
  String expressDetail(int pct) {
    return 'Ready sooner, $pct% extra';
  }

  @override
  String get expressNote => 'Choose an earlier date. The shop confirms it when it accepts.';

  @override
  String billExpress(int pct) {
    return 'Express (+$pct%)';
  }

  @override
  String get bookNoExpress => 'Express isn’t available for these items any more. Turn it off and send again.';

  @override
  String get savedAddresses => 'Saved addresses';

  @override
  String get addressHome => 'Home';

  @override
  String get addressOffice => 'Office';

  @override
  String get addressOther => 'Other';

  @override
  String get addressNameLabel => 'Name this place';

  @override
  String get addressNameHint => 'Mum’s place, hostel…';

  @override
  String get addressNameError => 'Give it a name, or choose Home or Office.';

  @override
  String get addAddress => 'Add address';

  @override
  String get editAddress => 'Edit address';

  @override
  String get saveAddress => 'Save address';

  @override
  String get addressSaved => 'Address saved';

  @override
  String get addressDeleted => 'Address deleted';

  @override
  String get addressSaveFailed => 'Couldn’t save the address. Try again.';

  @override
  String get addressDeleteFailed => 'Couldn’t delete the address. Try again.';

  @override
  String get addressLimit => 'You can save up to 10 addresses. Delete one first.';

  @override
  String get deleteAddressTitle => 'Delete this address?';

  @override
  String get deleteAddressBody => 'Orders you already booked keep their address.';

  @override
  String get deleteAddressAction => 'Delete';

  @override
  String deleteAddressNamed(String name) {
    return 'Delete $name';
  }

  @override
  String editAddressNamed(String name) {
    return 'Edit $name';
  }

  @override
  String get noAddressesTitle => 'No saved addresses';

  @override
  String get noAddressesBody => 'Save your home or office to book pickups faster.';

  @override
  String get addressesPrivacy => 'Only you see these. A shop sees an address only on an order you book with pickup.';

  @override
  String get addressesLoadError => 'Couldn’t load your addresses';

  @override
  String get saveThisAddress => 'Save this address for next time';

  @override
  String get newAddress => 'New address';

  @override
  String get cancelWhyTitle => 'Why are you cancelling?';

  @override
  String get cancelFreeNote => 'Free to cancel until the shop has your items. The shop sees your reason.';

  @override
  String get cancelChangedMind => 'I changed my mind';

  @override
  String get cancelBookedElsewhere => 'I booked another shop';

  @override
  String get cancelWrongDetails => 'I picked the wrong items';

  @override
  String get cancelTimeDoesNotSuit => 'The time doesn’t suit me';

  @override
  String get cancelOther => 'Something else';

  @override
  String get cancelOtherHint => 'Tell the shop why';

  @override
  String get cancelReasonError => 'Choose a reason, or write one.';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get requestCancelled => 'Request cancelled';

  @override
  String get cancelFailed => 'Couldn’t cancel. Try again.';

  @override
  String get appDiscountLabel => 'App booking discount';

  @override
  String get appDiscountHelper =>
      'Off orders booked in the Dwaartak app, 0–30%. Customers see it on your shop page. Your prices include GST.';

  @override
  String get appDiscountError => 'Enter 0 to 30.';

  @override
  String get newRequestsTitle => 'New requests';

  @override
  String replyWithinMinutes(int minutes) {
    return 'Reply within $minutes min';
  }

  @override
  String replyByWhen(String time) {
    return 'Reply by $time';
  }

  @override
  String get replyClosingNow => 'Closing now';

  @override
  String get acceptRequest => 'Accept';

  @override
  String get declineRequest => 'Decline';

  @override
  String get requestAcceptedToast => 'Request accepted. The customer has been told.';

  @override
  String get requestDeclinedToast => 'Request declined. The customer has been told.';

  @override
  String get requestActionFailed => 'Couldn’t save your answer. Try again.';

  @override
  String get requestGone => 'This request was already answered, or it has closed.';

  @override
  String get declineWhyTitle => 'Why can’t you take it?';

  @override
  String get declineNote => 'The customer sees your reason.';

  @override
  String get declineTooBusy => 'Too busy right now';

  @override
  String get declineNotOffered => 'We don’t do this work';

  @override
  String get declineOutsideArea => 'Too far for pickup';

  @override
  String get declineTimeUnavailable => 'That time doesn’t work';

  @override
  String get declineOtherHint => 'Tell the customer why';

  @override
  String customerNamed(String name) {
    return 'Customer: $name';
  }

  @override
  String get customerNotesTitle => 'Notes from the customer';

  @override
  String get findAnotherShop => 'Find another shop';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String notificationsUnread(int count) {
    return 'Notifications, $count unread';
  }

  @override
  String get notificationsEmptyTitle => 'No notifications yet';

  @override
  String get notificationsEmptyBody => 'Updates about your orders show up here.';

  @override
  String get notificationsLoadError => 'Couldn’t load notifications';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String notifNewRequest(String code) {
    return 'New request $code';
  }

  @override
  String notifRequestAccepted(String shop) {
    return '$shop accepted your request';
  }

  @override
  String notifRequestDeclined(String shop) {
    return '$shop can’t take your request';
  }

  @override
  String notifRequestExpired(String shop) {
    return 'No reply from $shop';
  }

  @override
  String notifRequestMissed(String code) {
    return 'Request $code closed without a reply';
  }

  @override
  String notifRequestCancelled(String code) {
    return 'The customer cancelled request $code';
  }

  @override
  String notifOrderCancelledByShop(String shop, String code) {
    return '$shop cancelled order $code';
  }

  @override
  String notifItemsReceived(String shop) {
    return '$shop has your items';
  }

  @override
  String notifOrderReady(String code) {
    return 'Order $code is ready';
  }

  @override
  String notifChatMessage(String name) {
    return 'New message from $name';
  }

  @override
  String get notifOther => 'You have an update';

  @override
  String get askTheShop => 'Ask the shop';

  @override
  String get chatWithShop => 'Chat with the shop';

  @override
  String get chatWithCustomer => 'Chat with the customer';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmptyTitle => 'No chats yet';

  @override
  String get chatsEmptyBodyCustomer => 'Ask a shop a question from its page, or chat about an order.';

  @override
  String get chatsEmptyBodyShop => 'Customers’ questions and order chats show up here.';

  @override
  String get chatsLoadError => 'Couldn’t load chats';

  @override
  String get chatLoadError => 'Couldn’t open this chat';

  @override
  String chatAboutOrder(String code) {
    return 'Order $code';
  }

  @override
  String get chatQuestion => 'Question before booking';

  @override
  String get chatPhotoPreview => 'Photo';

  @override
  String chatYouPrefix(String text) {
    return 'You: $text';
  }

  @override
  String get chatUnread => 'New';

  @override
  String get chatHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAddPhoto => 'Add a photo';

  @override
  String get chatTakePhoto => 'Take a photo';

  @override
  String get chatChoosePhoto => 'Choose from gallery';

  @override
  String get chatSendFailed => 'Couldn’t send. Try again.';

  @override
  String get chatTooFast => 'You’re sending too fast. Wait a minute.';

  @override
  String get chatClosed => 'This chat closed 7 days after the order ended.';

  @override
  String get chatBlockedByMe => 'You blocked this chat. Nobody can send messages.';

  @override
  String get chatBlockedByOther => 'This chat is blocked. You can’t send messages.';

  @override
  String get chatBlock => 'Block this chat';

  @override
  String get chatUnblock => 'Unblock';

  @override
  String get chatBlockTitle => 'Block this chat?';

  @override
  String get chatBlockBody => 'Neither of you can send messages until you unblock it. Orders are not affected.';

  @override
  String get chatMenu => 'Chat options';

  @override
  String get chatReport => 'Report message';

  @override
  String get chatReportTitle => 'What’s wrong with this message?';

  @override
  String get chatReportNote => 'Dwaartak reads this chat to check. The other side isn’t told who reported.';

  @override
  String get chatReportAbusive => 'Rude or abusive';

  @override
  String get chatReportSpam => 'Spam or advertising';

  @override
  String get chatReportUnsafe => 'Makes me feel unsafe';

  @override
  String get chatReportOther => 'Something else';

  @override
  String get chatReportNoteHint => 'Tell us what happened';

  @override
  String get chatReportNoteError => 'Tell us what happened (2 letters at least).';

  @override
  String get chatReportSend => 'Send report';

  @override
  String get chatReported => 'Thanks. We’ll look into it.';

  @override
  String get chatReportedAlready => 'You’ve already reported this message.';

  @override
  String get chatReportFailed => 'Couldn’t send the report. Try again.';

  @override
  String chatStaffCode(String code) {
    return '$code';
  }

  @override
  String get chatPhotoUnavailable => 'Photo not available';

  @override
  String get chatPrivacy => 'Phone numbers stay hidden. Keep chats about the work.';

  @override
  String chatsUnread(int count) {
    return 'Chats, $count unread';
  }

  @override
  String get chatOpenFailed => 'Couldn’t open the chat. Try again.';

  @override
  String get toReceiveTitle => 'Waiting for items';

  @override
  String get inProgressTitle => 'In progress';

  @override
  String get readyToCollectTitle => 'Ready to collect';

  @override
  String get receiveItems => 'Receive items';

  @override
  String get receiveIntro => 'Count or weigh what came in. The bill uses these numbers.';

  @override
  String get actualWeight => 'Weight';

  @override
  String get piecesLabel => 'Pieces';

  @override
  String get tagNoLabel => 'Tag number';

  @override
  String get priceEachLabel => 'Price each';

  @override
  String get priceMissing => 'Enter a price for every item.';

  @override
  String estimateWas(String amount) {
    return 'Estimate $amount';
  }

  @override
  String get finalAmountLabel => 'Final amount';

  @override
  String get overEstimateWarning =>
      'This is more than 15% above the estimate. The customer approves it in the app before you start.';

  @override
  String get overReasonLabel => 'Why is it higher? (the customer reads this)';

  @override
  String get overReasonHint => 'Heavier than expected, extra pieces…';

  @override
  String get reasonRequiredError => 'Write a reason (2 letters at least).';

  @override
  String get itemPhotos => 'Photos of the items';

  @override
  String get damagePhoto => 'Photo of damage';

  @override
  String get photosNote => 'Photos protect you and the customer: take them before you start.';

  @override
  String photosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count photos', one: '1 photo');
    return '$_temp0';
  }

  @override
  String get photoAddFailed => 'Couldn’t add the photo. Try again.';

  @override
  String get saveAndReceive => 'Save and receive';

  @override
  String get receivedToast => 'Items received. The customer has been told.';

  @override
  String get approvalSentToast => 'Sent to the customer to approve.';

  @override
  String awaitingApproval(String amount) {
    return 'Waiting for the customer to approve $amount';
  }

  @override
  String get startWork => 'Start work';

  @override
  String get markReady => 'Mark ready';

  @override
  String get startedToast => 'Marked in progress.';

  @override
  String get readyToast => 'Marked ready. The customer has been told.';

  @override
  String get changeReadyDate => 'Change ready date';

  @override
  String get newReadyDateTitle => 'New ready date';

  @override
  String get reviseReasonLabel => 'Reason (the customer sees it)';

  @override
  String get reviseReasonHint => 'More work than expected, machine repair…';

  @override
  String get reviseNote => 'Changing the date counts against your on-time score.';

  @override
  String get saveNewDate => 'Save new date';

  @override
  String get revisedToast => 'Ready date changed. The customer has been told.';

  @override
  String get undoLastChange => 'Undo last change';

  @override
  String get undoTitle => 'Undo the last change?';

  @override
  String undoBody(String status) {
    return 'The order goes back to “$status”. Staff changes can be undone for 30 minutes.';
  }

  @override
  String get undoReasonLabel => 'Why?';

  @override
  String get undoneToast => 'Change undone.';

  @override
  String get historyTitle => 'History';

  @override
  String get eventCreated => 'Request sent';

  @override
  String eventDateRevised(String note) {
    return 'Ready date changed: $note';
  }

  @override
  String get eventAmount => 'Final amount set';

  @override
  String eventRevert(String note) {
    return 'Change undone: $note';
  }

  @override
  String eventBy(String what, String who) {
    return '$what · $who';
  }

  @override
  String tagShort(String tag) {
    return 'Tag $tag';
  }

  @override
  String get approveAmountTitle => 'Approve the final amount';

  @override
  String approveAmountBody(String finalAmount, String estimate) {
    return 'The shop’s final amount is $finalAmount. The estimate was $estimate.';
  }

  @override
  String approveReason(String reason) {
    return 'Shop’s reason: $reason';
  }

  @override
  String get approveAmountNote => 'The shop starts once you approve. If you don’t agree, you can cancel for free.';

  @override
  String approveAction(String amount) {
    return 'Approve $amount';
  }

  @override
  String get approvedToast => 'Approved. The shop can start.';

  @override
  String get approveFailed => 'Couldn’t approve. Try again.';

  @override
  String notifApproveAmount(String code) {
    return 'Approve the final amount for $code';
  }

  @override
  String notifAmountApproved(String code) {
    return 'The customer approved the amount for $code';
  }

  @override
  String notifReadyDateRevised(String shop, String code) {
    return '$shop changed the ready date for $code';
  }

  @override
  String get progressTitle => 'Progress';

  @override
  String get orderPhotosTitle => 'Photos';

  @override
  String photoCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get photoOfItems => 'Photo of your items';

  @override
  String get photoOfDamage => 'Photo of damage the shop noted';

  @override
  String get damageNoted => 'The shop noted damage when it received your items. See the photos.';

  @override
  String readyMoved(String date, String reason) {
    return 'Moved to $date: $reason';
  }

  @override
  String get helpTitle => 'How can we help?';

  @override
  String get helpReport => 'Report a problem to Dwaartak';

  @override
  String get helpReportBody => 'Dwaartak support looks into it. The shop isn’t shown your report.';

  @override
  String get helpChatBody => 'Ask about the time, the items or the bill.';

  @override
  String get issueTitle => 'What went wrong?';

  @override
  String get issueLate => 'It’s late';

  @override
  String get issuePoorWork => 'Poor work or fit';

  @override
  String get issueDamaged => 'Something was damaged';

  @override
  String get issueOvercharged => 'I was charged too much';

  @override
  String get issueLostItem => 'Something is missing';

  @override
  String get issueNoShow => 'The shop didn’t come or was closed';

  @override
  String get issueOther => 'Something else';

  @override
  String get issueNoteLabel => 'Tell us more';

  @override
  String get issueNoteHint => 'What happened, and when?';

  @override
  String get issueAddPhoto => 'Add a photo';

  @override
  String get issuePhotosNote => 'Up to 3 photos.';

  @override
  String get issueSend => 'Send report';

  @override
  String get issueSent => 'Thanks. Dwaartak support will look into it.';

  @override
  String get issueAlreadyOpen => 'You already have an open report for this order.';

  @override
  String get issueFailed => 'Couldn’t send the report. Try again.';

  @override
  String get issueReasonError => 'Choose what went wrong.';

  @override
  String get yourReportTitle => 'Your report';

  @override
  String get issueOpen => 'Sent';

  @override
  String get issueInReview => 'Being looked at';

  @override
  String get issueResolved => 'Resolved';

  @override
  String issueAnswer(String answer) {
    return 'Dwaartak: $answer';
  }

  @override
  String get payDirectNote => 'The money goes straight to the shop, not through Dwaartak.';

  @override
  String get payByUpi => 'Pay the shop by UPI';

  @override
  String get upiIdLabel => 'Shop’s UPI ID';

  @override
  String get copyUpi => 'Copy UPI ID';

  @override
  String get upiCopied => 'UPI ID copied';

  @override
  String get upiNotSet => 'This shop hasn’t added a UPI ID. Pay in cash at the shop.';

  @override
  String get upiOpenFailed => 'No UPI app found. Copy the UPI ID and pay from your UPI app.';

  @override
  String get payAfterReceive => 'You pay once the shop has your items and confirms the amount.';

  @override
  String paidLine(String amount, String mode) {
    return 'Paid $amount · $mode';
  }

  @override
  String get modeCash => 'Cash';

  @override
  String get modeUpi => 'UPI';

  @override
  String get modeOther => 'Other';

  @override
  String get collectedTitle => 'Did you get everything?';

  @override
  String get collectedBody =>
      'Confirm, or tell us if something’s wrong. The order closes by itself 3 days after collection.';

  @override
  String get confirmCollected => 'Yes, I got everything';

  @override
  String get collectedProblem => 'Something’s wrong';

  @override
  String get confirmedToast => 'Thanks! The order is complete.';

  @override
  String get disputedBody => 'You reported a problem. Dwaartak is looking into it.';

  @override
  String get handOver => 'Hand over';

  @override
  String get handOverSheetTitle => 'Hand over the items';

  @override
  String get amountCollected => 'Amount collected';

  @override
  String get paidBy => 'Paid by';

  @override
  String get handOverNote => 'The customer pays you directly. Dwaartak records the amount for your monthly statement.';

  @override
  String get handOverSave => 'Save and hand over';

  @override
  String get handedOverToast => 'Handed over. The customer can confirm in the app.';

  @override
  String get amountError => 'Enter the amount collected.';

  @override
  String amountDiffers(String bill) {
    return 'This is different from the bill ($bill).';
  }

  @override
  String get useCurrentLocation => 'Use my current location';

  @override
  String get locationAdded => 'Exact location added';

  @override
  String get removeLocation => 'Remove location';

  @override
  String get locationHelp =>
      'Stand at the address, then tap. The shop gets a Google Maps link to this spot. Still type the flat number and a landmark.';

  @override
  String get locationAllowExact => 'Allow location for Dwaartak to add your exact spot.';

  @override
  String get locationNeedPrecise => 'Turn on Precise location for Dwaartak to add your exact spot.';

  @override
  String get locationTryAgain => 'Couldn’t get your location. Try again near a window, or just type the address.';

  @override
  String get pickupSpot => 'Exact pickup spot';

  @override
  String get navReports => 'Reports';

  @override
  String get dashOrdersToday => 'Orders today';

  @override
  String get dashOrdersMonth => 'Orders this month';

  @override
  String get dashOrdersActive => 'Active orders';

  @override
  String get dashIssues => 'Order problems';

  @override
  String get dashChatReports => 'Reported chats';

  @override
  String get ordersSearchHint => 'Order code, shop, customer name or mobile';

  @override
  String get filterAll => 'All';

  @override
  String get filterActive => 'Active';

  @override
  String get filterDone => 'Done';

  @override
  String get filterProblem => 'Problem';

  @override
  String get tabShopComplaints => 'Shop complaints';

  @override
  String get tabOrderProblems => 'Order problems';

  @override
  String get tabReportedChats => 'Reported chats';

  @override
  String get openOrder => 'Open order';

  @override
  String get issueResolve => 'Resolve';

  @override
  String get issueResolveTitle => 'Answer the customer';

  @override
  String get issueResolveBody => 'The customer sees your answer. An order on hold is completed.';

  @override
  String get issueReview => 'Mark as being looked at';

  @override
  String get orderOnHold => 'On hold until resolved';

  @override
  String get reportedByCustomer => 'Reported by the customer';

  @override
  String get reportedByShop => 'Reported by the shop';

  @override
  String get showChat => 'Show the chat';

  @override
  String chatBetween(String shop, String customer) {
    return '$shop and $customer';
  }

  @override
  String fromShopCode(String code) {
    return 'Shop · $code';
  }

  @override
  String get fromCustomer => 'Customer';

  @override
  String discountLine(int pct) {
    return 'App discount: $pct%';
  }

  @override
  String get changeDiscount => 'Change discount';

  @override
  String get fieldDiscount => 'Discount (0–30 %)';

  @override
  String get colShop => 'Shop';

  @override
  String get totalLabel => 'Total';

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get switchToShop => 'Switch to shop mode';

  @override
  String switchToShopMany(int count) {
    return '$count shops';
  }

  @override
  String get switchToCustomer => 'Switch to customer mode';

  @override
  String get switchToCustomerSub => 'Book and track your own orders';

  @override
  String get registerYourShop => 'Register your shop';

  @override
  String get registerYourShopSub => 'Own or work at a shop? Get orders on Dwaartak.';

  @override
  String get backToCustomer => 'Back to customer mode';

  @override
  String get modeSwitchedShop => 'Shop mode';

  @override
  String get modeSwitchedCustomer => 'Customer mode';

  @override
  String modeUnread(int count) {
    return '$count new';
  }

  @override
  String get feeTitle => 'Monthly fee';

  @override
  String feeIntro(String fee) {
    return '$fee a month, with no commission on your orders. The month your shop goes live is free.';
  }

  @override
  String feeSummaryDue(String amount) {
    return '$amount due';
  }

  @override
  String get feeAllPaid => 'All paid';

  @override
  String get feeNotStarted => 'Starts the month after you go live';

  @override
  String get feeNone => 'Nothing to pay yet. Your fee starts the month after your shop goes live.';

  @override
  String get feeStatusDue => 'Due';

  @override
  String get feeStatusPaid => 'Paid';

  @override
  String get feeStatusWaived => 'Waived';

  @override
  String feePayUpi(String amount) {
    return 'Pay $amount by UPI';
  }

  @override
  String get feePayNote => 'Dwaartak marks it paid when the money arrives, usually within a day.';

  @override
  String get feeNoUpi => 'Dwaartak will tell you how to pay.';

  @override
  String get feeLoadError => 'Couldn’t load your monthly fee. Check your connection and try again.';

  @override
  String feeUpiNote(String shop, String month) {
    return 'Dwaartak fee $shop $month';
  }

  @override
  String get navFees => 'Monthly fees';

  @override
  String get feesNote =>
      '₹99 a month per shop, from the month after it goes live. Mark a month paid when the money arrives; nothing happens automatically when it’s unpaid.';

  @override
  String feesSummary(int paid, int due, int waived) {
    return '$paid paid · $due due · $waived waived';
  }

  @override
  String get feeMarkPaid => 'Mark paid';

  @override
  String get feeWaive => 'Waive';

  @override
  String get feeMarkDue => 'Mark due again';

  @override
  String get feeHowPaid => 'How was it paid?';

  @override
  String get feeMethodUpi => 'UPI';

  @override
  String get feeMethodCash => 'Cash';

  @override
  String get feeMethodOther => 'Other';

  @override
  String get feeReasonPaid => 'Write the UPI reference or who collected it.';

  @override
  String shopFeeLine(String status) {
    return 'Monthly fee: $status';
  }

  @override
  String get shopKindLabel => 'What kind of shop is it?';

  @override
  String get shopKindHairSalon => 'Hair salon';

  @override
  String get shopKindBeautyParlour => 'Beauty parlour';

  @override
  String get shopKindTailor => 'Tailor or laundry';

  @override
  String get shopKindError => 'Choose what kind of shop it is.';

  @override
  String get whoYouServe => 'Who do you serve?';

  @override
  String get serveError => 'Choose who you serve.';

  @override
  String get audienceUnisex => 'Unisex';

  @override
  String get audienceLabel => 'For';

  @override
  String get serviceTemplatesLabel => 'Common services';

  @override
  String get serviceTemplatesHelper => 'Tap one to fill in the name, time and who it’s for. You can change everything.';

  @override
  String get serviceDescriptionLabel => 'What’s included';

  @override
  String get serviceDescriptionHelper => 'Customers read this before they book. Optional.';

  @override
  String get durationLabel => 'How long it takes';

  @override
  String get durationHelper => 'Customers can only book a time when you’re open for the whole service.';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String hoursShort(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours hours', one: '1 hour');
    return '$_temp0';
  }

  @override
  String hoursMinutesShort(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String minutesLess(int minutes) {
    return '$minutes minutes less';
  }

  @override
  String minutesMore(int minutes) {
    return '$minutes minutes more';
  }

  @override
  String get seatFewer => 'One seat fewer';

  @override
  String get seatMore => 'One seat more';

  @override
  String get bookingSettingsTitle => 'Booking settings';

  @override
  String get bookingSettingsBody => 'How customers book a time with you.';

  @override
  String bookingSettingsSummary(int seats, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(seats, locale: localeName, other: '$seats seats', one: '1 seat');
    return '$_temp0 · every $minutes min';
  }

  @override
  String get seatsLabel => 'Seats';

  @override
  String get seatsHelper => 'How many customers you can serve at the same time.';

  @override
  String get slotStepLabel => 'Start times every';

  @override
  String get slotStepHelper => 'Customers can start a booking at these times, counted from opening.';

  @override
  String get slotStepOther => 'Other';

  @override
  String get slotPreviewLabel => 'Customers will see';

  @override
  String get slotPreviewNoHours => 'Set your opening hours to see the times.';

  @override
  String get bookingSettingsSaved => 'Booking settings saved.';

  @override
  String get adminShopKind => 'Kind of shop';

  @override
  String get adminAllKinds => 'All kinds';
}
