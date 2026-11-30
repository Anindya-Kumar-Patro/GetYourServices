// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get home => 'होम';

  @override
  String get search => 'खोजें';

  @override
  String get orders => 'ऑर्डर';

  @override
  String get profile => 'प्रोफ़ाइल';

  @override
  String get back => 'वापस';

  @override
  String get close => 'बंद करें';

  @override
  String get seeAll => 'सब देखें';

  @override
  String get notifications => 'सूचनाएँ';

  @override
  String get verified => 'सत्यापित';

  @override
  String get bookVisit => 'विज़िट बुक करें';

  @override
  String get sendQuote => 'कोटेशन भेजें';

  @override
  String get cancelOrder => 'ऑर्डर रद्द करें';

  @override
  String get keepOrder => 'ऑर्डर रखें';

  @override
  String get addPhoto => 'फ़ोटो जोड़ें';

  @override
  String get callShop => 'दुकान को कॉल करें';

  @override
  String get whatsappShop => 'दुकान को व्हाट्सऐप करें';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get undo => 'वापस लें';

  @override
  String get getHelp => 'इस ऑर्डर में मदद लें';

  @override
  String get statusWord => 'स्थिति';

  @override
  String get inProgress => 'काम चल रहा है';

  @override
  String get statusRequested => 'अनुरोध किया';

  @override
  String get statusReady => 'तैयार';

  @override
  String get revised => 'बदला गया';

  @override
  String get payAtShop => 'दुकान पर भुगतान';

  @override
  String get chooseArea => 'अपना इलाका चुनें';

  @override
  String get areaSheetTitle => 'आपका इलाका';

  @override
  String get areaSearch => 'इलाका या PIN खोजें';

  @override
  String get areaNoResults => 'कोई इलाका नहीं मिला। पास का इलाका या PIN आज़माएँ।';

  @override
  String get fieldName => 'आपका नाम';

  @override
  String get fieldPhone => 'मोबाइल नंबर';

  @override
  String get fieldPhoneError => '10 अंकों का मोबाइल नंबर डालें।';

  @override
  String get otpError => 'कोड गलत है। SMS देखकर फिर कोशिश करें।';

  @override
  String get emptyOrdersTitle => 'अभी कोई ऑर्डर नहीं';

  @override
  String get emptyOrdersBody => 'किसी दुकान पर विज़िट बुक करें, आपका ऑर्डर यहाँ दिखेगा।';

  @override
  String get findShop => 'दुकान खोजें';

  @override
  String get errorTitle => 'दुकानें लोड नहीं हुईं';

  @override
  String get errorBody => 'कनेक्शन जाँचकर फिर कोशिश करें। आपकी सेव जानकारी सुरक्षित है।';

  @override
  String get offline => 'आप ऑफ़लाइन हैं। सेव की गई जानकारी दिखा रहे हैं।';

  @override
  String get loadingShops => 'दुकानें लोड हो रही हैं';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsHelp => 'मदद';

  @override
  String get logout => 'लॉग आउट';

  @override
  String get removeOne => 'एक कम करें';

  @override
  String get addOne => 'एक जोड़ें';

  @override
  String get closePhotos => 'फ़ोटो बंद करें';

  @override
  String get noPhotos => 'अभी कोई फ़ोटो नहीं';

  @override
  String get unitIn => 'इंच';

  @override
  String get unitCm => 'सेमी';

  @override
  String get kgUnit => 'कि.ग्रा';

  @override
  String get today => 'आज';

  @override
  String get tomorrow => 'कल';

  @override
  String readyBy(String date) {
    return '$date तक तैयार';
  }

  @override
  String fromPrice(String price) {
    return '$price से';
  }

  @override
  String perKg(String price) {
    return '$price/कि.ग्रा';
  }

  @override
  String stepOfTotal(int step, int total) {
    return '$total में से चरण $step';
  }

  @override
  String ratedOutOf5(String rating) {
    return '5 में से $rating रेटिंग';
  }

  @override
  String otpSentTo(String phone) {
    return '$phone पर भेजा गया 6 अंकों का कोड डालें';
  }

  @override
  String morePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count और फ़ोटो');
    return '$_temp0';
  }

  @override
  String get readyToday => 'आज तैयार';

  @override
  String get readyTomorrow => 'कल तैयार';
}
