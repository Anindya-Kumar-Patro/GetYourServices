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
  String get fieldPhoneError => 'Enter a 10-digit mobile number.';

  @override
  String get otpError => 'That code is wrong. Check the SMS and try again.';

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
    return 'Enter the 6-digit code sent to $phone';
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
}
