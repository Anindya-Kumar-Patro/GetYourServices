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
  String get fieldPhoneError => '6, 7, 8 या 9 से शुरू होने वाला 10 अंकों का मोबाइल नंबर डालें।';

  @override
  String get otpError => 'कोड गलत है या उसका समय खत्म हो गया। WhatsApp देखकर फिर कोशिश करें।';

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
    return 'WhatsApp पर $phone को भेजा गया 6 अंकों का कोड डालें';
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

  @override
  String get chooseLanguage => 'भाषा चुनें';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get changeLaterHint => 'इसे बाद में प्रोफ़ाइल में बदल सकते हैं।';

  @override
  String get shop => 'दुकान';

  @override
  String get customerHomeTitle => 'आपके पास की दुकानें जल्द आ रही हैं';

  @override
  String get customerHomeBody => 'हम आपके इलाके के दर्ज़ी, लॉन्ड्री और कपड़े की दुकानें जोड़ रहे हैं। जल्द फिर देखें।';

  @override
  String get partnerHomeTitle => 'अभी कोई अनुरोध नहीं';

  @override
  String get partnerHomeBody => 'कोई ग्राहक विज़िट बुक करेगा तो यहाँ दिखेगा।';

  @override
  String get comingSoon => 'जल्द आ रहा है';

  @override
  String get maintenanceTitle => 'हम कुछ सुधार कर रहे हैं';

  @override
  String get maintenanceBody => 'ऐप जल्द वापस आएगा। आपके ऑर्डर और सेव जानकारी सुरक्षित हैं।';

  @override
  String get updateTitle => 'अपडेट ज़रूरी है';

  @override
  String get updateBody => 'यह वर्ज़न पुराना है। आगे बढ़ने के लिए Play Store से अपडेट करें।';

  @override
  String get updateAction => 'अपडेट करें';

  @override
  String get signInTitle => 'अपने मोबाइल नंबर से साइन इन करें';

  @override
  String get signInBody => 'हम WhatsApp पर 6 अंकों का कोड भेजेंगे।';

  @override
  String get phoneHint => '10 अंकों का नंबर';

  @override
  String get sendCodeWhatsApp => 'WhatsApp पर कोड भेजें';

  @override
  String get termsNotice => 'आगे बढ़कर आप द्वारतक की शर्तों और गोपनीयता नीति से सहमत होते हैं।';

  @override
  String get otpTitle => 'कोड डालें';

  @override
  String get otpSemantic => '6 अंकों का कोड';

  @override
  String resendIn(int seconds) {
    return '$seconds सेकंड बाद कोड दोबारा भेजें';
  }

  @override
  String get resendCode => 'कोड दोबारा भेजें';

  @override
  String get codeResent => 'WhatsApp पर नया कोड भेजा गया।';

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get verifyCode => 'पुष्टि करें';

  @override
  String get tooManyTries => 'बहुत बार कोशिश हुई। एक मिनट रुककर फिर कोशिश करें।';

  @override
  String get whatsappUnavailable => 'अभी WhatsApp कोड नहीं भेजे जा सकते। बाद में फिर कोशिश करें।';

  @override
  String get somethingWrong => 'कुछ गड़बड़ हुई। फिर कोशिश करें।';

  @override
  String get setupTitle => 'अपने बारे में बताएं';

  @override
  String get setupBody => 'दुकानें आपके ऑर्डर पर आपका नाम देखेंगी।';

  @override
  String get nameError => 'अपना नाम लिखें।';

  @override
  String get areaError => 'अपना इलाका चुनें।';

  @override
  String get whatsappConsent => 'मुझे WhatsApp पर ऑर्डर अपडेट भेजें';

  @override
  String get whatsappConsentHelper => 'आप इसे कभी भी प्रोफ़ाइल में बंद कर सकते हैं।';

  @override
  String get joinShopTitle => 'अपनी दुकान से जुड़ें';

  @override
  String get joinShopBody => 'दुकान के मालिक से 8 अक्षरों का आमंत्रण कोड लें। यह सिर्फ़ इसी मोबाइल नंबर पर चलता है।';

  @override
  String get inviteCodeLabel => 'आमंत्रण कोड';

  @override
  String get inviteCodeError => 'यह कोड इस नंबर के लिए सही नहीं है। मालिक से नया कोड लें।';

  @override
  String get joinShop => 'दुकान से जुड़ें';

  @override
  String get registerShopSoon => 'आपकी दुकान है? नई दुकान का पंजीकरण अगले अपडेट में शुरू होगा।';

  @override
  String get signOutConfirmTitle => 'लॉग आउट करें?';

  @override
  String get signOutConfirmBody => 'दोबारा साइन इन के लिए WhatsApp कोड चाहिए होगा।';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get deleteAccount => 'अकाउंट डिलीट करें';

  @override
  String get deleteConfirmTitle => 'अपना अकाउंट डिलीट करें?';

  @override
  String get deleteConfirmBody =>
      '24 घंटे बाद आपकी प्रोफ़ाइल, परिवार और नाप डिलीट हो जाएंगे। तब तक आप रद्द कर सकते हैं।';

  @override
  String get deleteScheduled => '24 घंटे में आपका अकाउंट डिलीट हो जाएगा।';

  @override
  String get deleteBlockedOrders => 'आपके ऑर्डर चल रहे हैं। पहले उन्हें पूरा या रद्द करें।';

  @override
  String get deleteBlockedShop => 'आप एक दुकान के मालिक हैं। पहले दुकान बंद या ट्रांसफ़र करें (सहायता से संपर्क करें)।';

  @override
  String get keepAccount => 'मेरा अकाउंट रखें';

  @override
  String get deletionCancelled => 'आपका अकाउंट डिलीट नहीं होगा।';

  @override
  String get profileLoadError => 'आपकी प्रोफ़ाइल लोड नहीं हुई। कनेक्शन जांचकर फिर कोशिश करें।';

  @override
  String get brandName => 'द्वारतक';

  @override
  String get brandTagline => 'ज़िंदगी को आसान बनाते हैं।';

  @override
  String get continueWithGoogle => 'Google से जारी रखें';

  @override
  String get signInOr => 'या';

  @override
  String get googleSignInError =>
      'Google से साइन इन नहीं हो सका। फिर से कोशिश करें, या अपना मोबाइल नंबर इस्तेमाल करें।';

  @override
  String get confirmPhoneTitle => 'अपना मोबाइल पक्का करें';

  @override
  String get confirmPhoneBody =>
      'दुकानें ऑर्डर की जानकारी इसी नंबर पर भेजती हैं। हम WhatsApp पर 6 अंकों का कोड भेजेंगे।';

  @override
  String get phoneInUseTitle => 'इस नंबर पर पहले से एक द्वारतक खाता है';

  @override
  String get phoneInUseBody =>
      'WhatsApp कोड से पुष्टि करें, हम उसी खाते में Google जोड़ देंगे। आपके ऑर्डर और नाप उसी में रहेंगे।';

  @override
  String get useExistingAccount => 'पुष्टि करें और Google जोड़ें';

  @override
  String get useDifferentNumber => 'दूसरा नंबर इस्तेमाल करें';

  @override
  String get linkGoogleNote => 'इस कोड के बाद आपके खाते में Google जुड़ जाएगा।';

  @override
  String get googleLinked => 'Google जुड़ गया। अगली बार किसी भी तरह साइन इन करें।';

  @override
  String get googleLinkFailed => 'साइन इन हो गया। Google नहीं जुड़ सका, अगली बार मोबाइल से साइन इन करें।';

  @override
  String get homeSearchHint => 'दर्ज़ी, लॉन्ड्री, जूता धुलाई खोजें…';

  @override
  String get moreCategories => 'और';

  @override
  String get allServicesTitle => 'सभी सेवाएँ';

  @override
  String get shopsNearYou => 'आपके पास की दुकानें';

  @override
  String get useMyLocation => 'मेरी मौजूदा लोकेशन इस्तेमाल करें';

  @override
  String get findingArea => 'आपका इलाका ढूँढ रहे हैं…';

  @override
  String get locationDenied => 'द्वारतक के लिए लोकेशन बंद है। इलाका चुनें, या सेटिंग्स में अनुमति दें।';

  @override
  String get locationServiceOff => 'आपके फ़ोन में लोकेशन बंद है।';

  @override
  String get openSettings => 'सेटिंग्स खोलें';

  @override
  String get outsideCity => 'आप भुवनेश्वर से बाहर लगते हैं। दुकानें देखने के लिए इलाका चुनें।';

  @override
  String get locationUnavailable => 'आपकी लोकेशन नहीं मिली। इसके बजाय इलाका चुनें।';

  @override
  String areaDetected(String area) {
    return '$area के पास की दुकानें दिखा रहे हैं';
  }

  @override
  String distanceKm(String km) {
    return '$km कि.मी.';
  }

  @override
  String distanceM(String m) {
    return '$m मी.';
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
  String get newOnDwaartak => 'द्वारतक पर नया';

  @override
  String onTimePct(int pct) {
    return '$pct% समय पर';
  }

  @override
  String replyStats(int pct, int minutes) {
    return '$pct% को जवाब · आमतौर पर $minutes मिनट में';
  }

  @override
  String replyRateOnly(int pct) {
    return '$pct% को जवाब';
  }

  @override
  String get closedNow => 'अभी बंद';

  @override
  String get notTakingRequests => 'अनुरोध नहीं ले रहे';

  @override
  String get womenTailorsVerified => 'महिला दर्ज़ी · सत्यापित';

  @override
  String get noShopsTitle => 'यहाँ अभी कोई दुकान नहीं';

  @override
  String get noShopsBody => 'दूसरा इलाका या सेवा आज़माएँ।';

  @override
  String noSearchResults(String query) {
    return '“$query” से कोई दुकान मेल नहीं खाती';
  }

  @override
  String get noSearchResultsBody => 'छोटा शब्द आज़माएँ, जैसे “ब्लाउज़” या “ड्राई क्लीन”।';

  @override
  String get shopsLoadError => 'दुकानें लोड नहीं हुईं';

  @override
  String get shopsLoadErrorBody => 'कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get clearSearch => 'खोज साफ़ करें';

  @override
  String get chooseAreaToBrowse => 'पास की दुकानें देखने के लिए अपना इलाका चुनें।';

  @override
  String get sortTitle => 'इसके अनुसार क्रम';

  @override
  String sortChip(String sort) {
    return 'क्रम: $sort';
  }

  @override
  String get sortRecommended => 'सुझाए गए';

  @override
  String get sortNearest => 'सबसे पास';

  @override
  String get sortRating => 'सबसे ज़्यादा रेटिंग';

  @override
  String get sortOnTime => 'सबसे ज़्यादा समय पर';

  @override
  String get sortReply => 'सबसे जल्दी जवाब';

  @override
  String get filters => 'फ़िल्टर';

  @override
  String filtersCount(int count) {
    return 'फ़िल्टर · $count';
  }

  @override
  String get filterOpenNow => 'अभी खुला';

  @override
  String get filterWomenTailors => 'महिला दर्ज़ी (सत्यापित)';

  @override
  String get filterHomeMeasurement => 'घर पर नाप';

  @override
  String get filterPickup => 'पिकअप और ड्रॉप';

  @override
  String get filterExpress => 'एक्सप्रेस';

  @override
  String get filterRating => 'रेटिंग';

  @override
  String get ratingAny => 'कोई भी';

  @override
  String ratingAtLeast(String rating) {
    return '$rating+';
  }

  @override
  String get showShops => 'दुकानें दिखाएँ';

  @override
  String get clearFilters => 'फ़िल्टर हटाएँ';

  @override
  String get noFilterResults => 'इन फ़िल्टर से कोई दुकान नहीं मिली';

  @override
  String get noFilterResultsBody => 'कोई फ़िल्टर बंद करके देखें।';

  @override
  String openUntil(String time) {
    return 'अभी खुला · $time बजे बंद';
  }

  @override
  String closedOpensAt(String day, String time) {
    return 'बंद · $day, $time बजे खुलेगा';
  }

  @override
  String onLeaveUntil(String date) {
    return '$date तक छुट्टी पर';
  }

  @override
  String get directions => 'रास्ता';

  @override
  String get openInMaps => 'Google Maps में खोलें';

  @override
  String get couldNotOpen => 'इस फ़ोन पर नहीं खुल सका।';

  @override
  String get aboutShop => 'बारे में';

  @override
  String get goodToKnow => 'जानने योग्य';

  @override
  String get priceList => 'रेट लिस्ट';

  @override
  String get openingHours => 'खुलने का समय';

  @override
  String get addressTitle => 'पता';

  @override
  String get reviewsTitle => 'रिव्यू';

  @override
  String feeWithinKm(String fee, int km) {
    return '$fee · $km कि.मी. के अंदर';
  }

  @override
  String freeWithinKm(int km) {
    return 'मुफ़्त · $km कि.मी. के अंदर';
  }

  @override
  String expressSurcharge(int pct) {
    return 'जल्दी तारीख़ के लिए +$pct%';
  }

  @override
  String get makesFor => 'किनके लिए';

  @override
  String get serveWomen => 'महिलाएँ';

  @override
  String get serveMen => 'पुरुष';

  @override
  String get serveKids => 'बच्चे';

  @override
  String get speaks => 'बोलते हैं';

  @override
  String perMetre(String price) {
    return '$price/मी.';
  }

  @override
  String perPiece(String price) {
    return '$price प्रति पीस';
  }

  @override
  String perSet(String price) {
    return '$price/सेट';
  }

  @override
  String get priceOnQuote => 'कोटेशन पर';

  @override
  String turnaroundDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days दिन', one: '1 दिन', zero: 'उसी दिन');
    return '$_temp0';
  }

  @override
  String get expressAvailable => 'एक्सप्रेस उपलब्ध';

  @override
  String get stockLow => 'स्टॉक कम';

  @override
  String get stockOut => 'स्टॉक ख़त्म';

  @override
  String get closedAllDay => 'बंद';

  @override
  String hoursRange(String opens, String closes) {
    return '$opens – $closes';
  }

  @override
  String leaveRange(String from, String to) {
    return '$from – $to छुट्टी';
  }

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count रिव्यू', one: '1 रिव्यू');
    return '$_temp0';
  }

  @override
  String seeAllReviews(int count) {
    return 'सभी $count रिव्यू देखें';
  }

  @override
  String get noReviewsYet => 'अभी कोई रिव्यू नहीं';

  @override
  String get noReviewsBody => 'ऑर्डर पूरा होने के बाद ग्राहक रिव्यू देते हैं।';

  @override
  String get replyFromShop => 'दुकान का जवाब';

  @override
  String ratedOutOfFive(String rating) {
    return '5 में से $rating रेटिंग';
  }

  @override
  String starsCount(int stars, int count) {
    return '$stars स्टार: $count';
  }

  @override
  String get reportShop => 'इस दुकान की शिकायत करें';

  @override
  String get reportTitle => 'क्या गड़बड़ है?';

  @override
  String get reportClosedOrMoved => 'बंद है या पता गलत';

  @override
  String get reportWrongDetails => 'गलत रेट या जानकारी';

  @override
  String get reportRudeOrUnsafe => 'बदतमीज़ी या असुरक्षित व्यवहार';

  @override
  String get reportFakeOrStolen => 'नकली दुकान या किसी और की फ़ोटो';

  @override
  String get reportOther => 'कुछ और';

  @override
  String get reportNoteHint => 'और बताएँ (वैकल्पिक)';

  @override
  String get reportNoteRequired => 'बताएँ क्या गड़बड़ है';

  @override
  String get reportPrivacyNote => 'यह सिर्फ़ Dwaartak टीम देखती है। दुकान को नहीं बताया जाता कि शिकायत किसने की।';

  @override
  String get sendReport => 'शिकायत भेजें';

  @override
  String get reportSent => 'धन्यवाद। हमारी टीम इसे देखेगी।';

  @override
  String get reportAlready => 'आप इस दुकान की शिकायत पहले ही कर चुके हैं। हम देख रहे हैं।';

  @override
  String get reportFailed => 'नहीं भेज सके। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String get shopUnavailableTitle => 'यह दुकान उपलब्ध नहीं है';

  @override
  String get shopUnavailableBody => 'यह बंद या रुकी हो सकती है। पास की कोई और दुकान देखें।';

  @override
  String get shopLoadError => 'यह दुकान लोड नहीं हुई';

  @override
  String get moreReviewsError => 'और रिव्यू लोड नहीं हुए।';

  @override
  String get loadMore => 'और देखें';

  @override
  String get saveShop => 'दुकान सेव करें';

  @override
  String get shopSaved => 'सेव की गई';

  @override
  String get savedShops => 'सेव की गई दुकानें';

  @override
  String get removedFromSaved => 'सेव की गई दुकानों से हटाया गया';

  @override
  String get saveFailed => 'दुकान सेव नहीं हो पाई। इंटरनेट देखकर फिर कोशिश करें।';

  @override
  String get unsaveFailed => 'दुकान हटाई नहीं जा सकी। फिर कोशिश करें।';

  @override
  String get noSavedShops => 'अभी कोई दुकान सेव नहीं की';

  @override
  String get noSavedShopsBody => 'अगली बार आसानी से ढूँढने के लिए दुकान पर दिल के निशान पर टैप करें।';

  @override
  String get findShops => 'दुकानें खोजें';

  @override
  String closedOpensToday(String time) {
    return 'बंद · आज $time बजे खुलेगा';
  }

  @override
  String closedOpensTomorrow(String time) {
    return 'बंद · कल $time बजे खुलेगा';
  }

  @override
  String get loadingReviews => 'समीक्षाएँ लोड हो रही हैं';

  @override
  String get chooseShopTitle => 'दुकान चुनें';

  @override
  String get chooseShopBody => 'आप एक से ज़्यादा दुकानों में काम करते हैं। प्रोफ़ाइल से कभी भी बदल सकते हैं।';

  @override
  String get switchShop => 'दुकान बदलें';

  @override
  String get roleOwner => 'मालिक';

  @override
  String get roleManager => 'मैनेजर';

  @override
  String get roleStaff => 'स्टाफ़';

  @override
  String get roleRunner => 'रनर';

  @override
  String membershipLine(String role, String code) {
    return '$role · $code';
  }

  @override
  String get shopStatusDraft => 'सेटअप जारी';

  @override
  String get shopStatusSubmitted => 'मंज़ूरी के लिए भेजा गया';

  @override
  String get shopStatusUnderReview => 'जाँच जारी';

  @override
  String get shopStatusLive => 'लाइव';

  @override
  String get shopStatusRejected => 'बदलाव ज़रूरी';

  @override
  String get shopStatusSuspended => 'द्वारतक ने रोका';

  @override
  String get shopSetupTitle => 'अपनी दुकान का सेटअप पूरा करें';

  @override
  String get shopSetupBody => 'द्वारतक की मंज़ूरी के बाद ग्राहक आपको ढूँढ पाएँगे।';

  @override
  String setupProgress(int done, int total) {
    return '$total में से $done पूरे';
  }

  @override
  String get setupStaffBody => 'मालिक दुकान सेट कर रहे हैं। दुकान लाइव होने पर अनुरोध यहाँ दिखेंगे।';

  @override
  String get reviewTitle => 'हम आपकी दुकान जाँच रहे हैं';

  @override
  String get reviewBody =>
      'हम आपकी जानकारी, फ़ोटो और दस्तावेज़ देखकर मंज़ूरी मिलने पर यहाँ बताएँगे। अभी कुछ करने की ज़रूरत नहीं।';

  @override
  String get rejectedTitle => 'कुछ बदलाव ज़रूरी हैं';

  @override
  String get rejectedBody => 'इन्हें ठीक करके दुकान फिर से भेजें।';

  @override
  String statusReason(String reason) {
    return 'द्वारतक का कारण: $reason';
  }

  @override
  String get suspendedTitle => 'आपकी दुकान रोकी गई है';

  @override
  String get suspendedBody =>
      'ग्राहक आपकी दुकान नहीं देख सकते और अनुरोध नहीं भेज सकते। हल के लिए द्वारतक सहायता से संपर्क करें।';

  @override
  String get checklistTitle => 'मंज़ूरी से पहले';

  @override
  String get setupLocation => 'दुकान की लोकेशन';

  @override
  String get setupHours => 'खुलने का समय';

  @override
  String get setupServices => 'रेट लिस्ट';

  @override
  String get setupFrontPhoto => 'दुकान के सामने की फ़ोटो';

  @override
  String get setupInsidePhoto => 'दुकान के अंदर की फ़ोटो';

  @override
  String get setupWorkPhotos => 'आपके काम की फ़ोटो';

  @override
  String get setupIdProof => 'आपका पहचान प्रमाण';

  @override
  String get setupShopProof => 'दुकान का प्रमाण';

  @override
  String get setupAgreement => 'पार्टनर अनुबंध';

  @override
  String setupCount(int have, int need) {
    return '$need में से $have';
  }

  @override
  String get setupOptional => 'वैकल्पिक';

  @override
  String get setupDone => 'पूरा';

  @override
  String get setupToDo => 'बाकी';

  @override
  String get loadingChecklist => 'आपकी सूची लोड हो रही है';

  @override
  String get checklistLoadError => 'आपकी सूची लोड नहीं हुई। इंटरनेट जाँचकर फिर कोशिश करें।';

  @override
  String get startTitle => 'शुरू करें';

  @override
  String get startBody => 'अपनी दुकान रजिस्टर करें, या जिस दुकान में काम करते हैं उससे जुड़ें।';

  @override
  String get ownShopOption => 'मेरी दुकान है';

  @override
  String get ownShopOptionSub => 'रजिस्टर करें और मंज़ूरी के लिए भेजें';

  @override
  String get workAtShopOption => 'मैं एक दुकान में काम करता/करती हूँ';

  @override
  String get workAtShopOptionSub => 'मालिक के इनवाइट कोड से जुड़ें';

  @override
  String get registerTitle => 'अपनी दुकान रजिस्टर करें';

  @override
  String get registerBody => 'ग्राहक ये जानकारी देखेंगे। बाद में बदल सकते हैं।';

  @override
  String get fieldShopName => 'दुकान का नाम';

  @override
  String get shopNameError => 'दुकान का नाम लिखें।';

  @override
  String get whatYouOffer => 'आप क्या करते हैं';

  @override
  String get offerError => 'कम से कम एक चुनें।';

  @override
  String get shopAreaLabel => 'दुकान का इलाका';

  @override
  String get fieldAddress => 'दुकान का पता';

  @override
  String get addressHelper => 'दुकान या प्लॉट नंबर, सड़क, मोहल्ला';

  @override
  String get addressError => 'दुकान का पता लिखें।';

  @override
  String get fieldLandmark => 'लैंडमार्क (वैकल्पिक)';

  @override
  String get landmarkHelper => 'जैसे: बस स्टैंड के सामने';

  @override
  String get fieldShopPhone => 'दुकान का फ़ोन (वैकल्पिक)';

  @override
  String get shopPhoneHelper => 'ग्राहक इस नंबर पर कॉल कर सकते हैं। छिपाने के लिए खाली छोड़ें।';

  @override
  String get shopPhoneError => '10 अंकों का फ़ोन नंबर लिखें।';

  @override
  String get shopSpotTitle => 'दुकान की लोकेशन';

  @override
  String get shopSpotBody =>
      'अपनी दुकान पर खड़े होकर नीचे टैप करें, ताकि ग्राहक सही दूरी देखें। अभी वहाँ नहीं हैं? बाद में होम से सेट करें।';

  @override
  String get useShopSpot => 'मैं दुकान पर हूँ: यही जगह लें';

  @override
  String get shopSpotSaved => 'लोकेशन सेट हो गई';

  @override
  String get shopSpotRetake => 'फिर से लें';

  @override
  String shopSpotFar(String km, String area) {
    return 'यह जगह $area से $km किमी दूर है। क्या आप दुकान पर हैं?';
  }

  @override
  String get shopSpotImprecise =>
      'आपके फ़ोन ने सिर्फ़ अनुमानित लोकेशन दी। द्वारतक के लिए Precise location चालू करें, दुकान के दरवाज़े के पास जाकर फिर कोशिश करें।';

  @override
  String get shopSpotDenied => 'द्वारतक के लिए लोकेशन बंद है। सेटिंग्स में अनुमति दें, या बाद में सेट करें।';

  @override
  String get shopSpotUnavailable => 'लोकेशन नहीं मिली। खुली जगह में फिर कोशिश करें, या बाद में सेट करें।';

  @override
  String get createShop => 'दुकान बनाएँ';

  @override
  String get createShopFailed => 'दुकान नहीं बनी। इंटरनेट जाँचकर फिर कोशिश करें।';

  @override
  String get findingSpot => 'आपकी लोकेशन ढूँढ रहे हैं';

  @override
  String get chooseShopArea => 'दुकान का इलाका चुनें';

  @override
  String get shopTabBody => 'ग्राहक आपकी दुकान के बारे में जो देखते हैं।';

  @override
  String get shopDetailsTitle => 'दुकान की जानकारी';

  @override
  String get shopDetailsBody =>
      'दुकान के बारे में, भाषाएँ, किनके लिए बनाते हैं और घर की सेवाएँ। ग्राहक इसे आपकी दुकान के पेज पर देखते हैं।';

  @override
  String get notFilledIn => 'अभी भरा नहीं गया';

  @override
  String get staffCantEditShop => 'सिर्फ़ मालिक या मैनेजर दुकान की जानकारी बदल सकते हैं।';

  @override
  String get shopDetailsLoadError => 'आपकी दुकान की जानकारी लोड नहीं हुई।';

  @override
  String get fieldAbout => 'आपकी दुकान के बारे में';

  @override
  String get aboutHelper => 'आप किस लिए जाने जाते हैं, कब से, आपकी खासियत';

  @override
  String get languagesLabel => 'आप कौन सी भाषाएँ बोलते हैं';

  @override
  String get servesLabel => 'किनके लिए बनाते हैं';

  @override
  String get homeMeasureSub => 'नाप लेने ग्राहक के घर जाते हैं';

  @override
  String get pickupSub => 'ग्राहक से कपड़े लेकर वापस पहुँचाते हैं';

  @override
  String get expressSub => 'अतिरिक्त शुल्क पर सामान्य से जल्दी पूरा करते हैं';

  @override
  String get fieldRadius => 'कितनी दूर तक जाते हैं';

  @override
  String get kmUnit => 'कि.मी.';

  @override
  String get radiusError => '1 से 50 कि.मी. लिखें।';

  @override
  String get fieldVisitFee => 'आने-जाने का शुल्क';

  @override
  String get visitFeeHelper => 'मुफ़्त हो तो खाली छोड़ें';

  @override
  String get fieldExpressPct => 'एक्सप्रेस का अतिरिक्त शुल्क';

  @override
  String get expressPctError => '0 से 200 % लिखें।';

  @override
  String get detailsSaved => 'दुकान की जानकारी सेव हो गई';

  @override
  String get saveChanges => 'सेव करें';

  @override
  String get saveChangesFailed => 'सेव नहीं हुआ। अपना कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get discardTitle => 'अपने बदलाव छोड़ दें?';

  @override
  String get discardBody => 'यहाँ जो बदला वह सेव नहीं होगा।';

  @override
  String get discardAction => 'छोड़ दें';

  @override
  String get keepEditing => 'बदलाव जारी रखें';

  @override
  String get hoursBody => 'ग्राहक कब आ सकते हैं। दोपहर के खाने पर बंद करते हैं तो ब्रेक जोड़ें।';

  @override
  String get hoursNotSet => 'सेट नहीं है';

  @override
  String hoursSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हफ़्ते में $count दिन खुला',
      one: 'हफ़्ते में 1 दिन खुला',
    );
    return '$_temp0';
  }

  @override
  String get hoursSaved => 'खुलने का समय सेव हो गया';

  @override
  String get hoursNeedOneDay => 'कम से कम एक दिन दुकान खुली रखें।';

  @override
  String hoursOnDay(String day) {
    return '$day का समय';
  }

  @override
  String get openThisDay => 'इस दिन खुला';

  @override
  String get opensLabel => 'खुलता है';

  @override
  String get closesLabel => 'बंद होता है';

  @override
  String get addBreak => 'ब्रेक जोड़ें';

  @override
  String get removeTimes => 'यह समय हटाएँ';

  @override
  String get closeAfterOpen => 'बंद होने का समय खुलने के बाद होना चाहिए।';

  @override
  String get timesOverlap => 'ये समय आपस में टकरा रहे हैं।';

  @override
  String get alsoUseFor => 'यही समय इन दिनों भी';

  @override
  String get doneAction => 'हो गया';

  @override
  String get leaveTitle => 'छुट्टियाँ';

  @override
  String get leaveBody => 'जिन दिनों दुकान बंद है। ग्राहक ये दिन नहीं चुन सकते और देखते हैं कि दुकान कब खुलेगी।';

  @override
  String get noLeave => 'कोई छुट्टी तय नहीं है';

  @override
  String leaveSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count आने वाली', one: '1 आने वाली');
    return '$_temp0';
  }

  @override
  String get addLeave => 'छुट्टी जोड़ें';

  @override
  String get pickDates => 'तारीख़ें चुनें';

  @override
  String dateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get leaveNote => 'ग्राहकों के लिए नोट (वैकल्पिक)';

  @override
  String get leaveNoteHelper => 'उदाहरण: रजो पर्व';

  @override
  String get addAction => 'जोड़ें';

  @override
  String get leaveAdded => 'छुट्टी जोड़ दी गई';

  @override
  String get leaveOverlap => 'ये दिन पहले से जोड़ी गई छुट्टी से टकरा रहे हैं।';

  @override
  String get leaveTooLong => 'छुट्टी ज़्यादा से ज़्यादा 90 दिन की हो सकती है।';

  @override
  String get leaveAddFailed => 'छुट्टी नहीं जुड़ी। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get removeLeaveTitle => 'यह छुट्टी हटाएँ?';

  @override
  String get removeLeaveBody => 'ग्राहक ये दिन फिर से चुन पाएँगे।';

  @override
  String get removeAction => 'हटाएँ';

  @override
  String get leaveRemoved => 'छुट्टी हटा दी गई';

  @override
  String get leaveRemoveFailed => 'छुट्टी नहीं हटी। फिर कोशिश करें।';

  @override
  String removeLeaveFor(String dates) {
    return '$dates की छुट्टी हटाएँ';
  }

  @override
  String get priceListBody => 'आप क्या करते हैं और उसका दाम। ग्राहक इसे आपकी दुकान के पेज पर देखते हैं।';

  @override
  String get priceListEmpty => 'आपकी रेट लिस्ट में अभी कुछ नहीं है';

  @override
  String get priceListEmptyBody => 'आप क्या करते हैं, दाम और कितने दिन लगते हैं, जोड़ें।';

  @override
  String priceListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चीज़ें',
      one: '1 चीज़',
      zero: 'अभी कुछ नहीं जोड़ा',
    );
    return '$_temp0';
  }

  @override
  String get addService => 'सेवा जोड़ें';

  @override
  String get editService => 'सेवा बदलें';

  @override
  String get addStockItem => 'स्टॉक का सामान जोड़ें';

  @override
  String get editStockItem => 'स्टॉक का सामान बदलें';

  @override
  String get hiddenFromCustomers => 'ग्राहकों से छिपा';

  @override
  String get categoryLabel => 'श्रेणी';

  @override
  String get whatLabel => 'आप क्या बनाते या करते हैं';

  @override
  String get somethingElse => 'कुछ और';

  @override
  String get fieldServiceName => 'ग्राहकों को दिखने वाला नाम';

  @override
  String get serviceNameHelper => 'वैकल्पिक। उदाहरण: डिज़ाइनर ब्लाउज़';

  @override
  String get serviceNameError => 'ऊपर से एक चुनें या नाम लिखें।';

  @override
  String get priceTypeLabel => 'आप कैसे दाम लेते हैं';

  @override
  String get modeFixed => 'तय दाम';

  @override
  String get modeFrom => 'शुरुआती दाम';

  @override
  String get modePerKg => 'प्रति किलो';

  @override
  String get modePerMetre => 'प्रति मीटर';

  @override
  String get modePerPiece => 'प्रति पीस';

  @override
  String get modeQuote => 'काम देखने के बाद';

  @override
  String get fieldPrice => 'दाम';

  @override
  String get priceError => 'दाम रुपये में लिखें।';

  @override
  String get turnaroundLabel => 'पूरा करने में दिन';

  @override
  String get turnaroundHelper => '0 का मतलब उसी दिन तैयार';

  @override
  String get dailyCapacityLabel => 'दिन में कितने लेते हैं';

  @override
  String get dailyCapacityHelper => 'दिन भर जाने पर अगला खाली दिन दिखता है';

  @override
  String get capacityError => '1 से 1000 लिखें।';

  @override
  String dailyCount(int count) {
    return 'दिन में $count';
  }

  @override
  String get expressForService => 'इस सेवा के लिए एक्सप्रेस';

  @override
  String get expressOffHint => 'पहले दुकान की जानकारी में एक्सप्रेस चालू करें।';

  @override
  String get priceChangeNote => 'नया दाम नए ऑर्डर पर लगेगा। पहले के ऑर्डर का दाम नहीं बदलेगा।';

  @override
  String get serviceAdded => 'आपकी रेट लिस्ट में जुड़ गया';

  @override
  String get serviceSaved => 'सेवा सेव हो गई';

  @override
  String get hideService => 'ग्राहकों से छिपाएँ';

  @override
  String get showService => 'ग्राहकों को फिर दिखाएँ';

  @override
  String get serviceHiddenToast => 'ग्राहकों से छिपा दिया';

  @override
  String get serviceShownToast => 'ग्राहकों को फिर दिख रहा है';

  @override
  String get hideNote => 'छिपी सेवाएँ पुराने ऑर्डर में रहती हैं। कभी भी फिर दिखा सकते हैं।';

  @override
  String get noPricePermission => 'मालिक ने आपको दाम बदलने की अनुमति नहीं दी है।';

  @override
  String get priceListLoadError => 'आपकी रेट लिस्ट लोड नहीं हुई।';

  @override
  String get capacityDaysTitle => 'एक दिन के बदलाव';

  @override
  String get capacityDaysBody => 'किसी एक दिन ज़्यादा या कम लें, जैसे त्योहार की भीड़ या जिस दिन यह काम नहीं ले सकते।';

  @override
  String get addCapacityDay => 'एक दिन बदलें';

  @override
  String takingOnDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ले रहे हैं',
      one: '1 ले रहे हैं',
      zero: 'कोई नहीं ले रहे',
    );
    return '$_temp0';
  }

  @override
  String get fieldDayCapacity => 'उस दिन कितने';

  @override
  String get dayCapacityHelper => '0 का मतलब उस दिन यह काम नहीं लेंगे';

  @override
  String get pickDay => 'दिन चुनें';

  @override
  String capacityDaySaved(String date) {
    return '$date के लिए सेव हो गया';
  }

  @override
  String removeChangeFor(String date) {
    return '$date का बदलाव हटाएँ';
  }

  @override
  String get fieldItemName => 'सामान का नाम';

  @override
  String get itemNameError => 'सामान का नाम लिखें।';

  @override
  String get soldBy => 'कैसे बिकता है';

  @override
  String get unitMetre => 'मीटर';

  @override
  String get unitPiece => 'पीस';

  @override
  String get unitSet => 'सेट';

  @override
  String get stockLabel => 'स्टॉक';

  @override
  String get stockIn => 'स्टॉक में है';

  @override
  String get itemSaved => 'स्टॉक का सामान सेव हो गया';

  @override
  String get photosTitle => 'दुकान की फ़ोटो';

  @override
  String get photosBody =>
      'ग्राहक फ़ोटो देखकर दुकान चुनते हैं। दुकान का सामने का हिस्सा, अंदर का, और अपने काम की कम से कम 5 फ़ोटो जोड़ें।';

  @override
  String workPhotosProgress(int count, int need) {
    return '$need में से $count';
  }

  @override
  String workPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count फ़ोटो', one: '1 फ़ोटो');
    return '$_temp0';
  }

  @override
  String get addPhotos => 'फ़ोटो जोड़ें';

  @override
  String get replacePhoto => 'फ़ोटो बदलें';

  @override
  String get takePhoto => 'फ़ोटो खींचें';

  @override
  String get chooseFromGallery => 'गैलरी से चुनें';

  @override
  String get chooseFile => 'फ़ोटो या PDF चुनें';

  @override
  String get uploading => 'अपलोड हो रहा है…';

  @override
  String photosAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोटो जुड़ गईं',
      one: 'फ़ोटो जुड़ गई',
    );
    return '$_temp0';
  }

  @override
  String get uploadFailed => 'अपलोड नहीं हुआ। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String fileTooBig(int mb) {
    return 'यह फ़ाइल $mb MB से बड़ी है। छोटी फ़ाइल चुनें।';
  }

  @override
  String get fileWrongType => 'फ़ोटो (JPG, PNG) या PDF चुनें।';

  @override
  String workPhotoLabel(int n) {
    return 'काम की फ़ोटो $n';
  }

  @override
  String get moveEarlier => 'पहले करें';

  @override
  String get moveLater => 'बाद में करें';

  @override
  String get photoGarment => 'इस फ़ोटो में क्या है (वैकल्पिक)';

  @override
  String get removePhoto => 'फ़ोटो हटाएँ';

  @override
  String get removePhotoTitle => 'यह फ़ोटो हटाएँ?';

  @override
  String get removePhotoBody => 'ग्राहक इसे अब नहीं देखेंगे।';

  @override
  String get photoRemoved => 'फ़ोटो हटा दी गई';

  @override
  String workPhotoLimit(int max) {
    return 'ज़्यादा से ज़्यादा $max काम की फ़ोटो रख सकते हैं।';
  }

  @override
  String get documentsTitle => 'दस्तावेज़';

  @override
  String get documentsBody =>
      'दुकान चालू होने से पहले हम इन्हें जाँचते हैं। सिर्फ़ आप और द्वारतक की टीम इन्हें देख सकते हैं।';

  @override
  String get idProofHelp => 'मास्क्ड आधार (सिर्फ़ आख़िरी 4 अंक दिखते हैं), PAN, वोटर ID या ड्राइविंग लाइसेंस';

  @override
  String get shopProofHelp => 'ट्रेड लाइसेंस, उद्यम या GST सर्टिफ़िकेट, किराया अनुबंध, या दुकान का बिजली बिल';

  @override
  String get docNotUploaded => 'अपलोड नहीं हुआ';

  @override
  String get docPending => 'जाँच हो रही है';

  @override
  String get docApproved => 'मंज़ूर';

  @override
  String get docRejected => 'लौटाया गया';

  @override
  String docUploadedOn(String date) {
    return '$date को अपलोड';
  }

  @override
  String get uploadAction => 'अपलोड करें';

  @override
  String get uploadAgain => 'फिर से अपलोड करें';

  @override
  String get docUploaded => 'दस्तावेज़ अपलोड हो गया';

  @override
  String get agreementIntro => 'दुकान मंज़ूरी के लिए भेजने से पहले इसे पढ़ें।';

  @override
  String agreementP1(String fee) {
    return 'मासिक शुल्क: महीने का $fee, दुकान लाइव होने के अगले महीने से (वह पहला महीना मुफ़्त)। आपके ऑर्डर पर कोई कमीशन नहीं, और खुद दर्ज किए वॉक-इन ऑर्डर पर कुछ अतिरिक्त नहीं।';
  }

  @override
  String get agreementP2 =>
      'आपके दाम: ग्राहक आपके दिखाए दाम और तैयार होने की तारीख़ पर बुक करते हैं। कभी भी बदलें; पहले के ऑर्डर का दाम नहीं बदलता।';

  @override
  String get agreementP3 =>
      'जवाब: ऐप में दिखे समय में नए अनुरोधों का जवाब दें, वरना वे ख़त्म हो जाते हैं और ग्राहक को दूसरी दुकानें दिखती हैं।';

  @override
  String get agreementP4 =>
      'ग्राहक की जानकारी: ग्राहक का फ़ोन नंबर और नाप सिर्फ़ उनके ऑर्डर के लिए इस्तेमाल करें। किसी और को न दें, न किसी और काम के लिए रखें।';

  @override
  String get agreementP5 => 'फ़ोटो: सिर्फ़ अपनी दुकान और अपना काम दिखाएँ।';

  @override
  String get agreementP6 => 'शिकायतें: गंभीर या बार-बार शिकायत पर द्वारतक दुकान रोक सकता है, और कारण बताएगा।';

  @override
  String get agreementP7 =>
      'छोड़ना: आप कभी भी द्वारतक छोड़ सकते हैं। पहले से स्वीकार किए ऑर्डर पूरे करने होंगे, या ग्राहक के साथ रद्द करने होंगे।';

  @override
  String get agreementP8 => 'बदलाव: शुल्क बदलने पर, लागू होने से पहले आपसे फिर से स्वीकार करने को कहा जाएगा।';

  @override
  String agreementDraftNote(String version) {
    return 'ड्राफ़्ट $version। द्वारतक शुरू होने से पहले एक वकील इसे जाँचेगा, और आपसे अंतिम संस्करण स्वीकार करने को कहा जाएगा।';
  }

  @override
  String get agreeCheck => 'मैंने इसे पढ़ लिया है और मैं सहमत हूँ';

  @override
  String get agreeFirst => 'पहले बॉक्स पर टिक करें।';

  @override
  String get acceptAction => 'स्वीकार करें';

  @override
  String agreementAcceptedOn(String version, String date) {
    return 'आपने $date को संस्करण $version स्वीकार किया।';
  }

  @override
  String get agreementDone => 'अनुबंध स्वीकार किया';

  @override
  String get agreementToAccept => 'स्वीकार करना बाकी';

  @override
  String get agreementLoadError => 'अनुबंध लोड नहीं हुआ।';

  @override
  String get sendForApproval => 'मंज़ूरी के लिए भेजें';

  @override
  String get submitTitle => 'अपनी दुकान मंज़ूरी के लिए भेजें?';

  @override
  String get submitBody => 'हम आपकी जानकारी, फ़ोटो और दस्तावेज़ जाँचकर नतीजा यहाँ दिखाएँगे।';

  @override
  String get submitted => 'मंज़ूरी के लिए भेज दिया';

  @override
  String get submitFailed => 'भेजा नहीं जा सका। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get submitNotReady => 'मंज़ूरी के लिए भेजने को बाकी सभी काम पूरे करें।';

  @override
  String get ownerSubmits => 'सिर्फ़ मालिक दुकान मंज़ूरी के लिए भेज सकते हैं।';

  @override
  String get ownerOnlyDocuments => 'सिर्फ़ मालिक दस्तावेज़ देख और अपलोड कर सकते हैं।';

  @override
  String get photosLoadError => 'आपकी फ़ोटो लोड नहीं हुईं।';

  @override
  String get documentsLoadError => 'आपके दस्तावेज़ लोड नहीं हुए।';

  @override
  String get shopCodeSignInLink => 'दुकान का फ़ोन? दुकान कोड से साइन इन करें';

  @override
  String get shopCodeSignInTitle => 'दुकान कोड से साइन इन';

  @override
  String get shopCodeSignInBody =>
      'पासवर्ड सेट कर चुके कर्मचारियों के लिए। पहली बार? मोबाइल से साइन इन करें और प्रोफ़ाइल में पासवर्ड सेट करें।';

  @override
  String get fieldShopCode => 'दुकान कोड';

  @override
  String get fieldEmployeeId => 'EMP ID';

  @override
  String get employeeIdHint => 'EMP-02';

  @override
  String get fieldPassword => 'पासवर्ड';

  @override
  String get signInAction => 'साइन इन करें';

  @override
  String get staffLoginWrong => 'दुकान कोड, EMP ID या पासवर्ड ग़लत है।';

  @override
  String get staffLoginLimited => 'बहुत ज़्यादा कोशिशें। 15 मिनट रुकें, या मोबाइल से साइन इन करें।';

  @override
  String get forgotPasswordHint => 'पासवर्ड भूल गए? मोबाइल से साइन इन करें और प्रोफ़ाइल में नया सेट करें।';

  @override
  String get useMobileInstead => 'इसकी जगह मोबाइल से साइन इन';

  @override
  String get staffTitle => 'कर्मचारी';

  @override
  String get staffBody =>
      'दुकान में काम करने वाले सभी, उनकी EMP ID के साथ। हर कोई अपने मोबाइल से दुकान ऐप में साइन इन करता है।';

  @override
  String staffSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count लोग', one: 'सिर्फ़ आप');
    return '$_temp0';
  }

  @override
  String shopCodeLabel(String code) {
    return 'दुकान कोड: $code';
  }

  @override
  String get shopCodeHelp =>
      'पासवर्ड सेट कर चुके कर्मचारी इस कोड, अपनी EMP ID और पासवर्ड से दुकान के साझा फ़ोन पर साइन इन कर सकते हैं।';

  @override
  String get copyCode => 'कोड कॉपी करें';

  @override
  String get codeCopied => 'कोड कॉपी हो गया';

  @override
  String get addEmployee => 'कर्मचारी जोड़ें';

  @override
  String get youLabel => 'आप';

  @override
  String get noName => 'अभी कोई नाम नहीं';

  @override
  String get memberActive => 'सक्रिय';

  @override
  String get memberPaused => 'रुका हुआ';

  @override
  String get memberRemoved => 'हटाया गया';

  @override
  String idOnFile(String last4) {
    return 'आधार ••••$last4';
  }

  @override
  String get noIdYet => 'अभी ID नहीं';

  @override
  String get passwordSet => 'पासवर्ड सेट';

  @override
  String get invitesTitle => 'अभी इस्तेमाल न हुए न्योते';

  @override
  String inviteLine(String role, String last4, String date) {
    return '$role · मोबाइल के आख़िरी अंक $last4 · $date तक';
  }

  @override
  String get cancelInvite => 'न्योता रद्द करें';

  @override
  String get inviteCancelled => 'न्योता रद्द हो गया';

  @override
  String get staffLoadError => 'आपके कर्मचारी लोड नहीं हुए।';

  @override
  String get addEmployeeBody =>
      'वे अपने मोबाइल और इस न्योता कोड से साइन इन करेंगे। वे क्या कर सकते हैं, यह बाद में बदल सकते हैं।';

  @override
  String get fieldEmployeeName => 'उनका नाम';

  @override
  String get employeeNameError => 'उनका नाम लिखें।';

  @override
  String get fieldEmployeeMobile => 'उनका मोबाइल नंबर';

  @override
  String get employeeMobileHelper => 'जुड़ने के लिए उन्हें इसी नंबर से साइन इन करना होगा';

  @override
  String get mobileError => '10 अंकों का मोबाइल नंबर लिखें।';

  @override
  String get roleLabel => 'भूमिका';

  @override
  String get managerHelp => 'रोज़ दुकान चलाते हैं: अनुरोध, ऑर्डर, समय';

  @override
  String get staffHelp => 'अनुरोध लेते हैं और ऑर्डर अपडेट करते हैं';

  @override
  String get allowLabel => 'वे यह भी कर सकते हैं';

  @override
  String get allowEditPrices => 'दाम बदलना';

  @override
  String get allowSendQuotes => 'ग्राहकों को कोटेशन भेजना';

  @override
  String get allowSeePhone => 'ग्राहकों के फ़ोन नंबर देखना';

  @override
  String get createInvite => 'न्योता बनाएँ';

  @override
  String get alreadyWorksHere => 'यह नंबर पहले से आपकी दुकान में काम करता है।';

  @override
  String get inviteFailed => 'न्योता नहीं बना। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String inviteReadyTitle(String name) {
    return '$name के लिए न्योता';
  }

  @override
  String get inviteReadyBody =>
      'उनसे कहें कि द्वारतक खोलें, मोबाइल से साइन इन करें, प्रोफ़ाइल → अपनी दुकान रजिस्टर करें → “मैं दुकान में काम करता/करती हूँ” चुनें और 48 घंटे के अंदर यह कोड डालें। यह एक बार, सिर्फ़ उनके नंबर के लिए काम करता है।';

  @override
  String get sendOnWhatsApp => 'WhatsApp पर भेजें';

  @override
  String inviteMessage(String shop, String code) {
    return '$shop ने आपको द्वारतक पर जोड़ा है। इसी मोबाइल से साइन इन करें, प्रोफ़ाइल → अपनी दुकान रजिस्टर करें → “मैं दुकान में काम करता/करती हूँ” चुनें और कोड $code डालें। यह 48 घंटे तक चलेगा।';
  }

  @override
  String get editEmployee => 'कर्मचारी बदलें';

  @override
  String get pauseEmployee => 'रोकें';

  @override
  String get pauseHelp => 'रोके गए लोग तब तक दुकान ऐप नहीं खोल सकते जब तक आप फिर चालू न करें।';

  @override
  String get resumeEmployee => 'फिर चालू करें';

  @override
  String get removeEmployee => 'दुकान से हटाएँ';

  @override
  String removeEmployeeTitle(String name) {
    return '$name को हटाएँ?';
  }

  @override
  String get removeEmployeeBody =>
      'वे अब दुकान ऐप इस्तेमाल नहीं कर सकेंगे। उनकी EMP ID आपके रिकॉर्ड में रहेगी; ID की कॉपी 90 दिन बाद मिटा दी जाएगी।';

  @override
  String employeePausedToast(String name) {
    return '$name रोके गए';
  }

  @override
  String employeeResumedToast(String name) {
    return '$name फिर से दुकान ऐप इस्तेमाल कर सकते हैं';
  }

  @override
  String employeeRemovedToast(String name) {
    return '$name हटाए गए';
  }

  @override
  String get employeeSaved => 'सेव हो गया';

  @override
  String get removedNote => 'हटाया गया। उनकी EMP ID आपके रिकॉर्ड में रहेगी।';

  @override
  String get bringBack => 'वापस लाएँ';

  @override
  String get idTitle => 'ID (मास्क्ड आधार)';

  @override
  String get idBody =>
      'मास्क्ड आधार अपलोड करें: इसमें सिर्फ़ आख़िरी 4 अंक दिखते हैं। UIDAI वेबसाइट या mAadhaar ऐप से डाउनलोड करें। इसे सिर्फ़ मालिक और द्वारतक की टीम देख सकती है।';

  @override
  String get fieldLast4 => 'आधार नंबर के आख़िरी 4 अंक';

  @override
  String get last4Error => 'ठीक 4 अंक लिखें।';

  @override
  String get idConsentSelf => 'मैं अपना मास्क्ड आधार दुकान मालिक और द्वारतक के साथ साझा करने को सहमत हूँ';

  @override
  String idConsentOwner(String name) {
    return '$name अपना मास्क्ड आधार साझा करने को सहमत हैं';
  }

  @override
  String get idConsentError => 'पहले बॉक्स पर टिक करें।';

  @override
  String get chooseIdFile => 'फ़ाइल चुनकर सेव करें';

  @override
  String get idSaved => 'ID सेव हो गई';

  @override
  String get idRemoved => 'ID हटा दी गई';

  @override
  String get removeId => 'ID हटाएँ';

  @override
  String get replaceId => 'ID बदलें';

  @override
  String idUploadedLine(String last4, String date) {
    return 'आधार ••••$last4 · $date को अपलोड';
  }

  @override
  String myShopCodeLine(String code, String emp) {
    return 'दुकान कोड $code · $emp';
  }

  @override
  String get passwordTitle => 'दुकान के फ़ोन के लिए पासवर्ड';

  @override
  String get passwordRowSub => 'दुकान कोड से साइन इन के लिए सेट करें या बदलें';

  @override
  String get passwordBody =>
      'पासवर्ड से आप दुकान के साझा फ़ोन पर दुकान कोड और अपनी EMP ID से, बिना WhatsApp कोड के साइन इन कर सकते हैं।';

  @override
  String get fieldNewPassword => 'नया पासवर्ड';

  @override
  String get passwordHelper => 'कम से कम 8 अक्षर। मोबाइल नंबर या नाम इस्तेमाल न करें।';

  @override
  String get fieldRepeatPassword => 'फिर से लिखें';

  @override
  String get passwordTooShort => 'कम से कम 8 अक्षर इस्तेमाल करें।';

  @override
  String get passwordMismatch => 'दोनों पासवर्ड मेल नहीं खाते।';

  @override
  String get passwordWeak => 'ज़्यादा मज़बूत पासवर्ड चुनें।';

  @override
  String get passwordSaved => 'पासवर्ड सेव हो गया';

  @override
  String get showPassword => 'पासवर्ड दिखाएँ';

  @override
  String get hidePassword => 'पासवर्ड छिपाएँ';

  @override
  String get adminTitle => 'द्वारतक एडमिन';

  @override
  String get adminSignInBody => 'सिर्फ़ द्वारतक टीम के लिए।';

  @override
  String get fieldEmail => 'ईमेल';

  @override
  String get adminLoginWrong => 'ईमेल या पासवर्ड ग़लत है।';

  @override
  String get adminEnrolTitle => 'एक ऑथेंटिकेटर ऐप जोड़ें';

  @override
  String get adminEnrolBody =>
      'एडमिन एक्सेस के लिए दूसरा कदम ज़रूरी है। Google Authenticator, Microsoft Authenticator या ऐसे ऐप से यह कोड स्कैन करें, फिर दिखा 6 अंकों का कोड लिखें।';

  @override
  String adminSecretLabel(String secret) {
    return 'स्कैन नहीं हो रहा? यह कुंजी लिखें: $secret';
  }

  @override
  String get adminCodeTitle => 'ऑथेंटिकेटर कोड लिखें';

  @override
  String get adminCodeBody => 'ऑथेंटिकेटर ऐप खोलें और द्वारतक एडमिन का 6 अंकों का कोड लिखें।';

  @override
  String get fieldSixDigits => '6 अंकों का कोड';

  @override
  String get adminCodeWrong => 'वह कोड नहीं चला। कोड हर 30 सेकंड में बदलता है; अभी वाला आज़माएँ।';

  @override
  String get verifyAction => 'सत्यापित करें';

  @override
  String get adminNotAdminTitle => 'यह खाता एडमिन नहीं है';

  @override
  String get adminNotAdminBody => 'द्वारतक मालिक से एडमिन एक्सेस देने को कहें, फिर दोबारा साइन इन करें।';

  @override
  String get navDashboard => 'डैशबोर्ड';

  @override
  String get navShops => 'दुकानें';

  @override
  String get navCustomers => 'ग्राहक';

  @override
  String get navShopPeople => 'मालिक और कर्मचारी';

  @override
  String get navComplaints => 'शिकायतें';

  @override
  String get navGst => 'GST और दस्तावेज़';

  @override
  String get navAudit => 'ऑडिट लॉग';

  @override
  String get dashWaiting => 'मंज़ूरी के इंतज़ार में दुकानें';

  @override
  String get dashDocs => 'जाँचने बाकी दस्तावेज़';

  @override
  String get dashReports => 'खुली शिकायतें';

  @override
  String get dashReviewRequests => 'नाम या पता बदलने वाली चालू दुकानें';

  @override
  String get dashLive => 'चालू दुकानें';

  @override
  String get dashDraft => 'सेट हो रही दुकानें';

  @override
  String get dashSuspended => 'रोकी गई दुकानें';

  @override
  String get dashCustomers => 'ग्राहक';

  @override
  String get dashShopPeople => 'मालिक और कर्मचारी';

  @override
  String get dashNewPeople => 'इस हफ़्ते नए साइन-अप';

  @override
  String get dashMoneyLater => 'कमाई, भुगतान और रिफ़ंड बुकिंग और भुगतान के साथ आएँगे (भाग 5)।';

  @override
  String get adminLoadError => 'यह लोड नहीं हुआ। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get adminSearchShops => 'दुकान का नाम, कोड या मालिक का नंबर';

  @override
  String get adminSearchPeople => 'नाम, नंबर या EMP ID';

  @override
  String get allStatuses => 'सभी';

  @override
  String get adminNothingHere => 'यहाँ कुछ नहीं';

  @override
  String adminShopLine(String area, String code, String owner) {
    return '$area · $code · मालिक $owner';
  }

  @override
  String adminDocsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दस्तावेज़ जाँचने बाकी',
      one: '1 दस्तावेज़ जाँचना बाकी',
    );
    return '$_temp0';
  }

  @override
  String adminReportsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खुली शिकायतें',
      one: '1 खुली शिकायत',
    );
    return '$_temp0';
  }

  @override
  String get approveShop => 'मंज़ूर: चालू करें';

  @override
  String get rejectShop => 'कारण के साथ लौटाएँ';

  @override
  String get startReview => 'जाँच शुरू करें';

  @override
  String get pauseShop => 'दुकान रोकें';

  @override
  String get reopenShop => 'फिर चालू करें';

  @override
  String get closeShop => 'दुकान हमेशा के लिए बंद करें';

  @override
  String get clearReview => 'नाम और पता जाँच लिया';

  @override
  String get reasonTitle => 'क्यों?';

  @override
  String get reasonBody => 'ऑडिट लॉग में सेव होता है। दुकान लौटाने या रोकने पर दुकान यह कारण देखती है।';

  @override
  String get fieldReason => 'कारण';

  @override
  String get reasonError => 'कारण लिखें।';

  @override
  String get confirmAction => 'पक्का करें';

  @override
  String get adminDone => 'हो गया';

  @override
  String adminRefused(String message) {
    return 'नहीं हुआ: $message';
  }

  @override
  String get adminFailed => 'यह नहीं हुआ। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get sectionDetails => 'जानकारी';

  @override
  String get sectionPhotos => 'फ़ोटो';

  @override
  String get sectionDocuments => 'दस्तावेज़';

  @override
  String get sectionPrices => 'रेट लिस्ट';

  @override
  String get sectionStaffAdmin => 'मालिक और कर्मचारी';

  @override
  String get sectionMoney => 'शुल्क और अनुबंध';

  @override
  String get sectionTaxIds => 'GST, उद्यम और UPI';

  @override
  String get sectionComplaints => 'शिकायतें';

  @override
  String get noneYet => 'अभी नहीं';

  @override
  String get notSet => 'सेट नहीं';

  @override
  String get openDocument => 'खोलें';

  @override
  String get approveDocument => 'मंज़ूर';

  @override
  String get rejectDocument => 'लौटाएँ';

  @override
  String get docKindIdProof => 'पहचान प्रमाण';

  @override
  String get docKindShopProof => 'दुकान का प्रमाण';

  @override
  String get docKindOther => 'अन्य दस्तावेज़';

  @override
  String agreementLine(String version, String date) {
    return 'अनुबंध $version $date को स्वीकार';
  }

  @override
  String get womenTailorsDeclared => 'कहते हैं महिला दर्ज़ी काम करती हैं';

  @override
  String get verifyWomenTailors => 'महिला दर्ज़ी सत्यापित करें';

  @override
  String get removeWomenBadge => 'बैज हटाएँ';

  @override
  String get editAction => 'बदलें';

  @override
  String get editShopTitle => 'दुकान की जानकारी बदलें';

  @override
  String get editTaxTitle => 'GST, उद्यम और UPI बदलें';

  @override
  String get fieldGst => 'GST नंबर';

  @override
  String get fieldUdyam => 'उद्यम नंबर';

  @override
  String get fieldUpi => 'UPI ID';

  @override
  String get fieldDescription => 'दुकान के बारे में';

  @override
  String get fieldPersonName => 'नाम';

  @override
  String get editPersonTitle => 'नाम बदलें';

  @override
  String memberLineAdmin(String code, String role, String status) {
    return '$code · $role · $status';
  }

  @override
  String get openId => 'ID खोलें';

  @override
  String idDeletesOn(String date) {
    return '$date को ID की कॉपी मिटेगी';
  }

  @override
  String ordersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ऑर्डर',
      one: '1 ऑर्डर',
      zero: 'कोई ऑर्डर नहीं',
    );
    return '$_temp0';
  }

  @override
  String joinedOn(String date) {
    return '$date को जुड़े';
  }

  @override
  String get openShop => 'दुकान खोलें';

  @override
  String get reportReasonClosed => 'बंद या ग़लत पता';

  @override
  String get reportReasonDetails => 'ग़लत दाम या जानकारी';

  @override
  String get reportReasonRude => 'अभद्र या असुरक्षित';

  @override
  String get reportReasonFake => 'नकली दुकान या चोरी की फ़ोटो';

  @override
  String get reportReasonOther => 'अन्य';

  @override
  String get reportActioned => 'कार्रवाई की गई';

  @override
  String get reportDismissed => 'ख़ारिज करें';

  @override
  String get reportOpen => 'खुली';

  @override
  String get showClosed => 'बंद वाली भी दिखाएँ';

  @override
  String get gstHeader => 'GST या उद्यम नंबर और जाँचने बाकी दस्तावेज़ वाली दुकानें।';

  @override
  String gstLine(String gst, String udyam) {
    return 'GST $gst · उद्यम $udyam';
  }

  @override
  String auditBefore(String value) {
    return 'पहले: $value';
  }

  @override
  String auditAfter(String value) {
    return 'बाद में: $value';
  }

  @override
  String auditReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get signOutAction => 'साइन आउट';

  @override
  String get refreshAction => 'रीफ़्रेश';

  @override
  String bannerDiscount(int pct) {
    return 'ऐप में बुक करें, $pct% बचाएँ';
  }

  @override
  String get bannerFreePickup => 'ऐप में बुक करने पर मुफ़्त पिकअप';

  @override
  String get bannerNote => 'कीमतों में GST शामिल है। आप सीधे दुकान को भुगतान करते हैं।';

  @override
  String get bookNow => 'बुक करें';

  @override
  String get newRequestTitle => 'नया अनुरोध';

  @override
  String get whatNeedsDoing => 'क्या करवाना है?';

  @override
  String get oneKindNote => 'एक अनुरोध में एक ही तरह का काम। दूसरे काम अलग से बुक करें।';

  @override
  String get addToRequest => 'जोड़ें';

  @override
  String removeFromRequest(String item) {
    return '$item हटाएँ';
  }

  @override
  String get approxWeight => 'लगभग वज़न';

  @override
  String get weighedAtShop => 'दुकान कपड़े मिलने पर तौलती है। आप असली वज़न के हिसाब से भुगतान करेंगे।';

  @override
  String get handOverTitle => 'दुकान पर देंगे या पिकअप?';

  @override
  String get dropOffOption => 'मैं दुकान पर दे आऊँगा/आऊँगी';

  @override
  String get pickupOption => 'मुझसे ले जाएँ';

  @override
  String get pickupFree => 'मुफ़्त';

  @override
  String pickupFeeLabel(String fee) {
    return '$fee पिकअप शुल्क';
  }

  @override
  String get pickupAddressLabel => 'पिकअप पता';

  @override
  String get pickupAddressHint => 'मकान, गली, पहचान की जगह';

  @override
  String get pickupAddressHelper => 'सिर्फ़ यह दुकान, सिर्फ़ इस ऑर्डर के लिए देखती है।';

  @override
  String get pickupAddressError => 'पता लिखें (कम से कम 5 अक्षर)।';

  @override
  String get whenDropOff => 'कब देने आएँगे?';

  @override
  String get whenPickup => 'दुकान कब आए?';

  @override
  String get chooseTimeError => 'समय चुनें।';

  @override
  String get noOpenTimes => 'अगले हफ़्ते इस दुकान का कोई खुला समय नहीं है।';

  @override
  String timeWindow(String from, String to) {
    return '$from – $to';
  }

  @override
  String get readyTitle => 'कब तक तैयार';

  @override
  String get readyEarliestNote => 'दुकान सबसे जल्दी इतना कर सकती है। आप बाद की तारीख चुन सकते हैं।';

  @override
  String readyLaterNote(String date) {
    return 'आपने सबसे जल्दी वाली तारीख ($date) से बाद की तारीख चुनी है।';
  }

  @override
  String get readyPickItems => 'तारीख देखने के लिए चीज़ें जोड़ें और समय चुनें।';

  @override
  String get changeDate => 'तारीख बदलें';

  @override
  String get notesLabel => 'दुकान के लिए नोट (वैकल्पिक)';

  @override
  String get notesHint => 'दाग, कलफ़, कैसे तह करें…';

  @override
  String get estimateTitle => 'अनुमानित कीमत';

  @override
  String get billTitle => 'कितना देना है';

  @override
  String get billItems => 'सामान';

  @override
  String billDiscount(int pct) {
    return 'ऐप छूट ($pct%)';
  }

  @override
  String get billPickup => 'पिकअप';

  @override
  String get billTotal => 'दुकान को देना है';

  @override
  String get billSetByShop => 'दुकान तय करेगी';

  @override
  String get billNote =>
      'कीमतों में GST शामिल है। सामान मिलने पर दुकान अंतिम रकम बताएगी। नकद या UPI से सीधे दुकान को भुगतान करें।';

  @override
  String get sendRequest => 'अनुरोध भेजें';

  @override
  String get addItemsError => 'कम से कम एक चीज़ जोड़ें।';

  @override
  String get fixToSend => 'चिह्नित हिस्से देखें और फिर से भेजें।';

  @override
  String get bookShopUnavailable => 'यह दुकान अभी अनुरोध नहीं ले रही है।';

  @override
  String get bookServiceUnavailable => 'आपकी चुनी कोई चीज़ अब उपलब्ध नहीं है। सूची देखकर फिर भेजें।';

  @override
  String get bookReadyMoved => 'दुकान की सबसे जल्दी वाली तारीख बदल गई है। नई तारीख देखकर फिर भेजें।';

  @override
  String get bookTimePassed => 'वह समय निकल गया। दूसरा समय चुनें।';

  @override
  String get bookFullyBooked => 'यह दुकान पूरी तरह बुक है। दूसरी दुकान देखें।';

  @override
  String get bookNoPickup => 'यह दुकान अब पिकअप नहीं करती। दुकान पर देना चुनें।';

  @override
  String get bookFailed => 'अनुरोध नहीं भेजा जा सका। फिर कोशिश करें।';

  @override
  String get requestSent => 'अनुरोध भेज दिया';

  @override
  String waitingForShop(String shop) {
    return '$shop के जवाब का इंतज़ार';
  }

  @override
  String replyByTime(String time) {
    return '$time तक जवाब देंगे।';
  }

  @override
  String get replyExpiryNote => 'तब तक जवाब न मिला तो अनुरोध बंद हो जाएगा और आप दूसरी दुकान बुक कर सकते हैं।';

  @override
  String shopAccepted(String shop) {
    return '$shop ने स्वीकार किया';
  }

  @override
  String shopDeclined(String shop) {
    return '$shop यह नहीं ले सकती';
  }

  @override
  String declineReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get requestExpiredBody => 'दुकान ने समय पर जवाब नहीं दिया। दूसरी दुकान देखें।';

  @override
  String orderCode(String code) {
    return 'ऑर्डर $code';
  }

  @override
  String dropOffAt(String when) {
    return 'दुकान पर देंगे: $when';
  }

  @override
  String pickupAt(String when) {
    return 'पिकअप: $when';
  }

  @override
  String get orderItemsTitle => 'सामान';

  @override
  String itemCount(String name, String count) {
    return '$name × $count';
  }

  @override
  String itemAboutKg(String name, String kg) {
    return '$name · लगभग $kg किलो';
  }

  @override
  String moreItems(String first, int count) {
    return '$first + $count और';
  }

  @override
  String get ordersActive => 'चालू';

  @override
  String get ordersPast => 'पुराने';

  @override
  String get ordersLoadError => 'आपके ऑर्डर नहीं खुल सके';

  @override
  String get orderLoadError => 'यह ऑर्डर नहीं खुल सका';

  @override
  String get orderNotFound => 'यह ऑर्डर उपलब्ध नहीं है।';

  @override
  String bookedOn(String date) {
    return 'बुक किया $date';
  }

  @override
  String get statusAccepted => 'स्वीकार';

  @override
  String get statusDeclined => 'मना किया';

  @override
  String get statusExpired => 'जवाब नहीं';

  @override
  String get statusReceived => 'दुकान पर है';

  @override
  String get statusInProgress => 'काम चल रहा है';

  @override
  String get statusCollected => 'ले लिया';

  @override
  String get statusNoShow => 'नहीं दिया';

  @override
  String get statusCancelled => 'रद्द';

  @override
  String get statusProblem => 'समस्या बताई';

  @override
  String get statusResolved => 'सुलझ गया';

  @override
  String get statusUpdated => 'अपडेट हुआ';

  @override
  String get expressOption => 'एक्सप्रेस';

  @override
  String expressDetail(int pct) {
    return 'जल्दी तैयार, $pct% अधिक';
  }

  @override
  String get expressNote => 'पहले की तारीख चुनें। दुकान स्वीकार करते समय पक्का करेगी।';

  @override
  String billExpress(int pct) {
    return 'एक्सप्रेस (+$pct%)';
  }

  @override
  String get bookNoExpress => 'इन चीज़ों के लिए एक्सप्रेस अब उपलब्ध नहीं। बंद करके फिर भेजें।';

  @override
  String get savedAddresses => 'सेव किए पते';

  @override
  String get addressHome => 'घर';

  @override
  String get addressOffice => 'ऑफ़िस';

  @override
  String get addressOther => 'अन्य';

  @override
  String get addressNameLabel => 'इस जगह का नाम';

  @override
  String get addressNameHint => 'माँ का घर, हॉस्टल…';

  @override
  String get addressNameError => 'नाम दें, या घर या ऑफ़िस चुनें।';

  @override
  String get addAddress => 'पता जोड़ें';

  @override
  String get editAddress => 'पता बदलें';

  @override
  String get saveAddress => 'पता सेव करें';

  @override
  String get addressSaved => 'पता सेव हो गया';

  @override
  String get addressDeleted => 'पता हटा दिया';

  @override
  String get addressSaveFailed => 'पता सेव नहीं हुआ। फिर कोशिश करें।';

  @override
  String get addressDeleteFailed => 'पता नहीं हटा। फिर कोशिश करें।';

  @override
  String get addressLimit => 'ज़्यादा से ज़्यादा 10 पते सेव हो सकते हैं। पहले एक हटाएँ।';

  @override
  String get deleteAddressTitle => 'यह पता हटाएँ?';

  @override
  String get deleteAddressBody => 'पहले बुक किए ऑर्डर में पता बना रहेगा।';

  @override
  String get deleteAddressAction => 'हटाएँ';

  @override
  String deleteAddressNamed(String name) {
    return '$name हटाएँ';
  }

  @override
  String editAddressNamed(String name) {
    return '$name बदलें';
  }

  @override
  String get noAddressesTitle => 'कोई सेव पता नहीं';

  @override
  String get noAddressesBody => 'जल्दी पिकअप बुक करने के लिए घर या ऑफ़िस सेव करें।';

  @override
  String get addressesPrivacy => 'ये सिर्फ़ आप देखते हैं। दुकान पता सिर्फ़ पिकअप वाले ऑर्डर पर देखती है।';

  @override
  String get addressesLoadError => 'आपके पते नहीं खुल सके';

  @override
  String get saveThisAddress => 'यह पता अगली बार के लिए सेव करें';

  @override
  String get newAddress => 'नया पता';

  @override
  String get cancelWhyTitle => 'क्यों रद्द कर रहे हैं?';

  @override
  String get cancelFreeNote => 'दुकान को सामान मिलने तक मुफ़्त में रद्द कर सकते हैं। दुकान कारण देखेगी।';

  @override
  String get cancelChangedMind => 'मैंने इरादा बदल दिया';

  @override
  String get cancelBookedElsewhere => 'मैंने दूसरी दुकान बुक की';

  @override
  String get cancelWrongDetails => 'मैंने गलत चीज़ें चुनीं';

  @override
  String get cancelTimeDoesNotSuit => 'समय मेरे लिए ठीक नहीं';

  @override
  String get cancelOther => 'कुछ और';

  @override
  String get cancelOtherHint => 'दुकान को कारण बताएँ';

  @override
  String get cancelReasonError => 'कारण चुनें, या लिखें।';

  @override
  String get cancelRequest => 'अनुरोध रद्द करें';

  @override
  String get requestCancelled => 'अनुरोध रद्द हुआ';

  @override
  String get cancelFailed => 'रद्द नहीं हुआ। फिर कोशिश करें।';

  @override
  String get appDiscountLabel => 'ऐप बुकिंग छूट';

  @override
  String get appDiscountHelper =>
      'Dwaartak ऐप से बुक ऑर्डर पर, 0–30%। ग्राहक आपकी दुकान के पेज पर देखते हैं। आपकी कीमतों में GST शामिल है।';

  @override
  String get appDiscountError => '0 से 30 लिखें।';

  @override
  String get newRequestsTitle => 'नए अनुरोध';

  @override
  String replyWithinMinutes(int minutes) {
    return '$minutes मिनट में जवाब दें';
  }

  @override
  String replyByWhen(String time) {
    return '$time तक जवाब दें';
  }

  @override
  String get replyClosingNow => 'अभी बंद हो रहा है';

  @override
  String get acceptRequest => 'स्वीकार करें';

  @override
  String get declineRequest => 'मना करें';

  @override
  String get requestAcceptedToast => 'अनुरोध स्वीकार हुआ। ग्राहक को बता दिया।';

  @override
  String get requestDeclinedToast => 'अनुरोध मना हुआ। ग्राहक को बता दिया।';

  @override
  String get requestActionFailed => 'जवाब सेव नहीं हुआ। फिर कोशिश करें।';

  @override
  String get requestGone => 'इस अनुरोध का जवाब दिया जा चुका है, या यह बंद हो गया है।';

  @override
  String get declineWhyTitle => 'क्यों नहीं ले सकते?';

  @override
  String get declineNote => 'ग्राहक आपका कारण देखेंगे।';

  @override
  String get declineTooBusy => 'अभी बहुत व्यस्त हैं';

  @override
  String get declineNotOffered => 'हम यह काम नहीं करते';

  @override
  String get declineOutsideArea => 'पिकअप के लिए बहुत दूर';

  @override
  String get declineTimeUnavailable => 'वह समय ठीक नहीं';

  @override
  String get declineOtherHint => 'ग्राहक को कारण बताएँ';

  @override
  String customerNamed(String name) {
    return 'ग्राहक: $name';
  }

  @override
  String get customerNotesTitle => 'ग्राहक के नोट';

  @override
  String get findAnotherShop => 'दूसरी दुकान खोजें';

  @override
  String get notificationsTitle => 'सूचनाएँ';

  @override
  String notificationsUnread(int count) {
    return 'सूचनाएँ, $count बिना पढ़ी';
  }

  @override
  String get notificationsEmptyTitle => 'अभी कोई सूचना नहीं';

  @override
  String get notificationsEmptyBody => 'आपके ऑर्डर की जानकारी यहाँ दिखेगी।';

  @override
  String get notificationsLoadError => 'सूचनाएँ नहीं खुल सकीं';

  @override
  String get markAllRead => 'सब पढ़ा हुआ मानें';

  @override
  String notifNewRequest(String code) {
    return 'नया अनुरोध $code';
  }

  @override
  String notifRequestAccepted(String shop) {
    return '$shop ने आपका अनुरोध स्वीकार किया';
  }

  @override
  String notifRequestDeclined(String shop) {
    return '$shop आपका अनुरोध नहीं ले सकती';
  }

  @override
  String notifRequestExpired(String shop) {
    return '$shop से जवाब नहीं';
  }

  @override
  String notifRequestMissed(String code) {
    return 'अनुरोध $code बिना जवाब बंद हुआ';
  }

  @override
  String notifRequestCancelled(String code) {
    return 'ग्राहक ने अनुरोध $code रद्द किया';
  }

  @override
  String notifOrderCancelledByShop(String shop, String code) {
    return '$shop ने ऑर्डर $code रद्द किया';
  }

  @override
  String notifItemsReceived(String shop) {
    return '$shop को आपका सामान मिल गया';
  }

  @override
  String notifOrderReady(String code) {
    return 'ऑर्डर $code तैयार है';
  }

  @override
  String notifChatMessage(String name) {
    return '$name का नया संदेश';
  }

  @override
  String get notifOther => 'आपके लिए नई जानकारी';

  @override
  String get askTheShop => 'दुकान से पूछें';

  @override
  String get chatWithShop => 'दुकान से चैट';

  @override
  String get chatWithCustomer => 'ग्राहक से चैट';

  @override
  String get chatsTitle => 'चैट';

  @override
  String get chatsEmptyTitle => 'अभी कोई चैट नहीं';

  @override
  String get chatsEmptyBodyCustomer => 'दुकान के पेज से सवाल पूछें, या ऑर्डर के बारे में चैट करें।';

  @override
  String get chatsEmptyBodyShop => 'ग्राहकों के सवाल और ऑर्डर चैट यहाँ दिखेंगे।';

  @override
  String get chatsLoadError => 'चैट नहीं खुल सकीं';

  @override
  String get chatLoadError => 'यह चैट नहीं खुल सकी';

  @override
  String chatAboutOrder(String code) {
    return 'ऑर्डर $code';
  }

  @override
  String get chatQuestion => 'बुकिंग से पहले सवाल';

  @override
  String get chatPhotoPreview => 'फ़ोटो';

  @override
  String chatYouPrefix(String text) {
    return 'आप: $text';
  }

  @override
  String get chatUnread => 'नया';

  @override
  String get chatHint => 'संदेश लिखें';

  @override
  String get chatSend => 'भेजें';

  @override
  String get chatAddPhoto => 'फ़ोटो जोड़ें';

  @override
  String get chatTakePhoto => 'फ़ोटो लें';

  @override
  String get chatChoosePhoto => 'गैलरी से चुनें';

  @override
  String get chatSendFailed => 'नहीं भेजा जा सका। फिर कोशिश करें।';

  @override
  String get chatTooFast => 'बहुत जल्दी भेज रहे हैं। एक मिनट रुकें।';

  @override
  String get chatClosed => 'ऑर्डर खत्म होने के 7 दिन बाद यह चैट बंद हो गई।';

  @override
  String get chatBlockedByMe => 'आपने यह चैट ब्लॉक की है। कोई संदेश नहीं भेज सकता।';

  @override
  String get chatBlockedByOther => 'यह चैट ब्लॉक है। आप संदेश नहीं भेज सकते।';

  @override
  String get chatBlock => 'चैट ब्लॉक करें';

  @override
  String get chatUnblock => 'अनब्लॉक';

  @override
  String get chatBlockTitle => 'यह चैट ब्लॉक करें?';

  @override
  String get chatBlockBody => 'अनब्लॉक करने तक कोई संदेश नहीं भेज सकेगा। ऑर्डर पर असर नहीं पड़ेगा।';

  @override
  String get chatMenu => 'चैट विकल्प';

  @override
  String get chatReport => 'संदेश की शिकायत करें';

  @override
  String get chatReportTitle => 'इस संदेश में क्या गलत है?';

  @override
  String get chatReportNote => 'जाँच के लिए Dwaartak यह चैट पढ़ेगा। दूसरी तरफ़ को नहीं बताया जाएगा कि शिकायत किसने की।';

  @override
  String get chatReportAbusive => 'अभद्र या गाली';

  @override
  String get chatReportSpam => 'स्पैम या विज्ञापन';

  @override
  String get chatReportUnsafe => 'मुझे असुरक्षित लगता है';

  @override
  String get chatReportOther => 'कुछ और';

  @override
  String get chatReportNoteHint => 'बताएँ क्या हुआ';

  @override
  String get chatReportNoteError => 'बताएँ क्या हुआ (कम से कम 2 अक्षर)।';

  @override
  String get chatReportSend => 'शिकायत भेजें';

  @override
  String get chatReported => 'धन्यवाद। हम देखेंगे।';

  @override
  String get chatReportedAlready => 'आप इस संदेश की शिकायत पहले ही कर चुके हैं।';

  @override
  String get chatReportFailed => 'शिकायत नहीं भेजी जा सकी। फिर कोशिश करें।';

  @override
  String chatStaffCode(String code) {
    return '$code';
  }

  @override
  String get chatPhotoUnavailable => 'फ़ोटो उपलब्ध नहीं';

  @override
  String get chatPrivacy => 'फ़ोन नंबर छिपे रहते हैं। काम के बारे में चैट करें।';

  @override
  String chatsUnread(int count) {
    return 'चैट, $count बिना पढ़ी';
  }

  @override
  String get chatOpenFailed => 'चैट नहीं खुली। फिर कोशिश करें।';

  @override
  String get toReceiveTitle => 'सामान का इंतज़ार';

  @override
  String get inProgressTitle => 'काम चल रहा है';

  @override
  String get readyToCollectTitle => 'ले जाने के लिए तैयार';

  @override
  String get receiveItems => 'सामान लें';

  @override
  String get receiveIntro => 'जो आया उसे गिनें या तौलें। बिल इन्हीं से बनेगा।';

  @override
  String get actualWeight => 'वज़न';

  @override
  String get piecesLabel => 'नग';

  @override
  String get tagNoLabel => 'टैग नंबर';

  @override
  String get priceEachLabel => 'हर एक की कीमत';

  @override
  String get priceMissing => 'हर चीज़ की कीमत लिखें।';

  @override
  String estimateWas(String amount) {
    return 'अनुमान $amount';
  }

  @override
  String get finalAmountLabel => 'अंतिम रकम';

  @override
  String get overEstimateWarning =>
      'यह अनुमान से 15% से ज़्यादा है। काम शुरू करने से पहले ग्राहक ऐप में मंज़ूरी देंगे।';

  @override
  String get overReasonLabel => 'ज़्यादा क्यों? (ग्राहक पढ़ेंगे)';

  @override
  String get overReasonHint => 'उम्मीद से भारी, ज़्यादा नग…';

  @override
  String get reasonRequiredError => 'कारण लिखें (कम से कम 2 अक्षर)।';

  @override
  String get itemPhotos => 'सामान की फ़ोटो';

  @override
  String get damagePhoto => 'नुकसान की फ़ोटो';

  @override
  String get photosNote => 'फ़ोटो आपकी और ग्राहक की सुरक्षा करती हैं: काम शुरू करने से पहले लें।';

  @override
  String photosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count फ़ोटो', one: '1 फ़ोटो');
    return '$_temp0';
  }

  @override
  String get photoAddFailed => 'फ़ोटो नहीं जुड़ी। फिर कोशिश करें।';

  @override
  String get saveAndReceive => 'सेव करें और लें';

  @override
  String get receivedToast => 'सामान ले लिया। ग्राहक को बता दिया।';

  @override
  String get approvalSentToast => 'मंज़ूरी के लिए ग्राहक को भेजा।';

  @override
  String awaitingApproval(String amount) {
    return 'ग्राहक के $amount मंज़ूर करने का इंतज़ार';
  }

  @override
  String get startWork => 'काम शुरू करें';

  @override
  String get markReady => 'तैयार करें';

  @override
  String get startedToast => 'काम चालू के रूप में दर्ज।';

  @override
  String get readyToast => 'तैयार दर्ज हुआ। ग्राहक को बता दिया।';

  @override
  String get changeReadyDate => 'तैयार तारीख बदलें';

  @override
  String get newReadyDateTitle => 'नई तैयार तारीख';

  @override
  String get reviseReasonLabel => 'कारण (ग्राहक देखेंगे)';

  @override
  String get reviseReasonHint => 'उम्मीद से ज़्यादा काम, मशीन की मरम्मत…';

  @override
  String get reviseNote => 'तारीख बदलने से आपका समय पर काम वाला स्कोर घटता है।';

  @override
  String get saveNewDate => 'नई तारीख सेव करें';

  @override
  String get revisedToast => 'तैयार तारीख बदली। ग्राहक को बता दिया।';

  @override
  String get undoLastChange => 'आखिरी बदलाव वापस लें';

  @override
  String get undoTitle => 'आखिरी बदलाव वापस लें?';

  @override
  String undoBody(String status) {
    return 'ऑर्डर “$status” पर लौट जाएगा। कर्मचारी का बदलाव 30 मिनट तक वापस लिया जा सकता है।';
  }

  @override
  String get undoReasonLabel => 'क्यों?';

  @override
  String get undoneToast => 'बदलाव वापस लिया।';

  @override
  String get historyTitle => 'इतिहास';

  @override
  String get eventCreated => 'अनुरोध भेजा';

  @override
  String eventDateRevised(String note) {
    return 'तैयार तारीख बदली: $note';
  }

  @override
  String get eventAmount => 'अंतिम रकम तय हुई';

  @override
  String eventRevert(String note) {
    return 'बदलाव वापस लिया: $note';
  }

  @override
  String eventBy(String what, String who) {
    return '$what · $who';
  }

  @override
  String tagShort(String tag) {
    return 'टैग $tag';
  }

  @override
  String get approveAmountTitle => 'अंतिम रकम मंज़ूर करें';

  @override
  String approveAmountBody(String finalAmount, String estimate) {
    return 'दुकान की अंतिम रकम $finalAmount है। अनुमान $estimate था।';
  }

  @override
  String approveReason(String reason) {
    return 'दुकान का कारण: $reason';
  }

  @override
  String get approveAmountNote =>
      'आपकी मंज़ूरी के बाद दुकान काम शुरू करेगी। सहमत नहीं हैं तो मुफ़्त में रद्द कर सकते हैं।';

  @override
  String approveAction(String amount) {
    return '$amount मंज़ूर करें';
  }

  @override
  String get approvedToast => 'मंज़ूर। दुकान काम शुरू कर सकती है।';

  @override
  String get approveFailed => 'मंज़ूरी नहीं हुई। फिर कोशिश करें।';

  @override
  String notifApproveAmount(String code) {
    return '$code की अंतिम रकम मंज़ूर करें';
  }

  @override
  String notifAmountApproved(String code) {
    return 'ग्राहक ने $code की रकम मंज़ूर की';
  }

  @override
  String notifReadyDateRevised(String shop, String code) {
    return '$shop ने $code की तैयार तारीख बदली';
  }

  @override
  String get progressTitle => 'प्रगति';

  @override
  String get orderPhotosTitle => 'फ़ोटो';

  @override
  String photoCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get photoOfItems => 'आपके सामान की फ़ोटो';

  @override
  String get photoOfDamage => 'दुकान ने जो नुकसान देखा उसकी फ़ोटो';

  @override
  String get damageNoted => 'सामान लेते समय दुकान ने नुकसान देखा। फ़ोटो देखें।';

  @override
  String readyMoved(String date, String reason) {
    return '$date तक बढ़ा: $reason';
  }

  @override
  String get helpTitle => 'हम कैसे मदद करें?';

  @override
  String get helpReport => 'Dwaartak को समस्या बताएँ';

  @override
  String get helpReportBody => 'Dwaartak सहायता इसे देखेगी। दुकान को आपकी शिकायत नहीं दिखेगी।';

  @override
  String get helpChatBody => 'समय, सामान या बिल के बारे में पूछें।';

  @override
  String get issueTitle => 'क्या गड़बड़ हुई?';

  @override
  String get issueLate => 'देर हो रही है';

  @override
  String get issuePoorWork => 'काम या फ़िटिंग खराब';

  @override
  String get issueDamaged => 'कुछ खराब हो गया';

  @override
  String get issueOvercharged => 'मुझसे ज़्यादा पैसे लिए गए';

  @override
  String get issueLostItem => 'कुछ गुम है';

  @override
  String get issueNoShow => 'दुकान नहीं आई या बंद थी';

  @override
  String get issueOther => 'कुछ और';

  @override
  String get issueNoteLabel => 'और बताएँ';

  @override
  String get issueNoteHint => 'क्या हुआ, कब?';

  @override
  String get issueAddPhoto => 'फ़ोटो जोड़ें';

  @override
  String get issuePhotosNote => 'ज़्यादा से ज़्यादा 3 फ़ोटो।';

  @override
  String get issueSend => 'शिकायत भेजें';

  @override
  String get issueSent => 'धन्यवाद। Dwaartak सहायता इसे देखेगी।';

  @override
  String get issueAlreadyOpen => 'इस ऑर्डर के लिए आपकी शिकायत पहले से खुली है।';

  @override
  String get issueFailed => 'शिकायत नहीं भेजी जा सकी। फिर कोशिश करें।';

  @override
  String get issueReasonError => 'क्या गड़बड़ हुई चुनें।';

  @override
  String get yourReportTitle => 'आपकी शिकायत';

  @override
  String get issueOpen => 'भेजी गई';

  @override
  String get issueInReview => 'देखी जा रही है';

  @override
  String get issueResolved => 'सुलझ गई';

  @override
  String issueAnswer(String answer) {
    return 'Dwaartak: $answer';
  }

  @override
  String get payDirectNote => 'पैसा सीधे दुकान को जाता है, Dwaartak से होकर नहीं।';

  @override
  String get payByUpi => 'UPI से दुकान को भुगतान करें';

  @override
  String get upiIdLabel => 'दुकान की UPI ID';

  @override
  String get copyUpi => 'UPI ID कॉपी करें';

  @override
  String get upiCopied => 'UPI ID कॉपी हो गई';

  @override
  String get upiNotSet => 'इस दुकान ने UPI ID नहीं दी है। दुकान पर नकद दें।';

  @override
  String get upiOpenFailed => 'कोई UPI ऐप नहीं मिला। UPI ID कॉपी करके अपने UPI ऐप से भुगतान करें।';

  @override
  String get payAfterReceive => 'दुकान को सामान मिलने और रकम पक्की होने के बाद भुगतान करें।';

  @override
  String paidLine(String amount, String mode) {
    return '$amount दिया · $mode';
  }

  @override
  String get modeCash => 'नकद';

  @override
  String get modeUpi => 'UPI';

  @override
  String get modeOther => 'अन्य';

  @override
  String get collectedTitle => 'सब मिल गया?';

  @override
  String get collectedBody => 'पक्का करें, या कुछ गड़बड़ हो तो बताएँ। लेने के 3 दिन बाद ऑर्डर अपने आप बंद हो जाएगा।';

  @override
  String get confirmCollected => 'हाँ, सब मिल गया';

  @override
  String get collectedProblem => 'कुछ गड़बड़ है';

  @override
  String get confirmedToast => 'धन्यवाद! ऑर्डर पूरा हुआ।';

  @override
  String get disputedBody => 'आपने समस्या बताई है। Dwaartak इसे देख रहा है।';

  @override
  String get handOver => 'सौंपें';

  @override
  String get handOverSheetTitle => 'सामान सौंपें';

  @override
  String get amountCollected => 'मिली रकम';

  @override
  String get paidBy => 'कैसे दिया';

  @override
  String get handOverNote => 'ग्राहक आपको सीधे भुगतान करते हैं। मासिक हिसाब के लिए Dwaartak रकम दर्ज करता है।';

  @override
  String get handOverSave => 'सेव करें और सौंपें';

  @override
  String get handedOverToast => 'सौंप दिया। ग्राहक ऐप में पक्का कर सकते हैं।';

  @override
  String get amountError => 'मिली रकम लिखें।';

  @override
  String amountDiffers(String bill) {
    return 'यह बिल ($bill) से अलग है।';
  }

  @override
  String get useCurrentLocation => 'मेरी अभी की जगह इस्तेमाल करें';

  @override
  String get locationAdded => 'सही जगह जुड़ गई';

  @override
  String get removeLocation => 'जगह हटाएँ';

  @override
  String get locationHelp =>
      'पते पर खड़े होकर टैप करें। दुकान को इस जगह का Google Maps लिंक मिलेगा। फ़्लैट नंबर और पहचान की जगह फिर भी लिखें।';

  @override
  String get locationAllowExact => 'सही जगह जोड़ने के लिए Dwaartak को लोकेशन की अनुमति दें।';

  @override
  String get locationNeedPrecise => 'सही जगह के लिए Dwaartak के लिए Precise location चालू करें।';

  @override
  String get locationTryAgain => 'जगह नहीं मिली। खिड़की के पास फिर कोशिश करें, या पता लिख दें।';

  @override
  String get pickupSpot => 'पिकअप की सही जगह';

  @override
  String get navReports => 'शिकायतें';

  @override
  String get dashOrdersToday => 'आज के ऑर्डर';

  @override
  String get dashOrdersMonth => 'इस महीने के ऑर्डर';

  @override
  String get dashOrdersActive => 'चालू ऑर्डर';

  @override
  String get dashIssues => 'ऑर्डर की समस्याएँ';

  @override
  String get dashChatReports => 'शिकायत वाली चैट';

  @override
  String get ordersSearchHint => 'ऑर्डर कोड, दुकान, ग्राहक का नाम या मोबाइल';

  @override
  String get filterAll => 'सभी';

  @override
  String get filterActive => 'चालू';

  @override
  String get filterDone => 'पूरे';

  @override
  String get filterProblem => 'समस्या';

  @override
  String get tabShopComplaints => 'दुकान की शिकायतें';

  @override
  String get tabOrderProblems => 'ऑर्डर की समस्याएँ';

  @override
  String get tabReportedChats => 'शिकायत वाली चैट';

  @override
  String get openOrder => 'ऑर्डर खोलें';

  @override
  String get issueResolve => 'सुलझाएँ';

  @override
  String get issueResolveTitle => 'ग्राहक को जवाब दें';

  @override
  String get issueResolveBody => 'ग्राहक आपका जवाब देखेगा। रुका हुआ ऑर्डर पूरा हो जाएगा।';

  @override
  String get issueReview => 'देखा जा रहा है चिह्नित करें';

  @override
  String get orderOnHold => 'सुलझने तक रुका हुआ';

  @override
  String get reportedByCustomer => 'ग्राहक ने शिकायत की';

  @override
  String get reportedByShop => 'दुकान ने शिकायत की';

  @override
  String get showChat => 'चैट दिखाएँ';

  @override
  String chatBetween(String shop, String customer) {
    return '$shop और $customer';
  }

  @override
  String fromShopCode(String code) {
    return 'दुकान · $code';
  }

  @override
  String get fromCustomer => 'ग्राहक';

  @override
  String discountLine(int pct) {
    return 'ऐप छूट: $pct%';
  }

  @override
  String get changeDiscount => 'छूट बदलें';

  @override
  String get fieldDiscount => 'छूट (0–30 %)';

  @override
  String get colShop => 'दुकान';

  @override
  String get totalLabel => 'कुल';

  @override
  String get prevMonth => 'पिछला महीना';

  @override
  String get nextMonth => 'अगला महीना';

  @override
  String get switchToShop => 'दुकान मोड पर जाएँ';

  @override
  String switchToShopMany(int count) {
    return '$count दुकानें';
  }

  @override
  String get switchToCustomer => 'ग्राहक मोड पर जाएँ';

  @override
  String get switchToCustomerSub => 'अपने ऑर्डर बुक और ट्रैक करें';

  @override
  String get registerYourShop => 'अपनी दुकान रजिस्टर करें';

  @override
  String get registerYourShopSub => 'दुकान है या दुकान पर काम करते हैं? Dwaartak पर ऑर्डर पाएँ।';

  @override
  String get backToCustomer => 'ग्राहक मोड पर लौटें';

  @override
  String get modeSwitchedShop => 'दुकान मोड';

  @override
  String get modeSwitchedCustomer => 'ग्राहक मोड';

  @override
  String modeUnread(int count) {
    return '$count नई';
  }

  @override
  String get feeTitle => 'मासिक शुल्क';

  @override
  String feeIntro(String fee) {
    return 'महीने का $fee, आपके ऑर्डर पर कोई कमीशन नहीं। जिस महीने दुकान लाइव होती है, वह मुफ़्त है।';
  }

  @override
  String feeSummaryDue(String amount) {
    return '$amount बाकी';
  }

  @override
  String get feeAllPaid => 'सब चुका दिया';

  @override
  String get feeNotStarted => 'लाइव होने के अगले महीने से शुरू';

  @override
  String get feeNone => 'अभी कुछ नहीं देना। दुकान लाइव होने के अगले महीने से शुल्क शुरू होगा।';

  @override
  String get feeStatusDue => 'बाकी';

  @override
  String get feeStatusPaid => 'चुकाया';

  @override
  String get feeStatusWaived => 'माफ़';

  @override
  String feePayUpi(String amount) {
    return 'UPI से $amount चुकाएँ';
  }

  @override
  String get feePayNote => 'पैसे पहुँचने पर द्वारतक इसे चुकाया हुआ दिखाएगा, आमतौर पर एक दिन में।';

  @override
  String get feeNoUpi => 'कैसे चुकाना है, द्वारतक आपको बताएगा।';

  @override
  String get feeLoadError => 'मासिक शुल्क लोड नहीं हुआ। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String feeUpiNote(String shop, String month) {
    return 'Dwaartak fee $shop $month';
  }

  @override
  String get navFees => 'मासिक शुल्क';

  @override
  String get feesNote =>
      'हर दुकान ₹99 महीना, लाइव होने के अगले महीने से। पैसे आने पर चुकाया दर्ज करें; बाकी रहने पर अपने-आप कुछ नहीं होता।';

  @override
  String feesSummary(int paid, int due, int waived) {
    return '$paid चुकाया · $due बाकी · $waived माफ़';
  }

  @override
  String get feeMarkPaid => 'चुकाया दर्ज करें';

  @override
  String get feeWaive => 'माफ़ करें';

  @override
  String get feeMarkDue => 'फिर से बाकी करें';

  @override
  String get feeHowPaid => 'कैसे चुकाया?';

  @override
  String get feeMethodUpi => 'UPI';

  @override
  String get feeMethodCash => 'नकद';

  @override
  String get feeMethodOther => 'अन्य';

  @override
  String get feeReasonPaid => 'UPI रेफ़रेंस या किसने लिया, लिखें।';

  @override
  String shopFeeLine(String status) {
    return 'मासिक शुल्क: $status';
  }

  @override
  String get shopKindLabel => 'यह किस तरह की दुकान है?';

  @override
  String get shopKindHairSalon => 'हेयर सैलून';

  @override
  String get shopKindBeautyParlour => 'ब्यूटी पार्लर';

  @override
  String get shopKindTailor => 'दर्ज़ी या लॉन्ड्री';

  @override
  String get shopKindError => 'दुकान का प्रकार चुनें।';

  @override
  String get whoYouServe => 'आप किसे सेवा देते हैं?';

  @override
  String get serveError => 'चुनें कि आप किसे सेवा देते हैं।';

  @override
  String get audienceUnisex => 'यूनिसेक्स';

  @override
  String get audienceLabel => 'किसके लिए';

  @override
  String get serviceTemplatesLabel => 'आम सेवाएँ';

  @override
  String get serviceTemplatesHelper => 'नाम, समय और किसके लिए भरने के लिए एक पर टैप करें। आप सब कुछ बदल सकते हैं।';

  @override
  String get serviceDescriptionLabel => 'क्या शामिल है';

  @override
  String get serviceDescriptionHelper => 'ग्राहक बुक करने से पहले इसे पढ़ते हैं। वैकल्पिक।';

  @override
  String get durationLabel => 'कितना समय लगता है';

  @override
  String get durationHelper => 'ग्राहक वही समय बुक कर सकते हैं जब पूरी सेवा के दौरान आप खुले हों।';

  @override
  String minutesShort(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String hoursShort(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours घंटे', one: '1 घंटा');
    return '$_temp0';
  }

  @override
  String hoursMinutesShort(int hours, int minutes) {
    return '$hours घंटे $minutes मिनट';
  }

  @override
  String minutesLess(int minutes) {
    return '$minutes मिनट कम';
  }

  @override
  String minutesMore(int minutes) {
    return '$minutes मिनट ज़्यादा';
  }

  @override
  String get seatFewer => 'एक सीट कम';

  @override
  String get seatMore => 'एक सीट ज़्यादा';

  @override
  String get bookingSettingsTitle => 'बुकिंग सेटिंग्स';

  @override
  String get bookingSettingsBody => 'ग्राहक आपके साथ समय कैसे बुक करते हैं।';

  @override
  String bookingSettingsSummary(int seats, int minutes) {
    return '$seats सीट · हर $minutes मिनट';
  }

  @override
  String get seatsLabel => 'सीटें';

  @override
  String get seatsHelper => 'एक साथ कितने ग्राहकों को सेवा दे सकते हैं।';

  @override
  String get slotStepLabel => 'शुरू होने का समय हर';

  @override
  String get slotStepHelper => 'खुलने के समय से गिनकर ग्राहक इन समयों पर बुकिंग शुरू कर सकते हैं।';

  @override
  String get slotStepOther => 'अन्य';

  @override
  String get slotPreviewLabel => 'ग्राहक देखेंगे';

  @override
  String get slotPreviewNoHours => 'समय देखने के लिए खुलने का समय सेट करें।';

  @override
  String get bookingSettingsSaved => 'बुकिंग सेटिंग्स सेव हो गईं।';

  @override
  String get adminShopKind => 'दुकान का प्रकार';

  @override
  String get adminAllKinds => 'सभी प्रकार';
}
