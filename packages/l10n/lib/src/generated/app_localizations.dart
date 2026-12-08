import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_or.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('hi'), Locale('or')];

  /// Bottom nav tab
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Bottom nav tab
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Bottom nav tab
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// Bottom nav tab
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Back button label for TalkBack
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Close button label
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Section action that opens the full list
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// Bell icon label
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// Badge: the shop's documents were checked
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// Primary action on a shop page: book a visit to the shop
  ///
  /// In en, this message translates to:
  /// **'Book visit'**
  String get bookVisit;

  /// Partner action: send the price quote to the customer
  ///
  /// In en, this message translates to:
  /// **'Send quote'**
  String get sendQuote;

  /// Destructive action on an order
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get cancelOrder;

  /// Dismisses the cancel-order dialog without cancelling
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get keepOrder;

  /// Partner: add a work photo
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// Icon button label: phone the shop
  ///
  /// In en, this message translates to:
  /// **'Call shop'**
  String get callShop;

  /// Icon button label: message the shop on WhatsApp
  ///
  /// In en, this message translates to:
  /// **'WhatsApp shop'**
  String get whatsappShop;

  /// Retry after an error
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Toast action that reverses the last change
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Secondary action on the order screen
  ///
  /// In en, this message translates to:
  /// **'Get help with this order'**
  String get getHelp;

  /// Prefix TalkBack reads before a status pill, e.g. 'Status: Ready'
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusWord;

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// Order status: request sent, shop has not replied
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get statusRequested;

  /// Order status: ready for pickup
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// Appended to a ready date the shop has changed: 'Ready by Tue, 9 Dec · revised'
  ///
  /// In en, this message translates to:
  /// **'revised'**
  String get revised;

  /// Payment is made in person at the shop
  ///
  /// In en, this message translates to:
  /// **'Pay at shop'**
  String get payAtShop;

  /// Area picker when no area is chosen
  ///
  /// In en, this message translates to:
  /// **'Choose your area'**
  String get chooseArea;

  /// Title of the area picker sheet
  ///
  /// In en, this message translates to:
  /// **'Your area'**
  String get areaSheetTitle;

  /// Search hint in the area picker
  ///
  /// In en, this message translates to:
  /// **'Search area or PIN'**
  String get areaSearch;

  /// Area search found nothing
  ///
  /// In en, this message translates to:
  /// **'No area matches. Try a nearby locality or PIN.'**
  String get areaNoResults;

  /// Name field label
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fieldName;

  /// Phone field label
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get fieldPhone;

  /// Phone validation error
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.'**
  String get fieldPhoneError;

  /// Wrong one-time code
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Check WhatsApp and try again.'**
  String get otpError;

  /// Orders tab, empty
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get emptyOrdersTitle;

  /// Orders tab, empty, explanation
  ///
  /// In en, this message translates to:
  /// **'Book a visit with a shop and your order will show here.'**
  String get emptyOrdersBody;

  /// Empty-state action
  ///
  /// In en, this message translates to:
  /// **'Find a shop'**
  String get findShop;

  /// Shop list failed to load
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load shops'**
  String get errorTitle;

  /// Generic load failure, reassures nothing was lost
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Your saved details are safe.'**
  String get errorBody;

  /// Offline banner
  ///
  /// In en, this message translates to:
  /// **'You’re offline. Showing saved details.'**
  String get offline;

  /// TalkBack label while shop skeletons show
  ///
  /// In en, this message translates to:
  /// **'Loading shops'**
  String get loadingShops;

  /// Settings row
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Settings row
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsHelp;

  /// Settings row
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// Quantity stepper minus button
  ///
  /// In en, this message translates to:
  /// **'Remove one'**
  String get removeOne;

  /// Quantity stepper plus button
  ///
  /// In en, this message translates to:
  /// **'Add one'**
  String get addOne;

  /// Photo viewer close button
  ///
  /// In en, this message translates to:
  /// **'Close photos'**
  String get closePhotos;

  /// Shop has not uploaded work photos
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get noPhotos;

  /// Inches, short
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get unitIn;

  /// Centimetres, short
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get unitCm;

  /// Kilograms, short
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kgUnit;

  /// Relative day
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Relative day
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// Promised ready date. {date} is already formatted: 'Fri, 12 Dec', 'Today'.
  ///
  /// In en, this message translates to:
  /// **'Ready by {date}'**
  String readyBy(String date);

  /// Starting price. {price} is formatted rupees: '₹450'.
  ///
  /// In en, this message translates to:
  /// **'from {price}'**
  String fromPrice(String price);

  /// Laundry rate per kilogram.
  ///
  /// In en, this message translates to:
  /// **'{price}/kg'**
  String perKg(String price);

  /// Order progress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOfTotal(int step, int total);

  /// TalkBack label for star rating.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5'**
  String ratedOutOf5(String rating);

  /// OTP field label. {phone} is masked: 98xxxxxx21.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we sent on WhatsApp to {phone}'**
  String otpSentTo(String phone);

  /// Last photo tile when more are hidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more photo} other{{count} more photos}}'**
  String morePhotos(int count);

  /// Ready date is today (instead of 'Ready by Today')
  ///
  /// In en, this message translates to:
  /// **'Ready today'**
  String get readyToday;

  /// Ready date is tomorrow
  ///
  /// In en, this message translates to:
  /// **'Ready tomorrow'**
  String get readyTomorrow;

  /// Language picker title (shown in all three languages at once)
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguage;

  /// Primary button that moves to the next step
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// Under the language picker
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Profile.'**
  String get changeLaterHint;

  /// Partner bottom nav tab: the shop's profile, prices and photos
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// Customer home before any shops are listed
  ///
  /// In en, this message translates to:
  /// **'Shops near you are on their way'**
  String get customerHomeTitle;

  /// Customer home empty-state body
  ///
  /// In en, this message translates to:
  /// **'We’re adding tailors, laundries and fabric shops in your area. Check back soon.'**
  String get customerHomeBody;

  /// Partner home with no customer requests
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get partnerHomeTitle;

  /// Partner home empty-state body
  ///
  /// In en, this message translates to:
  /// **'When a customer books a visit, it shows up here.'**
  String get partnerHomeBody;

  /// Placeholder for a tab built in a later section
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// Maintenance screen title
  ///
  /// In en, this message translates to:
  /// **'We’re doing some upkeep'**
  String get maintenanceTitle;

  /// Maintenance screen body
  ///
  /// In en, this message translates to:
  /// **'The app will be back shortly. Your orders and saved details are safe.'**
  String get maintenanceBody;

  /// Force-update screen title
  ///
  /// In en, this message translates to:
  /// **'Update needed'**
  String get updateTitle;

  /// Force-update screen body
  ///
  /// In en, this message translates to:
  /// **'This version is too old to use. Update from the Play Store to continue.'**
  String get updateBody;

  /// Opens the Play Store listing
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateAction;

  /// Sign-in screen title
  ///
  /// In en, this message translates to:
  /// **'Sign in with your mobile'**
  String get signInTitle;

  /// Sign-in screen explanation
  ///
  /// In en, this message translates to:
  /// **'We’ll send a 6-digit code on WhatsApp.'**
  String get signInBody;

  /// Hint inside the mobile number field
  ///
  /// In en, this message translates to:
  /// **'10-digit number'**
  String get phoneHint;

  /// Primary button on the sign-in screen
  ///
  /// In en, this message translates to:
  /// **'Send code on WhatsApp'**
  String get sendCodeWhatsApp;

  /// Small print under the sign-in button
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to Dwaartak’s Terms and Privacy Policy.'**
  String get termsNotice;

  /// Code screen title
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpTitle;

  /// Screen-reader label of the code boxes
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get otpSemantic;

  /// Countdown before a new code can be sent
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds} s'**
  String resendIn(int seconds);

  /// Button: send a new code
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// Toast after resending
  ///
  /// In en, this message translates to:
  /// **'New code sent on WhatsApp.'**
  String get codeResent;

  /// Go back and edit the mobile number
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// Button: check the code
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyCode;

  /// Rate limit error
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get tooManyTries;

  /// The WhatsApp sender is down
  ///
  /// In en, this message translates to:
  /// **'WhatsApp codes aren’t available right now. Please try again later.'**
  String get whatsappUnavailable;

  /// Generic error
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get somethingWrong;

  /// First-time profile setup title
  ///
  /// In en, this message translates to:
  /// **'Tell us about you'**
  String get setupTitle;

  /// Why we ask for a name
  ///
  /// In en, this message translates to:
  /// **'Shops see your name on your orders.'**
  String get setupBody;

  /// Name field is empty
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get nameError;

  /// No area chosen
  ///
  /// In en, this message translates to:
  /// **'Choose your area.'**
  String get areaError;

  /// Consent switch for WhatsApp messages
  ///
  /// In en, this message translates to:
  /// **'Send me order updates on WhatsApp'**
  String get whatsappConsent;

  /// Under the WhatsApp consent switch
  ///
  /// In en, this message translates to:
  /// **'You can turn this off any time in Profile.'**
  String get whatsappConsentHelper;

  /// Partner app: no shop yet
  ///
  /// In en, this message translates to:
  /// **'Join your shop'**
  String get joinShopTitle;

  /// How to join a shop
  ///
  /// In en, this message translates to:
  /// **'Ask the shop owner for your 8-character invite code. It works only with this mobile number.'**
  String get joinShopBody;

  /// Field label
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeLabel;

  /// Invite code rejected
  ///
  /// In en, this message translates to:
  /// **'That code isn’t valid for this number. Ask the owner for a new one.'**
  String get inviteCodeError;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Join shop'**
  String get joinShop;

  /// Shop registration is not built yet
  ///
  /// In en, this message translates to:
  /// **'Own a shop? Registering a new shop opens in the next update.'**
  String get registerShopSoon;

  /// Confirm dialog title
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get signOutConfirmTitle;

  /// Confirm dialog body
  ///
  /// In en, this message translates to:
  /// **'You’ll need a WhatsApp code to sign in again.'**
  String get signOutConfirmBody;

  /// Dismiss a dialog
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Profile row and dialog button
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// Confirm dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteConfirmTitle;

  /// Confirm dialog body
  ///
  /// In en, this message translates to:
  /// **'Your profile, family and measurements are deleted after 24 hours. You can cancel until then.'**
  String get deleteConfirmBody;

  /// Toast after asking to delete
  ///
  /// In en, this message translates to:
  /// **'Your account will be deleted in 24 hours.'**
  String get deleteScheduled;

  /// Deletion refused
  ///
  /// In en, this message translates to:
  /// **'You have orders in progress. Finish or cancel them first.'**
  String get deleteBlockedOrders;

  /// Deletion refused
  ///
  /// In en, this message translates to:
  /// **'You own a shop. Close it or transfer it first (contact support).'**
  String get deleteBlockedShop;

  /// Cancel a scheduled deletion
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get keepAccount;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Your account will not be deleted.'**
  String get deletionCancelled;

  /// Error state after sign-in
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your profile. Check your connection and try again.'**
  String get profileLoadError;

  /// The brand name. Lockup per language from the brand guide; do not translate freely.
  ///
  /// In en, this message translates to:
  /// **'Dwaartak'**
  String get brandName;

  /// Approved English tagline (brand guide). Shown on the splash.
  ///
  /// In en, this message translates to:
  /// **'Craft, Closer to You.'**
  String get brandTagline;

  /// Sign-in button (Google branding requires this wording)
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// Divider between WhatsApp and Google sign-in
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get signInOr;

  /// Google sign-in failed
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sign in with Google. Try again, or use your mobile number.'**
  String get googleSignInError;

  /// After Google sign-in: every account needs a verified mobile
  ///
  /// In en, this message translates to:
  /// **'Confirm your mobile'**
  String get confirmPhoneTitle;

  /// Why the mobile is needed
  ///
  /// In en, this message translates to:
  /// **'Shops send order updates to this number. We’ll send a 6-digit code on WhatsApp.'**
  String get confirmPhoneBody;

  /// The mobile belongs to an older account
  ///
  /// In en, this message translates to:
  /// **'This number already has a Dwaartak account'**
  String get phoneInUseTitle;

  /// Offer to link Google to the older account
  ///
  /// In en, this message translates to:
  /// **'Verify it with a WhatsApp code and we’ll add Google to that account. Your orders and measurements stay with it.'**
  String get phoneInUseBody;

  /// Button: link Google to the older account
  ///
  /// In en, this message translates to:
  /// **'Verify and add Google'**
  String get useExistingAccount;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Use a different number'**
  String get useDifferentNumber;

  /// Shown on the code screen while linking
  ///
  /// In en, this message translates to:
  /// **'After this code, Google is added to your account.'**
  String get linkGoogleNote;

  /// Toast after linking
  ///
  /// In en, this message translates to:
  /// **'Google added. Next time, sign in either way.'**
  String get googleLinked;

  /// Toast when linking failed
  ///
  /// In en, this message translates to:
  /// **'Signed in. Google couldn’t be added, so use your mobile next time.'**
  String get googleLinkFailed;

  /// Search bar on home
  ///
  /// In en, this message translates to:
  /// **'Search tailors, laundry, shoe care…'**
  String get homeSearchHint;

  /// 4th home tile: opens all categories
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreCategories;

  /// Sheet listing every category
  ///
  /// In en, this message translates to:
  /// **'All services'**
  String get allServicesTitle;

  /// Home section title
  ///
  /// In en, this message translates to:
  /// **'Shops near you'**
  String get shopsNearYou;

  /// Top row of the area sheet
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useMyLocation;

  /// While detecting location
  ///
  /// In en, this message translates to:
  /// **'Finding your area…'**
  String get findingArea;

  /// Permission permanently denied
  ///
  /// In en, this message translates to:
  /// **'Location is off for Dwaartak. Pick your area, or allow it in Settings.'**
  String get locationDenied;

  /// Device location off
  ///
  /// In en, this message translates to:
  /// **'Location is switched off on your phone.'**
  String get locationServiceOff;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// GPS fix not near any area
  ///
  /// In en, this message translates to:
  /// **'You seem to be outside Bhubaneswar. Pick an area to browse shops.'**
  String get outsideCity;

  /// No GPS fix
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find your location. Pick your area instead.'**
  String get locationUnavailable;

  /// Toast after detection
  ///
  /// In en, this message translates to:
  /// **'Showing shops near {area}'**
  String areaDetected(String area);

  /// Distance; km is already formatted
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String distanceKm(String km);

  /// Distance under 1 km
  ///
  /// In en, this message translates to:
  /// **'{m} m'**
  String distanceM(String m);

  /// Shop card second line
  ///
  /// In en, this message translates to:
  /// **'{area} · {distance}'**
  String areaAndDistance(String area, String distance);

  /// Shop card rating
  ///
  /// In en, this message translates to:
  /// **'{rating} ({count})'**
  String ratingWithCount(String rating, int count);

  /// Shop without ratings yet
  ///
  /// In en, this message translates to:
  /// **'New on Dwaartak'**
  String get newOnDwaartak;

  /// Shop card
  ///
  /// In en, this message translates to:
  /// **'{pct}% on time'**
  String onTimePct(int pct);

  /// Shop card reply rate
  ///
  /// In en, this message translates to:
  /// **'Replies to {pct}% · usually within {minutes} min'**
  String replyStats(int pct, int minutes);

  /// Reply rate without a typical time
  ///
  /// In en, this message translates to:
  /// **'Replies to {pct}%'**
  String replyRateOnly(int pct);

  /// Shop card
  ///
  /// In en, this message translates to:
  /// **'Closed now'**
  String get closedNow;

  /// Shop paused requests
  ///
  /// In en, this message translates to:
  /// **'Not taking requests'**
  String get notTakingRequests;

  /// Badge label
  ///
  /// In en, this message translates to:
  /// **'Women tailors · verified'**
  String get womenTailorsVerified;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'No shops here yet'**
  String get noShopsTitle;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'Try another area or service.'**
  String get noShopsBody;

  /// Search empty
  ///
  /// In en, this message translates to:
  /// **'No shops match “{query}”'**
  String noSearchResults(String query);

  /// Search empty hint
  ///
  /// In en, this message translates to:
  /// **'Try a shorter word, like “blouse” or “dry clean”.'**
  String get noSearchResultsBody;

  /// Error title
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load shops'**
  String get shopsLoadError;

  /// Error body
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get shopsLoadErrorBody;

  /// Icon button tooltip
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No area yet
  ///
  /// In en, this message translates to:
  /// **'Choose your area to see shops near you.'**
  String get chooseAreaToBrowse;

  /// Sheet title
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortTitle;

  /// Results chip showing the current sort
  ///
  /// In en, this message translates to:
  /// **'Sort: {sort}'**
  String sortChip(String sort);

  /// Sort option: open, nearby, responsive shops first
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get sortRecommended;

  /// Sort option
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get sortNearest;

  /// Sort option
  ///
  /// In en, this message translates to:
  /// **'Highest rated'**
  String get sortRating;

  /// Sort option
  ///
  /// In en, this message translates to:
  /// **'Most on time'**
  String get sortOnTime;

  /// Sort option
  ///
  /// In en, this message translates to:
  /// **'Quickest to reply'**
  String get sortReply;

  /// Results chip and sheet title
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// Results chip when filters are on
  ///
  /// In en, this message translates to:
  /// **'Filters · {count}'**
  String filtersCount(int count);

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get filterOpenNow;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Women tailors (verified)'**
  String get filterWomenTailors;

  /// Filter: shop measures at your home
  ///
  /// In en, this message translates to:
  /// **'Home measurement'**
  String get filterHomeMeasurement;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Pickup & drop'**
  String get filterPickup;

  /// Filter: faster delivery for a surcharge
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get filterExpress;

  /// Filter group heading
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get filterRating;

  /// Rating filter: no minimum
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get ratingAny;

  /// Rating filter option, e.g. 4.0+
  ///
  /// In en, this message translates to:
  /// **'{rating}+'**
  String ratingAtLeast(String rating);

  /// Sheet action: apply filters
  ///
  /// In en, this message translates to:
  /// **'Show shops'**
  String get showShops;

  /// Clear every filter
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// Empty state title
  ///
  /// In en, this message translates to:
  /// **'No shops match these filters'**
  String get noFilterResults;

  /// Empty state body
  ///
  /// In en, this message translates to:
  /// **'Try turning a filter off.'**
  String get noFilterResultsBody;

  /// Shop status line
  ///
  /// In en, this message translates to:
  /// **'Open now · closes {time}'**
  String openUntil(String time);

  /// Shop status line
  ///
  /// In en, this message translates to:
  /// **'Closed · opens {day}, {time}'**
  String closedOpensAt(String day, String time);

  /// Shop status line
  ///
  /// In en, this message translates to:
  /// **'On leave until {date}'**
  String onLeaveUntil(String date);

  /// Button: open the shop in Google Maps
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get openInMaps;

  /// Toast when no app can handle a call/WhatsApp/maps link
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open that on this phone.'**
  String get couldNotOpen;

  /// Shop page section
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutShop;

  /// Shop page section: services at home, languages, who they make for
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get goodToKnow;

  /// Shop page section
  ///
  /// In en, this message translates to:
  /// **'Price list'**
  String get priceList;

  /// Shop page section
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get openingHours;

  /// Shop page section
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressTitle;

  /// Shop page section and screen title
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviewsTitle;

  /// Home measurement / pickup detail
  ///
  /// In en, this message translates to:
  /// **'{fee} · within {km} km'**
  String feeWithinKm(String fee, int km);

  /// Home measurement / pickup detail
  ///
  /// In en, this message translates to:
  /// **'Free · within {km} km'**
  String freeWithinKm(int km);

  /// Express detail
  ///
  /// In en, this message translates to:
  /// **'+{pct}% for a faster date'**
  String expressSurcharge(int pct);

  /// Who the shop serves, e.g. Women, Kids
  ///
  /// In en, this message translates to:
  /// **'Makes for'**
  String get makesFor;

  /// Serves
  ///
  /// In en, this message translates to:
  /// **'Women'**
  String get serveWomen;

  /// Serves
  ///
  /// In en, this message translates to:
  /// **'Men'**
  String get serveMen;

  /// Serves
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get serveKids;

  /// Languages the shop speaks
  ///
  /// In en, this message translates to:
  /// **'Speaks'**
  String get speaks;

  /// Price per metre
  ///
  /// In en, this message translates to:
  /// **'{price}/m'**
  String perMetre(String price);

  /// Price per piece
  ///
  /// In en, this message translates to:
  /// **'{price} each'**
  String perPiece(String price);

  /// Price per set
  ///
  /// In en, this message translates to:
  /// **'{price}/set'**
  String perSet(String price);

  /// Price decided by the shop after seeing the work
  ///
  /// In en, this message translates to:
  /// **'On quote'**
  String get priceOnQuote;

  /// Service turnaround
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Same day} =1{1 day} other{{days} days}}'**
  String turnaroundDays(int days);

  /// Service detail
  ///
  /// In en, this message translates to:
  /// **'Express available'**
  String get expressAvailable;

  /// Catalogue item
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get stockLow;

  /// Catalogue item
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get stockOut;

  /// Opening hours: closed that day
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedAllDay;

  /// Opening hours
  ///
  /// In en, this message translates to:
  /// **'{opens} – {closes}'**
  String hoursRange(String opens, String closes);

  /// Upcoming holiday
  ///
  /// In en, this message translates to:
  /// **'On leave {from} – {to}'**
  String leaveRange(String from, String to);

  /// Review count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String reviewCount(int count);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'See all {count} reviews'**
  String seeAllReviews(int count);

  /// Empty reviews
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// Empty reviews body
  ///
  /// In en, this message translates to:
  /// **'Reviews come from customers after a finished order.'**
  String get noReviewsBody;

  /// Review reply heading
  ///
  /// In en, this message translates to:
  /// **'Reply from the shop'**
  String get replyFromShop;

  /// Screen reader label for stars
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5'**
  String ratedOutOfFive(String rating);

  /// Screen reader label for a rating bar
  ///
  /// In en, this message translates to:
  /// **'{stars} stars: {count}'**
  String starsCount(int stars, int count);

  /// Link at the bottom of the shop page
  ///
  /// In en, this message translates to:
  /// **'Report this shop'**
  String get reportShop;

  /// Report sheet title
  ///
  /// In en, this message translates to:
  /// **'What’s wrong?'**
  String get reportTitle;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Closed or wrong address'**
  String get reportClosedOrMoved;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Wrong prices or details'**
  String get reportWrongDetails;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Rude or unsafe behaviour'**
  String get reportRudeOrUnsafe;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Fake shop or someone else’s photos'**
  String get reportFakeOrStolen;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportOther;

  /// Report note field
  ///
  /// In en, this message translates to:
  /// **'Tell us more (optional)'**
  String get reportNoteHint;

  /// Report note field when reason is Something else
  ///
  /// In en, this message translates to:
  /// **'Tell us what’s wrong'**
  String get reportNoteRequired;

  /// Report sheet footnote
  ///
  /// In en, this message translates to:
  /// **'Only the Dwaartak team sees this. The shop isn’t told who reported it.'**
  String get reportPrivacyNote;

  /// Report sheet action
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get sendReport;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Thanks. Our team will look into it.'**
  String get reportSent;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'You’ve already reported this shop. We’re looking into it.'**
  String get reportAlready;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send. Check your connection and try again.'**
  String get reportFailed;

  /// Shop page: not live
  ///
  /// In en, this message translates to:
  /// **'This shop isn’t available'**
  String get shopUnavailableTitle;

  /// Shop page: not live
  ///
  /// In en, this message translates to:
  /// **'It may have closed or paused. Try another shop nearby.'**
  String get shopUnavailableBody;

  /// Shop page error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this shop'**
  String get shopLoadError;

  /// Inline error under the reviews list
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load more reviews.'**
  String get moreReviewsError;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// Heart button: not saved yet; tapping saves the shop
  ///
  /// In en, this message translates to:
  /// **'Save shop'**
  String get saveShop;

  /// Heart button state: the shop is saved; tapping removes it
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get shopSaved;

  /// Profile row and screen title
  ///
  /// In en, this message translates to:
  /// **'Saved shops'**
  String get savedShops;

  /// Toast with Undo after removing a saved shop
  ///
  /// In en, this message translates to:
  /// **'Removed from saved shops'**
  String get removedFromSaved;

  /// Toast: saving failed and the heart was turned back off
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the shop. Check your connection and try again.'**
  String get saveFailed;

  /// Toast: removing failed and the shop stays saved
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove the shop. Try again.'**
  String get unsaveFailed;

  /// Empty state title
  ///
  /// In en, this message translates to:
  /// **'No saved shops yet'**
  String get noSavedShops;

  /// Empty state body
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a shop to keep it here for next time.'**
  String get noSavedShopsBody;

  /// Empty state button: back to Home
  ///
  /// In en, this message translates to:
  /// **'Find shops'**
  String get findShops;

  /// Shop status line when it opens again later today
  ///
  /// In en, this message translates to:
  /// **'Closed · opens at {time}'**
  String closedOpensToday(String time);

  /// Shop status line when it opens tomorrow
  ///
  /// In en, this message translates to:
  /// **'Closed · opens tomorrow, {time}'**
  String closedOpensTomorrow(String time);

  /// Screen-reader label while more reviews load
  ///
  /// In en, this message translates to:
  /// **'Loading reviews'**
  String get loadingReviews;

  /// Partner app: picker when the person works at several shops
  ///
  /// In en, this message translates to:
  /// **'Choose a shop'**
  String get chooseShopTitle;

  /// Under the shop picker title
  ///
  /// In en, this message translates to:
  /// **'You work at more than one shop. You can switch any time from Profile.'**
  String get chooseShopBody;

  /// Profile row to pick another shop
  ///
  /// In en, this message translates to:
  /// **'Switch shop'**
  String get switchShop;

  /// Shop role
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// Shop role
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// Shop role
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaff;

  /// Shop role (pickup and drop)
  ///
  /// In en, this message translates to:
  /// **'Runner'**
  String get roleRunner;

  /// Role and employee ID, e.g. Owner · EMP-01
  ///
  /// In en, this message translates to:
  /// **'{role} · {code}'**
  String membershipLine(String role, String code);

  /// Shop status pill
  ///
  /// In en, this message translates to:
  /// **'Setting up'**
  String get shopStatusDraft;

  /// Shop status pill
  ///
  /// In en, this message translates to:
  /// **'Sent for approval'**
  String get shopStatusSubmitted;

  /// Shop status pill
  ///
  /// In en, this message translates to:
  /// **'Being checked'**
  String get shopStatusUnderReview;

  /// Shop status pill: customers can find the shop
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get shopStatusLive;

  /// Shop status pill after admin sent it back
  ///
  /// In en, this message translates to:
  /// **'Changes needed'**
  String get shopStatusRejected;

  /// Shop status pill when admin paused the shop
  ///
  /// In en, this message translates to:
  /// **'Paused by Dwaartak'**
  String get shopStatusSuspended;

  /// Partner home, draft shop
  ///
  /// In en, this message translates to:
  /// **'Finish setting up your shop'**
  String get shopSetupTitle;

  /// Partner home, draft shop
  ///
  /// In en, this message translates to:
  /// **'Customers can find you once Dwaartak approves your shop.'**
  String get shopSetupBody;

  /// Checklist progress
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String setupProgress(int done, int total);

  /// Partner home for staff while the shop is not live
  ///
  /// In en, this message translates to:
  /// **'The owner is setting up the shop. Requests show up here once it’s live.'**
  String get setupStaffBody;

  /// Partner home while admin reviews the shop
  ///
  /// In en, this message translates to:
  /// **'We’re checking your shop'**
  String get reviewTitle;

  /// Partner home while admin reviews the shop
  ///
  /// In en, this message translates to:
  /// **'We’ll look at your details, photos and documents, and tell you here once it’s approved. Nothing to do for now.'**
  String get reviewBody;

  /// Partner home after admin sent the shop back
  ///
  /// In en, this message translates to:
  /// **'Some changes are needed'**
  String get rejectedTitle;

  /// Partner home after admin sent the shop back
  ///
  /// In en, this message translates to:
  /// **'Fix these, then send your shop again.'**
  String get rejectedBody;

  /// Admin's reason for rejecting or pausing
  ///
  /// In en, this message translates to:
  /// **'Reason from Dwaartak: {reason}'**
  String statusReason(String reason);

  /// Partner home when admin paused the shop
  ///
  /// In en, this message translates to:
  /// **'Your shop is paused'**
  String get suspendedTitle;

  /// Partner home when admin paused the shop
  ///
  /// In en, this message translates to:
  /// **'Customers can’t find your shop or send requests. Contact Dwaartak support to sort it out.'**
  String get suspendedBody;

  /// Heading over the setup checklist
  ///
  /// In en, this message translates to:
  /// **'Before approval'**
  String get checklistTitle;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Shop location'**
  String get setupLocation;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get setupHours;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Price list'**
  String get setupServices;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Photo of the shop front'**
  String get setupFrontPhoto;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Photo inside the shop'**
  String get setupInsidePhoto;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Photos of your work'**
  String get setupWorkPhotos;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Your ID proof'**
  String get setupIdProof;

  /// Checklist item: trade licence, rent agreement or similar
  ///
  /// In en, this message translates to:
  /// **'Shop proof'**
  String get setupShopProof;

  /// Checklist item
  ///
  /// In en, this message translates to:
  /// **'Partner agreement'**
  String get setupAgreement;

  /// Counted checklist item, e.g. 3 of 5 photos
  ///
  /// In en, this message translates to:
  /// **'{have} of {need}'**
  String setupCount(int have, int need);

  /// Checklist item that doesn't block approval
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get setupOptional;

  /// Checklist state, read by TalkBack
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get setupDone;

  /// Checklist state, read by TalkBack
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get setupToDo;

  /// Skeleton label on partner home
  ///
  /// In en, this message translates to:
  /// **'Loading your checklist'**
  String get loadingChecklist;

  /// Partner home error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your checklist. Check your connection and try again.'**
  String get checklistLoadError;

  /// Partner app with no shop yet
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startTitle;

  /// Partner app with no shop yet
  ///
  /// In en, this message translates to:
  /// **'Register your shop, or join a shop you work at.'**
  String get startBody;

  /// Start option
  ///
  /// In en, this message translates to:
  /// **'I own a shop'**
  String get ownShopOption;

  /// Start option subtitle
  ///
  /// In en, this message translates to:
  /// **'Register it and send it for approval'**
  String get ownShopOptionSub;

  /// Start option
  ///
  /// In en, this message translates to:
  /// **'I work at a shop'**
  String get workAtShopOption;

  /// Start option subtitle
  ///
  /// In en, this message translates to:
  /// **'Join with the invite code from the owner'**
  String get workAtShopOptionSub;

  /// Register shop screen title
  ///
  /// In en, this message translates to:
  /// **'Register your shop'**
  String get registerTitle;

  /// Register shop screen
  ///
  /// In en, this message translates to:
  /// **'Customers see these details. You can change them later.'**
  String get registerBody;

  /// Register shop field
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get fieldShopName;

  /// Register shop error
  ///
  /// In en, this message translates to:
  /// **'Enter your shop’s name.'**
  String get shopNameError;

  /// Register shop: categories
  ///
  /// In en, this message translates to:
  /// **'What you offer'**
  String get whatYouOffer;

  /// Register shop: no category chosen
  ///
  /// In en, this message translates to:
  /// **'Choose at least one.'**
  String get offerError;

  /// Register shop: area picker label
  ///
  /// In en, this message translates to:
  /// **'Area of the shop'**
  String get shopAreaLabel;

  /// Register shop field
  ///
  /// In en, this message translates to:
  /// **'Shop address'**
  String get fieldAddress;

  /// Register shop: address helper
  ///
  /// In en, this message translates to:
  /// **'Shop or plot number, street, locality'**
  String get addressHelper;

  /// Register shop error
  ///
  /// In en, this message translates to:
  /// **'Enter the shop’s address.'**
  String get addressError;

  /// Register shop field
  ///
  /// In en, this message translates to:
  /// **'Landmark (optional)'**
  String get fieldLandmark;

  /// Register shop: landmark helper
  ///
  /// In en, this message translates to:
  /// **'For example: opposite the bus stand'**
  String get landmarkHelper;

  /// Register shop field
  ///
  /// In en, this message translates to:
  /// **'Shop phone (optional)'**
  String get fieldShopPhone;

  /// Register shop: phone helper
  ///
  /// In en, this message translates to:
  /// **'Customers can call this number. Leave it empty to hide it.'**
  String get shopPhoneHelper;

  /// Register shop error
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit phone number.'**
  String get shopPhoneError;

  /// Register shop: location section
  ///
  /// In en, this message translates to:
  /// **'Shop location'**
  String get shopSpotTitle;

  /// Register shop: location explanation
  ///
  /// In en, this message translates to:
  /// **'Stand at your shop and tap below, so customers see the right distance. Not there now? Set it later from Home.'**
  String get shopSpotBody;

  /// Register shop: take precise location
  ///
  /// In en, this message translates to:
  /// **'I’m at the shop: use this spot'**
  String get useShopSpot;

  /// Register shop: location taken
  ///
  /// In en, this message translates to:
  /// **'Location set'**
  String get shopSpotSaved;

  /// Register shop: retake location
  ///
  /// In en, this message translates to:
  /// **'Take it again'**
  String get shopSpotRetake;

  /// Register shop: spot far from the chosen area
  ///
  /// In en, this message translates to:
  /// **'This spot is {km} km from {area}. Are you at the shop?'**
  String shopSpotFar(String km, String area);

  /// Register shop: approximate location only
  ///
  /// In en, this message translates to:
  /// **'Your phone gave only an approximate location. Turn on Precise location for Dwaartak Pro, step near the shop door and try again.'**
  String get shopSpotImprecise;

  /// Register shop: permission denied
  ///
  /// In en, this message translates to:
  /// **'Location is off for Dwaartak Pro. Allow it in Settings, or set the location later.'**
  String get shopSpotDenied;

  /// Register shop: no fix
  ///
  /// In en, this message translates to:
  /// **'Couldn’t get the location. Try again in the open, or set it later.'**
  String get shopSpotUnavailable;

  /// Register shop primary button
  ///
  /// In en, this message translates to:
  /// **'Create shop'**
  String get createShop;

  /// Register shop error toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the shop. Check your connection and try again.'**
  String get createShopFailed;

  /// Semantics while locating
  ///
  /// In en, this message translates to:
  /// **'Finding your location'**
  String get findingSpot;

  /// Register shop: area placeholder
  ///
  /// In en, this message translates to:
  /// **'Choose the shop’s area'**
  String get chooseShopArea;

  /// Shop tab: intro line
  ///
  /// In en, this message translates to:
  /// **'What customers see about your shop.'**
  String get shopTabBody;

  /// Shop tab / form title: about, languages, visits
  ///
  /// In en, this message translates to:
  /// **'Shop details'**
  String get shopDetailsTitle;

  /// Shop details form: intro
  ///
  /// In en, this message translates to:
  /// **'About the shop, languages, who you make for and the visits you offer. Customers see this on your shop page.'**
  String get shopDetailsBody;

  /// Shop tab: a section with nothing saved yet
  ///
  /// In en, this message translates to:
  /// **'Not filled in yet'**
  String get notFilledIn;

  /// Shop tab: shown to staff
  ///
  /// In en, this message translates to:
  /// **'Only the owner or a manager can change the shop’s details.'**
  String get staffCantEditShop;

  /// Shop tab: load error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your shop’s details.'**
  String get shopDetailsLoadError;

  /// Shop details: description field
  ///
  /// In en, this message translates to:
  /// **'About your shop'**
  String get fieldAbout;

  /// Shop details: description helper
  ///
  /// In en, this message translates to:
  /// **'What you’re known for, since when, your specialities'**
  String get aboutHelper;

  /// Shop details: languages chips label
  ///
  /// In en, this message translates to:
  /// **'Languages you speak'**
  String get languagesLabel;

  /// Shop details: women/men/kids chips label
  ///
  /// In en, this message translates to:
  /// **'Who you make for'**
  String get servesLabel;

  /// Shop details: home measurement switch subtitle
  ///
  /// In en, this message translates to:
  /// **'Go to the customer’s home to take measurements'**
  String get homeMeasureSub;

  /// Shop details: pickup switch subtitle
  ///
  /// In en, this message translates to:
  /// **'Collect clothes from the customer and bring them back'**
  String get pickupSub;

  /// Shop details: express switch subtitle
  ///
  /// In en, this message translates to:
  /// **'Finish sooner than usual for an extra charge'**
  String get expressSub;

  /// Shop details: radius field for home measurement / pickup
  ///
  /// In en, this message translates to:
  /// **'How far you go'**
  String get fieldRadius;

  /// Unit suffix: kilometres
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get kmUnit;

  /// Shop details: radius validation
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 50 km.'**
  String get radiusError;

  /// Shop details: fee field
  ///
  /// In en, this message translates to:
  /// **'Fee for the visit'**
  String get fieldVisitFee;

  /// Shop details: fee helper
  ///
  /// In en, this message translates to:
  /// **'Leave empty if it’s free'**
  String get visitFeeHelper;

  /// Shop details: express surcharge field
  ///
  /// In en, this message translates to:
  /// **'Extra charge for express'**
  String get fieldExpressPct;

  /// Shop details: surcharge validation
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 200 %.'**
  String get expressPctError;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Shop details saved'**
  String get detailsSaved;

  /// Button: save a form
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveChanges;

  /// Toast: saving a form failed
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Check your connection and try again.'**
  String get saveChangesFailed;

  /// Dialog: leaving a form with unsaved changes
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'What you changed here won’t be saved.'**
  String get discardBody;

  /// Dialog button
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardAction;

  /// Dialog button
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// Hours screen: intro
  ///
  /// In en, this message translates to:
  /// **'When customers can visit. Add a break if you close for lunch.'**
  String get hoursBody;

  /// Shop tab: hours not set
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get hoursNotSet;

  /// Shop tab: hours summary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Open 1 day a week} other{Open {count} days a week}}'**
  String hoursSummary(int count);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Opening hours saved'**
  String get hoursSaved;

  /// Hours screen: nothing open
  ///
  /// In en, this message translates to:
  /// **'Open the shop on at least one day.'**
  String get hoursNeedOneDay;

  /// Day hours sheet title; day is a short weekday
  ///
  /// In en, this message translates to:
  /// **'Hours on {day}'**
  String hoursOnDay(String day);

  /// Day hours sheet: switch
  ///
  /// In en, this message translates to:
  /// **'Open on this day'**
  String get openThisDay;

  /// Day hours sheet: opening time button label
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get opensLabel;

  /// Day hours sheet: closing time button label
  ///
  /// In en, this message translates to:
  /// **'Closes'**
  String get closesLabel;

  /// Day hours sheet: split the day
  ///
  /// In en, this message translates to:
  /// **'Add a break'**
  String get addBreak;

  /// Day hours sheet: remove a range (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Remove these times'**
  String get removeTimes;

  /// Day hours sheet: validation
  ///
  /// In en, this message translates to:
  /// **'Closing time must be after opening time.'**
  String get closeAfterOpen;

  /// Day hours sheet: validation
  ///
  /// In en, this message translates to:
  /// **'These times overlap.'**
  String get timesOverlap;

  /// Day hours sheet: copy to other days
  ///
  /// In en, this message translates to:
  /// **'Use the same hours on'**
  String get alsoUseFor;

  /// Button: finish a sheet
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// Leave screen title / Shop tab row
  ///
  /// In en, this message translates to:
  /// **'Holidays and leave'**
  String get leaveTitle;

  /// Leave screen intro
  ///
  /// In en, this message translates to:
  /// **'Days the shop is closed. Customers can’t choose these days and see when you reopen.'**
  String get leaveBody;

  /// Leave screen / Shop tab: empty
  ///
  /// In en, this message translates to:
  /// **'No holidays or leave planned'**
  String get noLeave;

  /// Shop tab: leave summary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 coming up} other{{count} coming up}}'**
  String leaveSummary(int count);

  /// Leave screen: add button
  ///
  /// In en, this message translates to:
  /// **'Add holiday or leave'**
  String get addLeave;

  /// Add leave sheet: date range button
  ///
  /// In en, this message translates to:
  /// **'Choose the dates'**
  String get pickDates;

  /// A range of dates
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String dateRange(String from, String to);

  /// Add leave sheet: note field
  ///
  /// In en, this message translates to:
  /// **'Note for customers (optional)'**
  String get leaveNote;

  /// Add leave sheet: note helper
  ///
  /// In en, this message translates to:
  /// **'For example: Raja festival'**
  String get leaveNoteHelper;

  /// Button: add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addAction;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Leave added'**
  String get leaveAdded;

  /// Add leave: validation
  ///
  /// In en, this message translates to:
  /// **'These days overlap leave you’ve already added.'**
  String get leaveOverlap;

  /// Add leave: validation
  ///
  /// In en, this message translates to:
  /// **'Leave can be at most 90 days.'**
  String get leaveTooLong;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the leave. Check your connection and try again.'**
  String get leaveAddFailed;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Remove this leave?'**
  String get removeLeaveTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'Customers will be able to choose these days again.'**
  String get removeLeaveBody;

  /// Button: remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Leave removed'**
  String get leaveRemoved;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove the leave. Try again.'**
  String get leaveRemoveFailed;

  /// Leave row remove button (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Remove leave {dates}'**
  String removeLeaveFor(String dates);

  /// Price list screen intro
  ///
  /// In en, this message translates to:
  /// **'What you do and what it costs. Customers see this on your shop page.'**
  String get priceListBody;

  /// Price list empty title
  ///
  /// In en, this message translates to:
  /// **'Nothing on your price list yet'**
  String get priceListEmpty;

  /// Price list empty body
  ///
  /// In en, this message translates to:
  /// **'Add what you do, with a price and how many days it takes.'**
  String get priceListEmptyBody;

  /// Shop tab: price list row summary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing added yet} =1{1 item} other{{count} items}}'**
  String priceListSummary(int count);

  /// Button / form title
  ///
  /// In en, this message translates to:
  /// **'Add a service'**
  String get addService;

  /// Form title
  ///
  /// In en, this message translates to:
  /// **'Edit service'**
  String get editService;

  /// Button / form title (fabric, sarees)
  ///
  /// In en, this message translates to:
  /// **'Add stock item'**
  String get addStockItem;

  /// Form title
  ///
  /// In en, this message translates to:
  /// **'Edit stock item'**
  String get editStockItem;

  /// Price list row state
  ///
  /// In en, this message translates to:
  /// **'Hidden from customers'**
  String get hiddenFromCustomers;

  /// Service form: category chips label
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// Service form: garment chips label
  ///
  /// In en, this message translates to:
  /// **'What you make or do'**
  String get whatLabel;

  /// Service form: own name chip
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get somethingElse;

  /// Service form: own name field
  ///
  /// In en, this message translates to:
  /// **'Name customers see'**
  String get fieldServiceName;

  /// Service form: name helper when a garment is chosen
  ///
  /// In en, this message translates to:
  /// **'Optional. For example: Designer blouse'**
  String get serviceNameHelper;

  /// Service form: no garment and no name
  ///
  /// In en, this message translates to:
  /// **'Choose one above or type a name.'**
  String get serviceNameError;

  /// Service form: pricing mode chips
  ///
  /// In en, this message translates to:
  /// **'How you charge'**
  String get priceTypeLabel;

  /// Pricing mode
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get modeFixed;

  /// Pricing mode: from ₹
  ///
  /// In en, this message translates to:
  /// **'Starting price'**
  String get modeFrom;

  /// Pricing mode
  ///
  /// In en, this message translates to:
  /// **'Per kg'**
  String get modePerKg;

  /// Pricing mode
  ///
  /// In en, this message translates to:
  /// **'Per metre'**
  String get modePerMetre;

  /// Pricing mode
  ///
  /// In en, this message translates to:
  /// **'Per piece'**
  String get modePerPiece;

  /// Pricing mode: quote only
  ///
  /// In en, this message translates to:
  /// **'After seeing the work'**
  String get modeQuote;

  /// Service form: price field
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get fieldPrice;

  /// Service form: price validation
  ///
  /// In en, this message translates to:
  /// **'Enter the price in rupees.'**
  String get priceError;

  /// Service form: turnaround stepper
  ///
  /// In en, this message translates to:
  /// **'Days to finish'**
  String get turnaroundLabel;

  /// Service form: turnaround helper
  ///
  /// In en, this message translates to:
  /// **'0 means ready the same day'**
  String get turnaroundHelper;

  /// Service form: daily capacity
  ///
  /// In en, this message translates to:
  /// **'How many you take a day'**
  String get dailyCapacityLabel;

  /// Service form: capacity helper
  ///
  /// In en, this message translates to:
  /// **'When a day is full, the next free day is offered'**
  String get dailyCapacityHelper;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 1000.'**
  String get capacityError;

  /// Price list row: daily capacity
  ///
  /// In en, this message translates to:
  /// **'{count} a day'**
  String dailyCount(int count);

  /// Service form: express switch
  ///
  /// In en, this message translates to:
  /// **'Express for this service'**
  String get expressForService;

  /// Service form: express disabled hint
  ///
  /// In en, this message translates to:
  /// **'Turn on express in Shop details first.'**
  String get expressOffHint;

  /// Service form: edit note
  ///
  /// In en, this message translates to:
  /// **'A new price applies to new orders. Orders already placed keep their price.'**
  String get priceChangeNote;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Added to your price list'**
  String get serviceAdded;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Service saved'**
  String get serviceSaved;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Hide from customers'**
  String get hideService;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Show to customers again'**
  String get showService;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Hidden from customers'**
  String get serviceHiddenToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Shown to customers again'**
  String get serviceShownToast;

  /// Service form: hide explanation
  ///
  /// In en, this message translates to:
  /// **'Hidden services stay in past orders. You can show them again any time.'**
  String get hideNote;

  /// Price list: manager without the switch
  ///
  /// In en, this message translates to:
  /// **'The owner hasn’t allowed you to change prices.'**
  String get noPricePermission;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your price list.'**
  String get priceListLoadError;

  /// Service form: capacity override section
  ///
  /// In en, this message translates to:
  /// **'One-day changes'**
  String get capacityDaysTitle;

  /// Service form: capacity override explanation
  ///
  /// In en, this message translates to:
  /// **'Take more or fewer on one day, like a festival rush or a day you can’t take this work.'**
  String get capacityDaysBody;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Change one day'**
  String get addCapacityDay;

  /// Capacity override row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not taking any} =1{Taking 1} other{Taking {count}}}'**
  String takingOnDay(int count);

  /// Capacity override sheet field
  ///
  /// In en, this message translates to:
  /// **'How many on that day'**
  String get fieldDayCapacity;

  /// Capacity override helper
  ///
  /// In en, this message translates to:
  /// **'0 means not taking this work that day'**
  String get dayCapacityHelper;

  /// Capacity override: date button
  ///
  /// In en, this message translates to:
  /// **'Choose the day'**
  String get pickDay;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Saved for {date}'**
  String capacityDaySaved(String date);

  /// Capacity override remove (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Remove the change for {date}'**
  String removeChangeFor(String date);

  /// Stock form
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get fieldItemName;

  /// Stock form validation
  ///
  /// In en, this message translates to:
  /// **'Enter the item’s name.'**
  String get itemNameError;

  /// Stock form: unit chips
  ///
  /// In en, this message translates to:
  /// **'Sold by'**
  String get soldBy;

  /// Unit
  ///
  /// In en, this message translates to:
  /// **'Metre'**
  String get unitMetre;

  /// Unit
  ///
  /// In en, this message translates to:
  /// **'Piece'**
  String get unitPiece;

  /// Unit
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get unitSet;

  /// Stock form: status chips
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stockLabel;

  /// Stock status
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get stockIn;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Stock item saved'**
  String get itemSaved;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'hi', 'or'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'or':
      return AppLocalizationsOr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
