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

  /// Tagline chosen by the user on 2026-12-24 (replaces "Craft, Closer to You."). Shown on the splash.
  ///
  /// In en, this message translates to:
  /// **'Making life easier.'**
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
  /// **'Your phone gave only an approximate location. Turn on Precise location for Dwaartak, step near the shop door and try again.'**
  String get shopSpotImprecise;

  /// Register shop: permission denied
  ///
  /// In en, this message translates to:
  /// **'Location is off for Dwaartak. Allow it in Settings, or set the location later.'**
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

  /// Photos screen title / Shop tab row
  ///
  /// In en, this message translates to:
  /// **'Shop photos'**
  String get photosTitle;

  /// Photos screen intro
  ///
  /// In en, this message translates to:
  /// **'Customers choose a shop by its photos. Add the shop front, the inside, and at least 5 photos of your work.'**
  String get photosBody;

  /// Photos screen: work photos count before the minimum
  ///
  /// In en, this message translates to:
  /// **'{count} of {need} needed'**
  String workPhotosProgress(int count, int need);

  /// Photos screen / Shop tab: work photo count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String workPhotosCount(int count);

  /// Button: add work photos
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get addPhotos;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Replace photo'**
  String get replacePhoto;

  /// Picker option
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// Picker option
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// Picker option for documents
  ///
  /// In en, this message translates to:
  /// **'Choose a photo or PDF'**
  String get chooseFile;

  /// Progress
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get uploading;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Photo added} other{{count} photos added}}'**
  String photosAdded(int count);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t upload. Check your connection and try again.'**
  String get uploadFailed;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'This file is over {mb} MB. Choose a smaller one.'**
  String fileTooBig(int mb);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Choose a photo (JPG, PNG) or a PDF.'**
  String get fileWrongType;

  /// Semantics label for a work photo tile
  ///
  /// In en, this message translates to:
  /// **'Work photo {n}'**
  String workPhotoLabel(int n);

  /// Photo sheet action
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get moveEarlier;

  /// Photo sheet action
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get moveLater;

  /// Photo sheet: garment chips
  ///
  /// In en, this message translates to:
  /// **'What’s in this photo (optional)'**
  String get photoGarment;

  /// Photo sheet action
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Remove this photo?'**
  String get removePhotoTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'Customers won’t see it any more.'**
  String get removePhotoBody;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Photo removed'**
  String get photoRemoved;

  /// Note when the cap is reached
  ///
  /// In en, this message translates to:
  /// **'You can have up to {max} work photos.'**
  String workPhotoLimit(int max);

  /// Documents screen title / Shop tab row
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documentsTitle;

  /// Documents intro
  ///
  /// In en, this message translates to:
  /// **'We check these before your shop goes live. Only you and the Dwaartak team can see them.'**
  String get documentsBody;

  /// Documents: what counts as ID proof
  ///
  /// In en, this message translates to:
  /// **'Masked Aadhaar (shows only the last 4 digits), PAN, voter ID or driving licence'**
  String get idProofHelp;

  /// Documents: what counts as shop proof
  ///
  /// In en, this message translates to:
  /// **'Trade licence, Udyam or GST certificate, rent agreement, or an electricity bill for the shop'**
  String get shopProofHelp;

  /// Document state
  ///
  /// In en, this message translates to:
  /// **'Not uploaded'**
  String get docNotUploaded;

  /// Document state
  ///
  /// In en, this message translates to:
  /// **'Being checked'**
  String get docPending;

  /// Document state
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get docApproved;

  /// Document state
  ///
  /// In en, this message translates to:
  /// **'Sent back'**
  String get docRejected;

  /// Document detail
  ///
  /// In en, this message translates to:
  /// **'Uploaded {date}'**
  String docUploadedOn(String date);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get uploadAction;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Upload again'**
  String get uploadAgain;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Document uploaded'**
  String get docUploaded;

  /// Agreement intro
  ///
  /// In en, this message translates to:
  /// **'Please read this before sending your shop for approval.'**
  String get agreementIntro;

  /// Agreement point 1: the monthly fee (2026-12-23: ₹99, no commission)
  ///
  /// In en, this message translates to:
  /// **'Monthly fee: {fee} a month, starting the month after your shop goes live (that first month is free). There is no commission on your orders, and walk-in orders you record yourself cost nothing extra.'**
  String agreementP1(String fee);

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Your prices: customers book against the prices and ready dates you show. Change them any time; orders already placed keep their price.'**
  String get agreementP2;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Replying: answer new requests within the reply time shown in the app, or they expire and the customer is shown other shops.'**
  String get agreementP3;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Customer details: use a customer’s phone number and measurements only for their order. Don’t share them or keep them for anything else.'**
  String get agreementP4;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Photos: show only your own shop and your own work.'**
  String get agreementP5;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Complaints: Dwaartak may pause a shop after serious or repeated complaints, and will tell you why.'**
  String get agreementP6;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Leaving: you can stop using Dwaartak at any time. Orders you have already accepted must be finished, or cancelled with the customer.'**
  String get agreementP7;

  /// Agreement point
  ///
  /// In en, this message translates to:
  /// **'Changes: if the fee changes, you’ll be asked to accept again before it applies to you.'**
  String get agreementP8;

  /// Agreement footnote
  ///
  /// In en, this message translates to:
  /// **'Draft {version}. A lawyer will review it before Dwaartak launches, and you’ll be asked to accept the final version.'**
  String agreementDraftNote(String version);

  /// Agreement checkbox
  ///
  /// In en, this message translates to:
  /// **'I have read this and I agree'**
  String get agreeCheck;

  /// Agreement validation
  ///
  /// In en, this message translates to:
  /// **'Tick the box to agree first.'**
  String get agreeFirst;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptAction;

  /// Agreement state
  ///
  /// In en, this message translates to:
  /// **'You accepted version {version} on {date}.'**
  String agreementAcceptedOn(String version, String date);

  /// Toast / summary
  ///
  /// In en, this message translates to:
  /// **'Agreement accepted'**
  String get agreementDone;

  /// Shop tab summary
  ///
  /// In en, this message translates to:
  /// **'To accept'**
  String get agreementToAccept;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the agreement.'**
  String get agreementLoadError;

  /// Home: submit button
  ///
  /// In en, this message translates to:
  /// **'Send for approval'**
  String get sendForApproval;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Send your shop for approval?'**
  String get submitTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'We’ll check your details, photos and documents and show the result here.'**
  String get submitBody;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Sent for approval'**
  String get submitted;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send. Check your connection and try again.'**
  String get submitFailed;

  /// Home: under the checklist when not ready
  ///
  /// In en, this message translates to:
  /// **'Finish every item marked To do to send your shop for approval.'**
  String get submitNotReady;

  /// Home: manager note
  ///
  /// In en, this message translates to:
  /// **'Only the owner can send the shop for approval.'**
  String get ownerSubmits;

  /// Shop tab: manager note
  ///
  /// In en, this message translates to:
  /// **'Only the owner can see and upload documents.'**
  String get ownerOnlyDocuments;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your photos.'**
  String get photosLoadError;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your documents.'**
  String get documentsLoadError;

  /// Partner sign-in: link to password sign-in
  ///
  /// In en, this message translates to:
  /// **'Shop phone? Sign in with shop code'**
  String get shopCodeSignInLink;

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Sign in with shop code'**
  String get shopCodeSignInTitle;

  /// Screen intro
  ///
  /// In en, this message translates to:
  /// **'For staff who have set a password. First time? Sign in with your mobile and set a password in Profile.'**
  String get shopCodeSignInBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Shop code'**
  String get fieldShopCode;

  /// Field: employee id like EMP-02
  ///
  /// In en, this message translates to:
  /// **'EMP ID'**
  String get fieldEmployeeId;

  /// Field hint
  ///
  /// In en, this message translates to:
  /// **'EMP-02'**
  String get employeeIdHint;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get fieldPassword;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Error (same for every miss)
  ///
  /// In en, this message translates to:
  /// **'Shop code, EMP ID or password is wrong.'**
  String get staffLoginWrong;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait 15 minutes, or sign in with your mobile.'**
  String get staffLoginLimited;

  /// Note
  ///
  /// In en, this message translates to:
  /// **'Forgot your password? Sign in with your mobile and set a new one in Profile.'**
  String get forgotPasswordHint;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Sign in with mobile instead'**
  String get useMobileInstead;

  /// Screen title / Shop tab row
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staffTitle;

  /// Staff screen intro
  ///
  /// In en, this message translates to:
  /// **'Everyone who works at the shop, with their EMP ID. Each one signs in to the shop app with their own mobile.'**
  String get staffBody;

  /// Shop tab summary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only you} other{{count} people}}'**
  String staffSummary(int count);

  /// Staff screen
  ///
  /// In en, this message translates to:
  /// **'Shop code: {code}'**
  String shopCodeLabel(String code);

  /// Staff screen
  ///
  /// In en, this message translates to:
  /// **'Staff who set a password can sign in on a shared shop phone with this code, their EMP ID and password.'**
  String get shopCodeHelp;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// Button / title
  ///
  /// In en, this message translates to:
  /// **'Add employee'**
  String get addEmployee;

  /// Staff list: the owner's own row
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// Staff list: member without a name
  ///
  /// In en, this message translates to:
  /// **'No name yet'**
  String get noName;

  /// Member status
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get memberActive;

  /// Member status
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get memberPaused;

  /// Member status
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get memberRemoved;

  /// Staff list: masked Aadhaar on file
  ///
  /// In en, this message translates to:
  /// **'Aadhaar ••••{last4}'**
  String idOnFile(String last4);

  /// Staff list
  ///
  /// In en, this message translates to:
  /// **'No ID yet'**
  String get noIdYet;

  /// Staff list
  ///
  /// In en, this message translates to:
  /// **'Password set'**
  String get passwordSet;

  /// Staff screen section
  ///
  /// In en, this message translates to:
  /// **'Invites not used yet'**
  String get invitesTitle;

  /// Invite row detail
  ///
  /// In en, this message translates to:
  /// **'{role} · mobile ending {last4} · until {date}'**
  String inviteLine(String role, String last4, String date);

  /// Button / tooltip
  ///
  /// In en, this message translates to:
  /// **'Cancel invite'**
  String get cancelInvite;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Invite cancelled'**
  String get inviteCancelled;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your staff.'**
  String get staffLoadError;

  /// Add employee intro
  ///
  /// In en, this message translates to:
  /// **'They’ll sign in with their own mobile and this invite code. You can change what they can do later.'**
  String get addEmployeeBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Their name'**
  String get fieldEmployeeName;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Enter their name.'**
  String get employeeNameError;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Their mobile number'**
  String get fieldEmployeeMobile;

  /// Field helper
  ///
  /// In en, this message translates to:
  /// **'They must sign in with this number to join'**
  String get employeeMobileHelper;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number.'**
  String get mobileError;

  /// Chips label
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleLabel;

  /// Role help
  ///
  /// In en, this message translates to:
  /// **'Runs the shop day to day: requests, orders, hours'**
  String get managerHelp;

  /// Role help
  ///
  /// In en, this message translates to:
  /// **'Takes requests and updates orders'**
  String get staffHelp;

  /// Switches label
  ///
  /// In en, this message translates to:
  /// **'They may also'**
  String get allowLabel;

  /// Switch (managers only)
  ///
  /// In en, this message translates to:
  /// **'Change prices'**
  String get allowEditPrices;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'Send quotes to customers'**
  String get allowSendQuotes;

  /// Switch
  ///
  /// In en, this message translates to:
  /// **'See customers’ phone numbers'**
  String get allowSeePhone;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Create invite'**
  String get createInvite;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'This number already works at your shop.'**
  String get alreadyWorksHere;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the invite. Check your connection and try again.'**
  String get inviteFailed;

  /// Invite code screen title
  ///
  /// In en, this message translates to:
  /// **'Invite for {name}'**
  String inviteReadyTitle(String name);

  /// Invite code screen
  ///
  /// In en, this message translates to:
  /// **'Ask them to open Dwaartak, sign in with their mobile, go to Profile → Register your shop → “I work at a shop” and enter this code within 48 hours. It works once, only for their number.'**
  String get inviteReadyBody;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get sendOnWhatsApp;

  /// WhatsApp message text
  ///
  /// In en, this message translates to:
  /// **'{shop} added you on Dwaartak. Sign in with this mobile, go to Profile → Register your shop → “I work at a shop” and enter code {code}. It works for 48 hours.'**
  String inviteMessage(String shop, String code);

  /// Screen title
  ///
  /// In en, this message translates to:
  /// **'Edit employee'**
  String get editEmployee;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseEmployee;

  /// Help
  ///
  /// In en, this message translates to:
  /// **'Paused people can’t open the shop app until you resume them.'**
  String get pauseHelp;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeEmployee;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove from shop'**
  String get removeEmployee;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeEmployeeTitle(String name);

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'They can’t use the shop app any more. Their EMP ID stays in your records; their ID copy is deleted after 90 days.'**
  String get removeEmployeeBody;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'{name} paused'**
  String employeePausedToast(String name);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'{name} can use the shop app again'**
  String employeeResumedToast(String name);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String employeeRemovedToast(String name);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get employeeSaved;

  /// Member screen
  ///
  /// In en, this message translates to:
  /// **'Removed. Their EMP ID stays in your records.'**
  String get removedNote;

  /// Button: reactivate a removed member
  ///
  /// In en, this message translates to:
  /// **'Bring back'**
  String get bringBack;

  /// Section / screen title
  ///
  /// In en, this message translates to:
  /// **'ID (masked Aadhaar)'**
  String get idTitle;

  /// ID explanation
  ///
  /// In en, this message translates to:
  /// **'Upload a masked Aadhaar: it shows only the last 4 digits. Download it from the UIDAI website or the mAadhaar app. Only the owner and the Dwaartak team can see it.'**
  String get idBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Last 4 digits of the Aadhaar number'**
  String get fieldLast4;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 4 digits.'**
  String get last4Error;

  /// Consent checkbox (employee)
  ///
  /// In en, this message translates to:
  /// **'I agree to share my masked Aadhaar with the shop owner and Dwaartak'**
  String get idConsentSelf;

  /// Consent checkbox (owner uploading)
  ///
  /// In en, this message translates to:
  /// **'{name} agreed to share their masked Aadhaar'**
  String idConsentOwner(String name);

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Tick the box first.'**
  String get idConsentError;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Choose the file and save'**
  String get chooseIdFile;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'ID saved'**
  String get idSaved;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'ID removed'**
  String get idRemoved;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove ID'**
  String get removeId;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Replace ID'**
  String get replaceId;

  /// ID row
  ///
  /// In en, this message translates to:
  /// **'Aadhaar ••••{last4} · uploaded {date}'**
  String idUploadedLine(String last4, String date);

  /// Profile line for staff
  ///
  /// In en, this message translates to:
  /// **'Shop code {code} · {emp}'**
  String myShopCodeLine(String code, String emp);

  /// Profile row / sheet title
  ///
  /// In en, this message translates to:
  /// **'Password for the shop phone'**
  String get passwordTitle;

  /// Profile row subtitle
  ///
  /// In en, this message translates to:
  /// **'Set or change it, to sign in with the shop code'**
  String get passwordRowSub;

  /// Sheet body
  ///
  /// In en, this message translates to:
  /// **'With a password you can sign in on a shared shop phone with the shop code and your EMP ID, without a WhatsApp code.'**
  String get passwordBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get fieldNewPassword;

  /// Field helper
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters. Don’t use your mobile number or name.'**
  String get passwordHelper;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Type it again'**
  String get fieldRepeatPassword;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'The two passwords don’t match.'**
  String get passwordMismatch;

  /// Server refused
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password.'**
  String get passwordWeak;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Password saved'**
  String get passwordSaved;

  /// Tooltip
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Tooltip
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Admin website name
  ///
  /// In en, this message translates to:
  /// **'Dwaartak Admin'**
  String get adminTitle;

  /// Admin sign-in intro
  ///
  /// In en, this message translates to:
  /// **'For the Dwaartak team only.'**
  String get adminSignInBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get fieldEmail;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Email or password is wrong.'**
  String get adminLoginWrong;

  /// MFA enrolment title
  ///
  /// In en, this message translates to:
  /// **'Add an authenticator app'**
  String get adminEnrolTitle;

  /// MFA enrolment body
  ///
  /// In en, this message translates to:
  /// **'Admin access needs a second step. Scan this code with Google Authenticator, Microsoft Authenticator or a similar app, then type the 6-digit code it shows.'**
  String get adminEnrolBody;

  /// MFA enrolment manual key
  ///
  /// In en, this message translates to:
  /// **'Can’t scan? Type this key: {secret}'**
  String adminSecretLabel(String secret);

  /// MFA code title
  ///
  /// In en, this message translates to:
  /// **'Enter your authenticator code'**
  String get adminCodeTitle;

  /// MFA code body
  ///
  /// In en, this message translates to:
  /// **'Open your authenticator app and type the 6-digit code for Dwaartak Admin.'**
  String get adminCodeBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get fieldSixDigits;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'That code didn’t work. Codes change every 30 seconds; try the current one.'**
  String get adminCodeWrong;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyAction;

  /// Title
  ///
  /// In en, this message translates to:
  /// **'This account isn’t an admin'**
  String get adminNotAdminTitle;

  /// Body
  ///
  /// In en, this message translates to:
  /// **'Ask the Dwaartak owner to grant admin access, then sign in again.'**
  String get adminNotAdminBody;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Shops'**
  String get navShops;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get navCustomers;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Owners & workers'**
  String get navShopPeople;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get navComplaints;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'GST & documents'**
  String get navGst;

  /// Admin nav
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get navAudit;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Shops waiting for approval'**
  String get dashWaiting;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Documents to check'**
  String get dashDocs;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Open complaints'**
  String get dashReports;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Live shops that changed name or address'**
  String get dashReviewRequests;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Live shops'**
  String get dashLive;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Shops being set up'**
  String get dashDraft;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Paused shops'**
  String get dashSuspended;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get dashCustomers;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Owners and workers'**
  String get dashShopPeople;

  /// Dashboard tile
  ///
  /// In en, this message translates to:
  /// **'New sign-ups this week'**
  String get dashNewPeople;

  /// Dashboard note
  ///
  /// In en, this message translates to:
  /// **'Earnings, payments and refunds arrive with booking and payments (Section 5).'**
  String get dashMoneyLater;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this. Check your connection and try again.'**
  String get adminLoadError;

  /// Search hint
  ///
  /// In en, this message translates to:
  /// **'Shop name, shop code or owner’s number'**
  String get adminSearchShops;

  /// Search hint
  ///
  /// In en, this message translates to:
  /// **'Name, number or EMP ID'**
  String get adminSearchPeople;

  /// Filter chip
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allStatuses;

  /// Empty list
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get adminNothingHere;

  /// Shop row subtitle
  ///
  /// In en, this message translates to:
  /// **'{area} · {code} · owner {owner}'**
  String adminShopLine(String area, String code, String owner);

  /// Shop row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 document to check} other{{count} documents to check}}'**
  String adminDocsPending(int count);

  /// Shop row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open complaint} other{{count} open complaints}}'**
  String adminReportsOpen(int count);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Approve: go live'**
  String get approveShop;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send back with a reason'**
  String get rejectShop;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Start review'**
  String get startReview;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Pause shop'**
  String get pauseShop;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Make live again'**
  String get reopenShop;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Close shop for good'**
  String get closeShop;

  /// Button: clear review request
  ///
  /// In en, this message translates to:
  /// **'Name and address checked'**
  String get clearReview;

  /// Reason dialog title
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get reasonTitle;

  /// Reason dialog body
  ///
  /// In en, this message translates to:
  /// **'Saved in the audit log. When you send a shop back or pause it, the shop sees this reason.'**
  String get reasonBody;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get fieldReason;

  /// Validation
  ///
  /// In en, this message translates to:
  /// **'Write a reason.'**
  String get reasonError;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get adminDone;

  /// Toast with the database's reason
  ///
  /// In en, this message translates to:
  /// **'Not done: {message}'**
  String adminRefused(String message);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t do that. Check your connection and try again.'**
  String get adminFailed;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get sectionDetails;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get sectionPhotos;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get sectionDocuments;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Price list'**
  String get sectionPrices;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Owner and staff'**
  String get sectionStaffAdmin;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Fee and agreement'**
  String get sectionMoney;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'GST, Udyam and UPI'**
  String get sectionTaxIds;

  /// Shop detail section
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get sectionComplaints;

  /// Empty value
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get noneYet;

  /// Empty value
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// Button: open a document
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openDocument;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveDocument;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Send back'**
  String get rejectDocument;

  /// Document kind
  ///
  /// In en, this message translates to:
  /// **'ID proof'**
  String get docKindIdProof;

  /// Document kind
  ///
  /// In en, this message translates to:
  /// **'Shop proof'**
  String get docKindShopProof;

  /// Document kind
  ///
  /// In en, this message translates to:
  /// **'Other document'**
  String get docKindOther;

  /// Shop detail
  ///
  /// In en, this message translates to:
  /// **'Agreement {version} accepted {date}'**
  String agreementLine(String version, String date);

  /// Shop detail
  ///
  /// In en, this message translates to:
  /// **'Says women tailors work here'**
  String get womenTailorsDeclared;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Verify women tailors'**
  String get verifyWomenTailors;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Remove the badge'**
  String get removeWomenBadge;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit shop details'**
  String get editShopTitle;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit GST, Udyam and UPI'**
  String get editTaxTitle;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'GST number'**
  String get fieldGst;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Udyam number'**
  String get fieldUdyam;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get fieldUpi;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'About the shop'**
  String get fieldDescription;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldPersonName;

  /// Dialog title
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editPersonTitle;

  /// Staff row
  ///
  /// In en, this message translates to:
  /// **'{code} · {role} · {status}'**
  String memberLineAdmin(String code, String role, String status);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open ID'**
  String get openId;

  /// Staff row
  ///
  /// In en, this message translates to:
  /// **'ID copy deleted on {date}'**
  String idDeletesOn(String date);

  /// Person row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No orders} =1{1 order} other{{count} orders}}'**
  String ordersCount(int count);

  /// Person row
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String joinedOn(String date);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Open shop'**
  String get openShop;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Closed or wrong address'**
  String get reportReasonClosed;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Wrong prices or details'**
  String get reportReasonDetails;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Rude or unsafe'**
  String get reportReasonRude;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Fake shop or stolen photos'**
  String get reportReasonFake;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportReasonOther;

  /// Report button / status
  ///
  /// In en, this message translates to:
  /// **'Action taken'**
  String get reportActioned;

  /// Report button / status
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get reportDismissed;

  /// Report status
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reportOpen;

  /// Filter
  ///
  /// In en, this message translates to:
  /// **'Show closed ones too'**
  String get showClosed;

  /// GST page intro
  ///
  /// In en, this message translates to:
  /// **'Shops with GST or Udyam numbers and documents to check.'**
  String get gstHeader;

  /// GST row
  ///
  /// In en, this message translates to:
  /// **'GST {gst} · Udyam {udyam}'**
  String gstLine(String gst, String udyam);

  /// Audit row
  ///
  /// In en, this message translates to:
  /// **'Before: {value}'**
  String auditBefore(String value);

  /// Audit row
  ///
  /// In en, this message translates to:
  /// **'After: {value}'**
  String auditAfter(String value);

  /// Audit row
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String auditReason(String reason);

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutAction;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshAction;

  /// Shop page banner: the shop's app-booking discount
  ///
  /// In en, this message translates to:
  /// **'Book in the app, save {pct}%'**
  String bannerDiscount(int pct);

  /// Shop page banner when the shop gives no discount but picks up for free
  ///
  /// In en, this message translates to:
  /// **'Free pickup when you book in the app'**
  String get bannerFreePickup;

  /// Under the shop page banner
  ///
  /// In en, this message translates to:
  /// **'Prices include GST. You pay the shop directly.'**
  String get bannerNote;

  /// Shop page primary button: start a quick-job request
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get bookNow;

  /// Booking screen title
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get newRequestTitle;

  /// Booking: items section heading
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get whatNeedsDoing;

  /// Booking: shown above the kind chips
  ///
  /// In en, this message translates to:
  /// **'One request is for one kind of work. Book other kinds separately.'**
  String get oneKindNote;

  /// Booking: add a per-kg service to the request
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addToRequest;

  /// Booking: remove a per-kg service (screen reader and tooltip)
  ///
  /// In en, this message translates to:
  /// **'Remove {item}'**
  String removeFromRequest(String item);

  /// Booking: per-kg weight field label
  ///
  /// In en, this message translates to:
  /// **'Approximate weight'**
  String get approxWeight;

  /// Booking: per-kg helper
  ///
  /// In en, this message translates to:
  /// **'The shop weighs it when it gets your clothes. You pay for the actual weight.'**
  String get weighedAtShop;

  /// Booking: hand-over section heading
  ///
  /// In en, this message translates to:
  /// **'Drop off or pickup?'**
  String get handOverTitle;

  /// Booking: drop-off choice
  ///
  /// In en, this message translates to:
  /// **'I’ll take it to the shop'**
  String get dropOffOption;

  /// Booking: pickup choice
  ///
  /// In en, this message translates to:
  /// **'Pick it up from me'**
  String get pickupOption;

  /// Booking: pickup costs nothing
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get pickupFree;

  /// Booking: pickup fee; {fee} is already formatted
  ///
  /// In en, this message translates to:
  /// **'{fee} pickup fee'**
  String pickupFeeLabel(String fee);

  /// Booking: pickup address field
  ///
  /// In en, this message translates to:
  /// **'Pickup address'**
  String get pickupAddressLabel;

  /// Booking: pickup address hint
  ///
  /// In en, this message translates to:
  /// **'House, street, landmark'**
  String get pickupAddressHint;

  /// Booking: pickup address privacy note
  ///
  /// In en, this message translates to:
  /// **'Only this shop sees it, and only for this order.'**
  String get pickupAddressHelper;

  /// Booking: pickup address too short
  ///
  /// In en, this message translates to:
  /// **'Enter the address (at least 5 letters).'**
  String get pickupAddressError;

  /// Booking: time section heading for drop-off
  ///
  /// In en, this message translates to:
  /// **'When will you drop it off?'**
  String get whenDropOff;

  /// Booking: time section heading for pickup
  ///
  /// In en, this message translates to:
  /// **'When should the shop come?'**
  String get whenPickup;

  /// Booking: no time window chosen
  ///
  /// In en, this message translates to:
  /// **'Choose a time.'**
  String get chooseTimeError;

  /// Booking: no windows
  ///
  /// In en, this message translates to:
  /// **'This shop has no open times in the next week.'**
  String get noOpenTimes;

  /// Booking: a time window; both already formatted
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String timeWindow(String from, String to);

  /// Booking: ready date section heading
  ///
  /// In en, this message translates to:
  /// **'Ready by'**
  String get readyTitle;

  /// Booking: under the ready date
  ///
  /// In en, this message translates to:
  /// **'The earliest this shop can do it. You can choose a later date.'**
  String get readyEarliestNote;

  /// Booking: when the customer picked a later ready date; {date} formatted
  ///
  /// In en, this message translates to:
  /// **'You chose a later date than the earliest ({date}).'**
  String readyLaterNote(String date);

  /// Booking: ready date before items/time are chosen
  ///
  /// In en, this message translates to:
  /// **'Add items and choose a time to see the date.'**
  String get readyPickItems;

  /// Booking: open the date picker
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get changeDate;

  /// Booking: notes field
  ///
  /// In en, this message translates to:
  /// **'Notes for the shop (optional)'**
  String get notesLabel;

  /// Booking: notes hint
  ///
  /// In en, this message translates to:
  /// **'Stains to look at, starch, how to fold…'**
  String get notesHint;

  /// Booking / order: bill heading before the final amount
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get estimateTitle;

  /// Order: bill heading once the shop set the final amount
  ///
  /// In en, this message translates to:
  /// **'What to pay'**
  String get billTitle;

  /// Bill line: items subtotal
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get billItems;

  /// Bill line: discount
  ///
  /// In en, this message translates to:
  /// **'App discount ({pct}%)'**
  String billDiscount(int pct);

  /// Bill line: pickup fee
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get billPickup;

  /// Bill line: total
  ///
  /// In en, this message translates to:
  /// **'To pay the shop'**
  String get billTotal;

  /// Bill: amount the shop sets on seeing the items
  ///
  /// In en, this message translates to:
  /// **'Set by the shop'**
  String get billSetByShop;

  /// Bill footnote
  ///
  /// In en, this message translates to:
  /// **'Prices include GST. The shop confirms the final amount when it gets your items. Pay the shop directly, in cash or by UPI.'**
  String get billNote;

  /// Booking: primary button
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// Booking: nothing picked
  ///
  /// In en, this message translates to:
  /// **'Add at least one item.'**
  String get addItemsError;

  /// Booking: toast when the form has errors
  ///
  /// In en, this message translates to:
  /// **'Check the highlighted parts and send again.'**
  String get fixToSend;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'This shop isn’t taking requests right now.'**
  String get bookShopUnavailable;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'Something you picked is no longer offered. Check the list and send again.'**
  String get bookServiceUnavailable;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'The shop’s earliest date has changed. Check the new date and send again.'**
  String get bookReadyMoved;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'That time has passed. Choose another.'**
  String get bookTimePassed;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'This shop is fully booked. Try another shop.'**
  String get bookFullyBooked;

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'This shop no longer picks up. Choose to take it to the shop.'**
  String get bookNoPickup;

  /// Booking: any other failure
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the request. Try again.'**
  String get bookFailed;

  /// Order screen right after booking
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestSent;

  /// Order: requested
  ///
  /// In en, this message translates to:
  /// **'Waiting for {shop} to reply'**
  String waitingForShop(String shop);

  /// Order: requested; {time} formatted like 'Today · 12:30 PM'
  ///
  /// In en, this message translates to:
  /// **'They reply by {time}.'**
  String replyByTime(String time);

  /// Order: requested
  ///
  /// In en, this message translates to:
  /// **'If they don’t reply by then, the request closes and you can book another shop.'**
  String get replyExpiryNote;

  /// Order: accepted headline
  ///
  /// In en, this message translates to:
  /// **'{shop} accepted'**
  String shopAccepted(String shop);

  /// Order: declined headline
  ///
  /// In en, this message translates to:
  /// **'{shop} can’t take this'**
  String shopDeclined(String shop);

  /// Order: the shop's reason
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String declineReason(String reason);

  /// Order: expired
  ///
  /// In en, this message translates to:
  /// **'The shop didn’t reply in time. Try another shop.'**
  String get requestExpiredBody;

  /// Order: its code
  ///
  /// In en, this message translates to:
  /// **'Order {code}'**
  String orderCode(String code);

  /// Order detail; {when} formatted
  ///
  /// In en, this message translates to:
  /// **'Drop off: {when}'**
  String dropOffAt(String when);

  /// Order detail; {when} formatted
  ///
  /// In en, this message translates to:
  /// **'Pickup: {when}'**
  String pickupAt(String when);

  /// Order: items heading
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get orderItemsTitle;

  /// Order line: a counted item
  ///
  /// In en, this message translates to:
  /// **'{name} × {count}'**
  String itemCount(String name, String count);

  /// Order line: per-kg estimate
  ///
  /// In en, this message translates to:
  /// **'{name} · about {kg} kg'**
  String itemAboutKg(String name, String kg);

  /// Order card title with more items
  ///
  /// In en, this message translates to:
  /// **'{first} + {count} more'**
  String moreItems(String first, int count);

  /// Orders tab: active heading
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ordersActive;

  /// Orders tab: past heading
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get ordersPast;

  /// Orders tab error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your orders'**
  String get ordersLoadError;

  /// Order screen error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this order'**
  String get orderLoadError;

  /// Order screen: not found
  ///
  /// In en, this message translates to:
  /// **'This order isn’t available.'**
  String get orderNotFound;

  /// Past order tile; {date} formatted
  ///
  /// In en, this message translates to:
  /// **'Booked {date}'**
  String bookedOn(String date);

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusDeclined;

  /// Order status: the shop did not reply in time
  ///
  /// In en, this message translates to:
  /// **'No reply'**
  String get statusExpired;

  /// Order status: the shop has the items
  ///
  /// In en, this message translates to:
  /// **'With the shop'**
  String get statusReceived;

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// Order status: delivered / completed
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get statusCollected;

  /// Order status: no-show
  ///
  /// In en, this message translates to:
  /// **'Not dropped off'**
  String get statusNoShow;

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// Order status: disputed
  ///
  /// In en, this message translates to:
  /// **'Problem reported'**
  String get statusProblem;

  /// Order status
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// Order status: any other
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get statusUpdated;

  /// Booking: express choice title
  ///
  /// In en, this message translates to:
  /// **'Express'**
  String get expressOption;

  /// Booking: express choice detail
  ///
  /// In en, this message translates to:
  /// **'Ready sooner, {pct}% extra'**
  String expressDetail(int pct);

  /// Booking: under the ready date with express
  ///
  /// In en, this message translates to:
  /// **'Choose an earlier date. The shop confirms it when it accepts.'**
  String get expressNote;

  /// Bill line: express surcharge
  ///
  /// In en, this message translates to:
  /// **'Express (+{pct}%)'**
  String billExpress(int pct);

  /// Booking refused
  ///
  /// In en, this message translates to:
  /// **'Express isn’t available for these items any more. Turn it off and send again.'**
  String get bookNoExpress;

  /// Profile: saved addresses
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get savedAddresses;

  /// Address kind
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get addressHome;

  /// Address kind
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get addressOffice;

  /// Address kind
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get addressOther;

  /// Address sheet: name for an Other address
  ///
  /// In en, this message translates to:
  /// **'Name this place'**
  String get addressNameLabel;

  /// Address sheet: name hint
  ///
  /// In en, this message translates to:
  /// **'Mum’s place, hostel…'**
  String get addressNameHint;

  /// Address sheet: Other without a name
  ///
  /// In en, this message translates to:
  /// **'Give it a name, or choose Home or Office.'**
  String get addressNameError;

  /// Saved addresses: add
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addAddress;

  /// Saved addresses: edit sheet title
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get editAddress;

  /// Address sheet: save
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get saveAddress;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Address saved'**
  String get addressSaved;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Address deleted'**
  String get addressDeleted;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the address. Try again.'**
  String get addressSaveFailed;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete the address. Try again.'**
  String get addressDeleteFailed;

  /// Toast / note
  ///
  /// In en, this message translates to:
  /// **'You can save up to 10 addresses. Delete one first.'**
  String get addressLimit;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get deleteAddressTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'Orders you already booked keep their address.'**
  String get deleteAddressBody;

  /// Dialog confirm / delete button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAddressAction;

  /// Screen reader: delete a saved address
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteAddressNamed(String name);

  /// Screen reader: edit a saved address
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editAddressNamed(String name);

  /// Empty state
  ///
  /// In en, this message translates to:
  /// **'No saved addresses'**
  String get noAddressesTitle;

  /// Empty state
  ///
  /// In en, this message translates to:
  /// **'Save your home or office to book pickups faster.'**
  String get noAddressesBody;

  /// Saved addresses: privacy note
  ///
  /// In en, this message translates to:
  /// **'Only you see these. A shop sees an address only on an order you book with pickup.'**
  String get addressesPrivacy;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your addresses'**
  String get addressesLoadError;

  /// Booking: save the typed pickup address
  ///
  /// In en, this message translates to:
  /// **'Save this address for next time'**
  String get saveThisAddress;

  /// Booking: type a new pickup address
  ///
  /// In en, this message translates to:
  /// **'New address'**
  String get newAddress;

  /// Cancel sheet title
  ///
  /// In en, this message translates to:
  /// **'Why are you cancelling?'**
  String get cancelWhyTitle;

  /// Cancel sheet note
  ///
  /// In en, this message translates to:
  /// **'Free to cancel until the shop has your items. The shop sees your reason.'**
  String get cancelFreeNote;

  /// Cancel reason
  ///
  /// In en, this message translates to:
  /// **'I changed my mind'**
  String get cancelChangedMind;

  /// Cancel reason
  ///
  /// In en, this message translates to:
  /// **'I booked another shop'**
  String get cancelBookedElsewhere;

  /// Cancel reason
  ///
  /// In en, this message translates to:
  /// **'I picked the wrong items'**
  String get cancelWrongDetails;

  /// Cancel reason
  ///
  /// In en, this message translates to:
  /// **'The time doesn’t suit me'**
  String get cancelTimeDoesNotSuit;

  /// Cancel reason: free text
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get cancelOther;

  /// Cancel: free text hint
  ///
  /// In en, this message translates to:
  /// **'Tell the shop why'**
  String get cancelOtherHint;

  /// Cancel: nothing chosen
  ///
  /// In en, this message translates to:
  /// **'Choose a reason, or write one.'**
  String get cancelReasonError;

  /// Order: cancel button and sheet confirm
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get requestCancelled;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t cancel. Try again.'**
  String get cancelFailed;

  /// Shop details: owner sets the discount
  ///
  /// In en, this message translates to:
  /// **'App booking discount'**
  String get appDiscountLabel;

  /// Shop details: discount helper
  ///
  /// In en, this message translates to:
  /// **'Off orders booked in the Dwaartak app, 0–30%. Customers see it on your shop page. Your prices include GST.'**
  String get appDiscountHelper;

  /// Shop details: discount out of range
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 30.'**
  String get appDiscountError;

  /// Partner home: requests waiting for an answer
  ///
  /// In en, this message translates to:
  /// **'New requests'**
  String get newRequestsTitle;

  /// Request card: time left to answer
  ///
  /// In en, this message translates to:
  /// **'Reply within {minutes} min'**
  String replyWithinMinutes(int minutes);

  /// Request card: deadline; {time} formatted
  ///
  /// In en, this message translates to:
  /// **'Reply by {time}'**
  String replyByWhen(String time);

  /// Request card: deadline passed, about to expire
  ///
  /// In en, this message translates to:
  /// **'Closing now'**
  String get replyClosingNow;

  /// Request: accept
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptRequest;

  /// Request: decline
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineRequest;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Request accepted. The customer has been told.'**
  String get requestAcceptedToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Request declined. The customer has been told.'**
  String get requestDeclinedToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your answer. Try again.'**
  String get requestActionFailed;

  /// Toast: someone else answered / expired
  ///
  /// In en, this message translates to:
  /// **'This request was already answered, or it has closed.'**
  String get requestGone;

  /// Decline sheet title
  ///
  /// In en, this message translates to:
  /// **'Why can’t you take it?'**
  String get declineWhyTitle;

  /// Decline sheet note
  ///
  /// In en, this message translates to:
  /// **'The customer sees your reason.'**
  String get declineNote;

  /// Decline reason
  ///
  /// In en, this message translates to:
  /// **'Too busy right now'**
  String get declineTooBusy;

  /// Decline reason
  ///
  /// In en, this message translates to:
  /// **'We don’t do this work'**
  String get declineNotOffered;

  /// Decline reason
  ///
  /// In en, this message translates to:
  /// **'Too far for pickup'**
  String get declineOutsideArea;

  /// Decline reason
  ///
  /// In en, this message translates to:
  /// **'That time doesn’t work'**
  String get declineTimeUnavailable;

  /// Decline: own words hint
  ///
  /// In en, this message translates to:
  /// **'Tell the customer why'**
  String get declineOtherHint;

  /// Request: who booked
  ///
  /// In en, this message translates to:
  /// **'Customer: {name}'**
  String customerNamed(String name);

  /// Request: notes heading
  ///
  /// In en, this message translates to:
  /// **'Notes from the customer'**
  String get customerNotesTitle;

  /// Order declined / expired: search similar shops
  ///
  /// In en, this message translates to:
  /// **'Find another shop'**
  String get findAnotherShop;

  /// Notifications screen / bell tooltip
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Bell for screen readers
  ///
  /// In en, this message translates to:
  /// **'Notifications, {count} unread'**
  String notificationsUnread(int count);

  /// Empty state
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmptyTitle;

  /// Empty state
  ///
  /// In en, this message translates to:
  /// **'Updates about your orders show up here.'**
  String get notificationsEmptyBody;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load notifications'**
  String get notificationsLoadError;

  /// Notifications: action
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'New request {code}'**
  String notifNewRequest(String code);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{shop} accepted your request'**
  String notifRequestAccepted(String shop);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{shop} can’t take your request'**
  String notifRequestDeclined(String shop);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'No reply from {shop}'**
  String notifRequestExpired(String shop);

  /// Notification (shop)
  ///
  /// In en, this message translates to:
  /// **'Request {code} closed without a reply'**
  String notifRequestMissed(String code);

  /// Notification (shop)
  ///
  /// In en, this message translates to:
  /// **'The customer cancelled request {code}'**
  String notifRequestCancelled(String code);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{shop} cancelled order {code}'**
  String notifOrderCancelledByShop(String shop, String code);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{shop} has your items'**
  String notifItemsReceived(String shop);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'Order {code} is ready'**
  String notifOrderReady(String code);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'New message from {name}'**
  String notifChatMessage(String name);

  /// Notification of an unknown kind
  ///
  /// In en, this message translates to:
  /// **'You have an update'**
  String get notifOther;

  /// Shop page: open a chat before booking
  ///
  /// In en, this message translates to:
  /// **'Ask the shop'**
  String get askTheShop;

  /// Order: open the order chat
  ///
  /// In en, this message translates to:
  /// **'Chat with the shop'**
  String get chatWithShop;

  /// Shop request: open the order chat
  ///
  /// In en, this message translates to:
  /// **'Chat with the customer'**
  String get chatWithCustomer;

  /// Chats list title
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// Empty chats list
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get chatsEmptyTitle;

  /// Empty chats list (customer)
  ///
  /// In en, this message translates to:
  /// **'Ask a shop a question from its page, or chat about an order.'**
  String get chatsEmptyBodyCustomer;

  /// Empty chats list (shop)
  ///
  /// In en, this message translates to:
  /// **'Customers’ questions and order chats show up here.'**
  String get chatsEmptyBodyShop;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load chats'**
  String get chatsLoadError;

  /// Error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this chat'**
  String get chatLoadError;

  /// Chat subtitle: about an order
  ///
  /// In en, this message translates to:
  /// **'Order {code}'**
  String chatAboutOrder(String code);

  /// Chat subtitle: Ask the shop
  ///
  /// In en, this message translates to:
  /// **'Question before booking'**
  String get chatQuestion;

  /// Chat list: last message was a photo
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhotoPreview;

  /// Chat list: your last message
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String chatYouPrefix(String text);

  /// Chat list: unread marker (with a dot)
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get chatUnread;

  /// Chat input hint
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get chatHint;

  /// Chat: send button
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// Chat: photo button
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get chatAddPhoto;

  /// Chat: camera
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get chatTakePhoto;

  /// Chat: gallery
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chatChoosePhoto;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send. Try again.'**
  String get chatSendFailed;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'You’re sending too fast. Wait a minute.'**
  String get chatTooFast;

  /// Chat: closed note
  ///
  /// In en, this message translates to:
  /// **'This chat closed 7 days after the order ended.'**
  String get chatClosed;

  /// Chat: you blocked
  ///
  /// In en, this message translates to:
  /// **'You blocked this chat. Nobody can send messages.'**
  String get chatBlockedByMe;

  /// Chat: other side blocked
  ///
  /// In en, this message translates to:
  /// **'This chat is blocked. You can’t send messages.'**
  String get chatBlockedByOther;

  /// Chat menu
  ///
  /// In en, this message translates to:
  /// **'Block this chat'**
  String get chatBlock;

  /// Chat menu / banner
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get chatUnblock;

  /// Dialog
  ///
  /// In en, this message translates to:
  /// **'Block this chat?'**
  String get chatBlockTitle;

  /// Dialog body
  ///
  /// In en, this message translates to:
  /// **'Neither of you can send messages until you unblock it. Orders are not affected.'**
  String get chatBlockBody;

  /// Chat: overflow menu tooltip
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatMenu;

  /// Message action
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get chatReport;

  /// Report sheet title
  ///
  /// In en, this message translates to:
  /// **'What’s wrong with this message?'**
  String get chatReportTitle;

  /// Report sheet note
  ///
  /// In en, this message translates to:
  /// **'Dwaartak reads this chat to check. The other side isn’t told who reported.'**
  String get chatReportNote;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Rude or abusive'**
  String get chatReportAbusive;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Spam or advertising'**
  String get chatReportSpam;

  /// Report reason
  ///
  /// In en, this message translates to:
  /// **'Makes me feel unsafe'**
  String get chatReportUnsafe;

  /// Report reason (needs a note)
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get chatReportOther;

  /// Report: note hint
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened'**
  String get chatReportNoteHint;

  /// Report: other without note
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened (2 letters at least).'**
  String get chatReportNoteError;

  /// Report: submit
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get chatReportSend;

  /// Toast after report
  ///
  /// In en, this message translates to:
  /// **'Thanks. We’ll look into it.'**
  String get chatReported;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'You’ve already reported this message.'**
  String get chatReportedAlready;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Try again.'**
  String get chatReportFailed;

  /// Chat: the staff member's EMP ID under a shop message
  ///
  /// In en, this message translates to:
  /// **'{code}'**
  String chatStaffCode(String code);

  /// Chat: photo failed to load
  ///
  /// In en, this message translates to:
  /// **'Photo not available'**
  String get chatPhotoUnavailable;

  /// Chat: note at the top of a new chat
  ///
  /// In en, this message translates to:
  /// **'Phone numbers stay hidden. Keep chats about the work.'**
  String get chatPrivacy;

  /// Chats button for screen readers
  ///
  /// In en, this message translates to:
  /// **'Chats, {count} unread'**
  String chatsUnread(int count);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the chat. Try again.'**
  String get chatOpenFailed;

  /// Partner home: accepted orders, items not yet at the shop
  ///
  /// In en, this message translates to:
  /// **'Waiting for items'**
  String get toReceiveTitle;

  /// Partner home section
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgressTitle;

  /// Partner home section
  ///
  /// In en, this message translates to:
  /// **'Ready to collect'**
  String get readyToCollectTitle;

  /// Order action / counter title
  ///
  /// In en, this message translates to:
  /// **'Receive items'**
  String get receiveItems;

  /// Counter intro
  ///
  /// In en, this message translates to:
  /// **'Count or weigh what came in. The bill uses these numbers.'**
  String get receiveIntro;

  /// Counter: weighed amount
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get actualWeight;

  /// Counter: counted pieces
  ///
  /// In en, this message translates to:
  /// **'Pieces'**
  String get piecesLabel;

  /// Counter: tag on the item
  ///
  /// In en, this message translates to:
  /// **'Tag number'**
  String get tagNoLabel;

  /// Counter: price for an item priced at the shop
  ///
  /// In en, this message translates to:
  /// **'Price each'**
  String get priceEachLabel;

  /// Counter error
  ///
  /// In en, this message translates to:
  /// **'Enter a price for every item.'**
  String get priceMissing;

  /// Counter: the estimate; {amount} formatted
  ///
  /// In en, this message translates to:
  /// **'Estimate {amount}'**
  String estimateWas(String amount);

  /// Counter: total of the items
  ///
  /// In en, this message translates to:
  /// **'Final amount'**
  String get finalAmountLabel;

  /// Counter warning
  ///
  /// In en, this message translates to:
  /// **'This is more than 15% above the estimate. The customer approves it in the app before you start.'**
  String get overEstimateWarning;

  /// Counter: reason field
  ///
  /// In en, this message translates to:
  /// **'Why is it higher? (the customer reads this)'**
  String get overReasonLabel;

  /// Counter: reason hint
  ///
  /// In en, this message translates to:
  /// **'Heavier than expected, extra pieces…'**
  String get overReasonHint;

  /// Reason missing
  ///
  /// In en, this message translates to:
  /// **'Write a reason (2 letters at least).'**
  String get reasonRequiredError;

  /// Counter: add received photos
  ///
  /// In en, this message translates to:
  /// **'Photos of the items'**
  String get itemPhotos;

  /// Counter: add a damage photo
  ///
  /// In en, this message translates to:
  /// **'Photo of damage'**
  String get damagePhoto;

  /// Counter: photo note
  ///
  /// In en, this message translates to:
  /// **'Photos protect you and the customer: take them before you start.'**
  String get photosNote;

  /// Counter: photos added
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String photosCount(int count);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the photo. Try again.'**
  String get photoAddFailed;

  /// Counter: submit
  ///
  /// In en, this message translates to:
  /// **'Save and receive'**
  String get saveAndReceive;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Items received. The customer has been told.'**
  String get receivedToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Sent to the customer to approve.'**
  String get approvalSentToast;

  /// Shop order: approval pending; {amount} formatted
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer to approve {amount}'**
  String awaitingApproval(String amount);

  /// Order action
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get startWork;

  /// Order action
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get markReady;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Marked in progress.'**
  String get startedToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Marked ready. The customer has been told.'**
  String get readyToast;

  /// Order action
  ///
  /// In en, this message translates to:
  /// **'Change ready date'**
  String get changeReadyDate;

  /// Revise sheet title
  ///
  /// In en, this message translates to:
  /// **'New ready date'**
  String get newReadyDateTitle;

  /// Revise sheet: reason
  ///
  /// In en, this message translates to:
  /// **'Reason (the customer sees it)'**
  String get reviseReasonLabel;

  /// Revise sheet: hint
  ///
  /// In en, this message translates to:
  /// **'More work than expected, machine repair…'**
  String get reviseReasonHint;

  /// Revise sheet note
  ///
  /// In en, this message translates to:
  /// **'Changing the date counts against your on-time score.'**
  String get reviseNote;

  /// Revise sheet submit
  ///
  /// In en, this message translates to:
  /// **'Save new date'**
  String get saveNewDate;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Ready date changed. The customer has been told.'**
  String get revisedToast;

  /// Owner action
  ///
  /// In en, this message translates to:
  /// **'Undo last change'**
  String get undoLastChange;

  /// Undo sheet title
  ///
  /// In en, this message translates to:
  /// **'Undo the last change?'**
  String get undoTitle;

  /// Undo sheet body
  ///
  /// In en, this message translates to:
  /// **'The order goes back to “{status}”. Staff changes can be undone for 30 minutes.'**
  String undoBody(String status);

  /// Undo: reason field
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get undoReasonLabel;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Change undone.'**
  String get undoneToast;

  /// Order history heading
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// History line
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get eventCreated;

  /// History line
  ///
  /// In en, this message translates to:
  /// **'Ready date changed: {note}'**
  String eventDateRevised(String note);

  /// History line
  ///
  /// In en, this message translates to:
  /// **'Final amount set'**
  String get eventAmount;

  /// History line
  ///
  /// In en, this message translates to:
  /// **'Change undone: {note}'**
  String eventRevert(String note);

  /// History line with who did it (EMP ID)
  ///
  /// In en, this message translates to:
  /// **'{what} · {who}'**
  String eventBy(String what, String who);

  /// Order line: the item's tag
  ///
  /// In en, this message translates to:
  /// **'Tag {tag}'**
  String tagShort(String tag);

  /// Customer order: approval card title
  ///
  /// In en, this message translates to:
  /// **'Approve the final amount'**
  String get approveAmountTitle;

  /// Customer approval card
  ///
  /// In en, this message translates to:
  /// **'The shop’s final amount is {finalAmount}. The estimate was {estimate}.'**
  String approveAmountBody(String finalAmount, String estimate);

  /// Customer approval card
  ///
  /// In en, this message translates to:
  /// **'Shop’s reason: {reason}'**
  String approveReason(String reason);

  /// Customer approval card note
  ///
  /// In en, this message translates to:
  /// **'The shop starts once you approve. If you don’t agree, you can cancel for free.'**
  String get approveAmountNote;

  /// Customer approve button
  ///
  /// In en, this message translates to:
  /// **'Approve {amount}'**
  String approveAction(String amount);

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Approved. The shop can start.'**
  String get approvedToast;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t approve. Try again.'**
  String get approveFailed;

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'Approve the final amount for {code}'**
  String notifApproveAmount(String code);

  /// Notification (shop)
  ///
  /// In en, this message translates to:
  /// **'The customer approved the amount for {code}'**
  String notifAmountApproved(String code);

  /// Notification
  ///
  /// In en, this message translates to:
  /// **'{shop} changed the ready date for {code}'**
  String notifReadyDateRevised(String shop, String code);

  /// Order page: timeline heading
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// Order page: photos heading
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get orderPhotosTitle;

  /// Photo viewer counter
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String photoCounter(int current, int total);

  /// Screen reader: an order photo
  ///
  /// In en, this message translates to:
  /// **'Photo of your items'**
  String get photoOfItems;

  /// Screen reader: a damage photo
  ///
  /// In en, this message translates to:
  /// **'Photo of damage the shop noted'**
  String get photoOfDamage;

  /// Order page: damage notice
  ///
  /// In en, this message translates to:
  /// **'The shop noted damage when it received your items. See the photos.'**
  String get damageNoted;

  /// Timeline note when the ready date changed
  ///
  /// In en, this message translates to:
  /// **'Moved to {date}: {reason}'**
  String readyMoved(String date, String reason);

  /// Help sheet title
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get helpTitle;

  /// Help sheet option
  ///
  /// In en, this message translates to:
  /// **'Report a problem to Dwaartak'**
  String get helpReport;

  /// Help sheet option detail
  ///
  /// In en, this message translates to:
  /// **'Dwaartak support looks into it. The shop isn’t shown your report.'**
  String get helpReportBody;

  /// Help sheet: chat option detail
  ///
  /// In en, this message translates to:
  /// **'Ask about the time, the items or the bill.'**
  String get helpChatBody;

  /// Report form title
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get issueTitle;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'It’s late'**
  String get issueLate;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'Poor work or fit'**
  String get issuePoorWork;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'Something was damaged'**
  String get issueDamaged;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'I was charged too much'**
  String get issueOvercharged;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'Something is missing'**
  String get issueLostItem;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'The shop didn’t come or was closed'**
  String get issueNoShow;

  /// Issue reason
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get issueOther;

  /// Report form: note
  ///
  /// In en, this message translates to:
  /// **'Tell us more'**
  String get issueNoteLabel;

  /// Report form: note hint
  ///
  /// In en, this message translates to:
  /// **'What happened, and when?'**
  String get issueNoteHint;

  /// Report form: add photo
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get issueAddPhoto;

  /// Report form: photo limit
  ///
  /// In en, this message translates to:
  /// **'Up to 3 photos.'**
  String get issuePhotosNote;

  /// Report form: submit
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get issueSend;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Thanks. Dwaartak support will look into it.'**
  String get issueSent;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'You already have an open report for this order.'**
  String get issueAlreadyOpen;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send the report. Try again.'**
  String get issueFailed;

  /// Report form: no reason
  ///
  /// In en, this message translates to:
  /// **'Choose what went wrong.'**
  String get issueReasonError;

  /// Order page: the customer's report
  ///
  /// In en, this message translates to:
  /// **'Your report'**
  String get yourReportTitle;

  /// Report status
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get issueOpen;

  /// Report status
  ///
  /// In en, this message translates to:
  /// **'Being looked at'**
  String get issueInReview;

  /// Report status
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get issueResolved;

  /// Report: support's answer
  ///
  /// In en, this message translates to:
  /// **'Dwaartak: {answer}'**
  String issueAnswer(String answer);

  /// What to pay: note
  ///
  /// In en, this message translates to:
  /// **'The money goes straight to the shop, not through Dwaartak.'**
  String get payDirectNote;

  /// What to pay: open the UPI app
  ///
  /// In en, this message translates to:
  /// **'Pay the shop by UPI'**
  String get payByUpi;

  /// What to pay: UPI ID label
  ///
  /// In en, this message translates to:
  /// **'Shop’s UPI ID'**
  String get upiIdLabel;

  /// What to pay: copy
  ///
  /// In en, this message translates to:
  /// **'Copy UPI ID'**
  String get copyUpi;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'UPI ID copied'**
  String get upiCopied;

  /// What to pay: no UPI
  ///
  /// In en, this message translates to:
  /// **'This shop hasn’t added a UPI ID. Pay in cash at the shop.'**
  String get upiNotSet;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'No UPI app found. Copy the UPI ID and pay from your UPI app.'**
  String get upiOpenFailed;

  /// What to pay: before receipt
  ///
  /// In en, this message translates to:
  /// **'You pay once the shop has your items and confirms the amount.'**
  String get payAfterReceive;

  /// Order: what was paid
  ///
  /// In en, this message translates to:
  /// **'Paid {amount} · {mode}'**
  String paidLine(String amount, String mode);

  /// Payment mode
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get modeCash;

  /// Payment mode
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get modeUpi;

  /// Payment mode
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get modeOther;

  /// Customer: collected order card
  ///
  /// In en, this message translates to:
  /// **'Did you get everything?'**
  String get collectedTitle;

  /// Customer: collected order card body
  ///
  /// In en, this message translates to:
  /// **'Confirm, or tell us if something’s wrong. The order closes by itself 3 days after collection.'**
  String get collectedBody;

  /// Customer: confirm
  ///
  /// In en, this message translates to:
  /// **'Yes, I got everything'**
  String get confirmCollected;

  /// Customer: report after collection
  ///
  /// In en, this message translates to:
  /// **'Something’s wrong'**
  String get collectedProblem;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Thanks! The order is complete.'**
  String get confirmedToast;

  /// Customer: disputed order
  ///
  /// In en, this message translates to:
  /// **'You reported a problem. Dwaartak is looking into it.'**
  String get disputedBody;

  /// Shop: ready order action
  ///
  /// In en, this message translates to:
  /// **'Hand over'**
  String get handOver;

  /// Shop: hand-over sheet title
  ///
  /// In en, this message translates to:
  /// **'Hand over the items'**
  String get handOverSheetTitle;

  /// Shop: hand-over amount
  ///
  /// In en, this message translates to:
  /// **'Amount collected'**
  String get amountCollected;

  /// Shop: hand-over payment mode
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paidBy;

  /// Shop: hand-over note
  ///
  /// In en, this message translates to:
  /// **'The customer pays you directly. Dwaartak records the amount for your monthly statement.'**
  String get handOverNote;

  /// Shop: hand-over submit
  ///
  /// In en, this message translates to:
  /// **'Save and hand over'**
  String get handOverSave;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Handed over. The customer can confirm in the app.'**
  String get handedOverToast;

  /// Shop: hand-over amount missing
  ///
  /// In en, this message translates to:
  /// **'Enter the amount collected.'**
  String get amountError;

  /// Shop: hand-over amount differs
  ///
  /// In en, this message translates to:
  /// **'This is different from the bill ({bill}).'**
  String amountDiffers(String bill);

  /// Address: take the phone's exact spot
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useCurrentLocation;

  /// Address: spot saved
  ///
  /// In en, this message translates to:
  /// **'Exact location added'**
  String get locationAdded;

  /// Address: drop the spot
  ///
  /// In en, this message translates to:
  /// **'Remove location'**
  String get removeLocation;

  /// Address: explains the spot
  ///
  /// In en, this message translates to:
  /// **'Stand at the address, then tap. The shop gets a Google Maps link to this spot. Still type the flat number and a landmark.'**
  String get locationHelp;

  /// Address: permission denied
  ///
  /// In en, this message translates to:
  /// **'Allow location for Dwaartak to add your exact spot.'**
  String get locationAllowExact;

  /// Address: only approximate
  ///
  /// In en, this message translates to:
  /// **'Turn on Precise location for Dwaartak to add your exact spot.'**
  String get locationNeedPrecise;

  /// Address: no fix
  ///
  /// In en, this message translates to:
  /// **'Couldn’t get your location. Try again near a window, or just type the address.'**
  String get locationTryAgain;

  /// Shop: the order has a pin
  ///
  /// In en, this message translates to:
  /// **'Exact pickup spot'**
  String get pickupSpot;

  /// Admin nav: shop complaints, order problems, reported chats
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// Admin dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Orders today'**
  String get dashOrdersToday;

  /// Admin dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Orders this month'**
  String get dashOrdersMonth;

  /// Admin dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Active orders'**
  String get dashOrdersActive;

  /// Admin dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Order problems'**
  String get dashIssues;

  /// Admin dashboard tile
  ///
  /// In en, this message translates to:
  /// **'Reported chats'**
  String get dashChatReports;

  /// Admin orders search
  ///
  /// In en, this message translates to:
  /// **'Order code, shop, customer name or mobile'**
  String get ordersSearchHint;

  /// Admin orders filter
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// Admin orders filter
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get filterActive;

  /// Admin orders filter
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filterDone;

  /// Admin orders filter / badge
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get filterProblem;

  /// Admin reports tab
  ///
  /// In en, this message translates to:
  /// **'Shop complaints'**
  String get tabShopComplaints;

  /// Admin reports tab
  ///
  /// In en, this message translates to:
  /// **'Order problems'**
  String get tabOrderProblems;

  /// Admin reports tab
  ///
  /// In en, this message translates to:
  /// **'Reported chats'**
  String get tabReportedChats;

  /// Admin: open an order
  ///
  /// In en, this message translates to:
  /// **'Open order'**
  String get openOrder;

  /// Admin: resolve a problem report
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get issueResolve;

  /// Admin: resolve dialog title
  ///
  /// In en, this message translates to:
  /// **'Answer the customer'**
  String get issueResolveTitle;

  /// Admin: resolve dialog body
  ///
  /// In en, this message translates to:
  /// **'The customer sees your answer. An order on hold is completed.'**
  String get issueResolveBody;

  /// Admin: problem report action
  ///
  /// In en, this message translates to:
  /// **'Mark as being looked at'**
  String get issueReview;

  /// Admin: a disputed order
  ///
  /// In en, this message translates to:
  /// **'On hold until resolved'**
  String get orderOnHold;

  /// Admin: who reported a chat message
  ///
  /// In en, this message translates to:
  /// **'Reported by the customer'**
  String get reportedByCustomer;

  /// Admin: who reported a chat message
  ///
  /// In en, this message translates to:
  /// **'Reported by the shop'**
  String get reportedByShop;

  /// Admin: open the reported chat
  ///
  /// In en, this message translates to:
  /// **'Show the chat'**
  String get showChat;

  /// Admin: chat title
  ///
  /// In en, this message translates to:
  /// **'{shop} and {customer}'**
  String chatBetween(String shop, String customer);

  /// Admin chat: a shop message with the staff EMP ID
  ///
  /// In en, this message translates to:
  /// **'Shop · {code}'**
  String fromShopCode(String code);

  /// Admin chat: a customer message
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get fromCustomer;

  /// Admin shop page
  ///
  /// In en, this message translates to:
  /// **'App discount: {pct}%'**
  String discountLine(int pct);

  /// Admin shop page action
  ///
  /// In en, this message translates to:
  /// **'Change discount'**
  String get changeDiscount;

  /// Admin: discount field
  ///
  /// In en, this message translates to:
  /// **'Discount (0–30 %)'**
  String get fieldDiscount;

  /// Admin commission table
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get colShop;

  /// Admin commission table: total row
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// Admin: month back
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// Admin: month forward
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// Profile (customer mode): open the shop side
  ///
  /// In en, this message translates to:
  /// **'Switch to shop mode'**
  String get switchToShop;

  /// Profile: how many shops the person works at
  ///
  /// In en, this message translates to:
  /// **'{count} shops'**
  String switchToShopMany(int count);

  /// Profile (shop mode): open the customer side
  ///
  /// In en, this message translates to:
  /// **'Switch to customer mode'**
  String get switchToCustomer;

  /// Profile (shop mode): switch detail
  ///
  /// In en, this message translates to:
  /// **'Book and track your own orders'**
  String get switchToCustomerSub;

  /// Profile (customer mode, no shop): start shop mode
  ///
  /// In en, this message translates to:
  /// **'Register your shop'**
  String get registerYourShop;

  /// Profile: register / join a shop detail
  ///
  /// In en, this message translates to:
  /// **'Own or work at a shop? Get orders on Dwaartak.'**
  String get registerYourShopSub;

  /// Shop setup start: leave shop mode
  ///
  /// In en, this message translates to:
  /// **'Back to customer mode'**
  String get backToCustomer;

  /// Toast after switching to shop mode
  ///
  /// In en, this message translates to:
  /// **'Shop mode'**
  String get modeSwitchedShop;

  /// Toast after switching to customer mode
  ///
  /// In en, this message translates to:
  /// **'Customer mode'**
  String get modeSwitchedCustomer;

  /// Profile switch tile: unread notifications waiting in the other mode
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String modeUnread(int count);

  /// Shop tab / screen: Dwaartak's monthly fee
  ///
  /// In en, this message translates to:
  /// **'Monthly fee'**
  String get feeTitle;

  /// Monthly fee screen intro
  ///
  /// In en, this message translates to:
  /// **'{fee} a month, with no commission on your orders. The month your shop goes live is free.'**
  String feeIntro(String fee);

  /// Shop tab: fee owed
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String feeSummaryDue(String amount);

  /// Shop tab: no fee owed
  ///
  /// In en, this message translates to:
  /// **'All paid'**
  String get feeAllPaid;

  /// Shop tab: fee not started yet
  ///
  /// In en, this message translates to:
  /// **'Starts the month after you go live'**
  String get feeNotStarted;

  /// Monthly fee screen: no billable months
  ///
  /// In en, this message translates to:
  /// **'Nothing to pay yet. Your fee starts the month after your shop goes live.'**
  String get feeNone;

  /// Fee month status
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get feeStatusDue;

  /// Fee month status
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get feeStatusPaid;

  /// Fee month status: Dwaartak let it go
  ///
  /// In en, this message translates to:
  /// **'Waived'**
  String get feeStatusWaived;

  /// Monthly fee: pay button
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} by UPI'**
  String feePayUpi(String amount);

  /// Monthly fee: after paying
  ///
  /// In en, this message translates to:
  /// **'Dwaartak marks it paid when the money arrives, usually within a day.'**
  String get feePayNote;

  /// Monthly fee: no UPI ID set yet
  ///
  /// In en, this message translates to:
  /// **'Dwaartak will tell you how to pay.'**
  String get feeNoUpi;

  /// Monthly fee load error
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your monthly fee. Check your connection and try again.'**
  String get feeLoadError;

  /// UPI payment note sent to the bank (shop code + month)
  ///
  /// In en, this message translates to:
  /// **'Dwaartak fee {shop} {month}'**
  String feeUpiNote(String shop, String month);

  /// Admin nav: shops' monthly fees
  ///
  /// In en, this message translates to:
  /// **'Monthly fees'**
  String get navFees;

  /// Admin fees page note
  ///
  /// In en, this message translates to:
  /// **'₹99 a month per shop, from the month after it goes live. Mark a month paid when the money arrives; nothing happens automatically when it’s unpaid.'**
  String get feesNote;

  /// Admin fees: month summary
  ///
  /// In en, this message translates to:
  /// **'{paid} paid · {due} due · {waived} waived'**
  String feesSummary(int paid, int due, int waived);

  /// Admin: record a fee payment
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get feeMarkPaid;

  /// Admin: let a month's fee go
  ///
  /// In en, this message translates to:
  /// **'Waive'**
  String get feeWaive;

  /// Admin: undo paid/waived
  ///
  /// In en, this message translates to:
  /// **'Mark due again'**
  String get feeMarkDue;

  /// Admin: payment method question
  ///
  /// In en, this message translates to:
  /// **'How was it paid?'**
  String get feeHowPaid;

  /// Payment method
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get feeMethodUpi;

  /// Payment method
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get feeMethodCash;

  /// Payment method
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get feeMethodOther;

  /// Admin: reason prompt when marking paid
  ///
  /// In en, this message translates to:
  /// **'Write the UPI reference or who collected it.'**
  String get feeReasonPaid;

  /// Admin shop page: this month's fee
  ///
  /// In en, this message translates to:
  /// **'Monthly fee: {status}'**
  String shopFeeLine(String status);

  /// Register / booking settings: shop kind question
  ///
  /// In en, this message translates to:
  /// **'What kind of shop is it?'**
  String get shopKindLabel;

  /// Kind of shop
  ///
  /// In en, this message translates to:
  /// **'Hair salon'**
  String get shopKindHairSalon;

  /// Kind of shop
  ///
  /// In en, this message translates to:
  /// **'Beauty parlour'**
  String get shopKindBeautyParlour;

  /// Kind of shop (hidden while only salons are shown)
  ///
  /// In en, this message translates to:
  /// **'Tailor or laundry'**
  String get shopKindTailor;

  /// Register: no shop kind chosen
  ///
  /// In en, this message translates to:
  /// **'Choose what kind of shop it is.'**
  String get shopKindError;

  /// Register: women / men / unisex question
  ///
  /// In en, this message translates to:
  /// **'Who do you serve?'**
  String get whoYouServe;

  /// Register: nobody chosen
  ///
  /// In en, this message translates to:
  /// **'Choose who you serve.'**
  String get serveError;

  /// Salon service / shop for women and men
  ///
  /// In en, this message translates to:
  /// **'Unisex'**
  String get audienceUnisex;

  /// Service form: women / men / unisex
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get audienceLabel;

  /// Service form: salon menu templates
  ///
  /// In en, this message translates to:
  /// **'Common services'**
  String get serviceTemplatesLabel;

  /// Service form: templates helper
  ///
  /// In en, this message translates to:
  /// **'Tap one to fill in the name, time and who it’s for. You can change everything.'**
  String get serviceTemplatesHelper;

  /// Service form: description field
  ///
  /// In en, this message translates to:
  /// **'What’s included'**
  String get serviceDescriptionLabel;

  /// Service form: description helper
  ///
  /// In en, this message translates to:
  /// **'Customers read this before they book. Optional.'**
  String get serviceDescriptionHelper;

  /// Service form: duration
  ///
  /// In en, this message translates to:
  /// **'How long it takes'**
  String get durationLabel;

  /// Service form: duration helper
  ///
  /// In en, this message translates to:
  /// **'Customers can only book a time when you’re open for the whole service.'**
  String get durationHelper;

  /// Length of a salon service under an hour
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// Length in whole hours
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String hoursShort(int hours);

  /// Length over an hour: '1 h 45 min'
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String hoursMinutesShort(int hours, int minutes);

  /// Stepper button
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes less'**
  String minutesLess(int minutes);

  /// Stepper button
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes more'**
  String minutesMore(int minutes);

  /// Stepper button
  ///
  /// In en, this message translates to:
  /// **'One seat fewer'**
  String get seatFewer;

  /// Stepper button
  ///
  /// In en, this message translates to:
  /// **'One seat more'**
  String get seatMore;

  /// Shop tab row and screen title
  ///
  /// In en, this message translates to:
  /// **'Booking settings'**
  String get bookingSettingsTitle;

  /// Booking settings intro
  ///
  /// In en, this message translates to:
  /// **'How customers book a time with you.'**
  String get bookingSettingsBody;

  /// Shop tab: booking settings summary
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, =1{1 seat} other{{seats} seats}} · every {minutes} min'**
  String bookingSettingsSummary(int seats, int minutes);

  /// Booking settings: capacity
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get seatsLabel;

  /// Booking settings: seats helper
  ///
  /// In en, this message translates to:
  /// **'How many customers you can serve at the same time.'**
  String get seatsHelper;

  /// Booking settings: slot interval
  ///
  /// In en, this message translates to:
  /// **'Start times every'**
  String get slotStepLabel;

  /// Booking settings: slot interval helper
  ///
  /// In en, this message translates to:
  /// **'Customers can start a booking at these times, counted from opening.'**
  String get slotStepHelper;

  /// Booking settings: a different interval
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get slotStepOther;

  /// Booking settings: preview of start times
  ///
  /// In en, this message translates to:
  /// **'Customers will see'**
  String get slotPreviewLabel;

  /// Booking settings: no hours yet
  ///
  /// In en, this message translates to:
  /// **'Set your opening hours to see the times.'**
  String get slotPreviewNoHours;

  /// Toast
  ///
  /// In en, this message translates to:
  /// **'Booking settings saved.'**
  String get bookingSettingsSaved;

  /// Admin: shop kind label / filter
  ///
  /// In en, this message translates to:
  /// **'Kind of shop'**
  String get adminShopKind;

  /// Admin: shop kind filter
  ///
  /// In en, this message translates to:
  /// **'All kinds'**
  String get adminAllKinds;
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
