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
  /// **'Enter a 10-digit mobile number.'**
  String get fieldPhoneError;

  /// Wrong one-time code
  ///
  /// In en, this message translates to:
  /// **'That code is wrong. Check the SMS and try again.'**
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
  /// **'Enter the 6-digit code sent to {phone}'**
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
