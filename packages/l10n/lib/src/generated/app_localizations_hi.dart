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
  String get brandTagline => 'कारीगरी, आपके क़रीब।';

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
      'आपके फ़ोन ने सिर्फ़ अनुमानित लोकेशन दी। द्वारतक प्रो के लिए Precise location चालू करें, दुकान के दरवाज़े के पास जाकर फिर कोशिश करें।';

  @override
  String get shopSpotDenied => 'द्वारतक प्रो के लिए लोकेशन बंद है। सेटिंग्स में अनुमति दें, या बाद में सेट करें।';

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
}
