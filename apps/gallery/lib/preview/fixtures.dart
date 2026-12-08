import 'package:gys_gallery/preview/gallery_strings.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart' show Locale;

/// Sample content for design previews only — not app copy.
///
/// UI strings come from the ARB files in packages/l10n; prices and dates go
/// through `GysFormat`. What remains here is sample content (shop names,
/// people, notes) in three languages. Odia and Hindi are machine drafts:
/// marked for native-speaker review (see gallery_strings.dart). Shops, prices and numbers are placeholders.
class PreviewCopy {
  const new _(this.languageCode, this.l10n, this._m);

  factory of(String languageCode) {
    final l = lookupAppLocalizations(Locale(languageCode));
    final sample = switch (languageCode) {
      'or' => {..._or, ...galleryOr},
      'hi' => galleryHi,
      _ => {..._en, ...galleryEn},
    };
    final was = sample['wasWord'] ?? galleryEn['wasWord']!;
    return PreviewCopy._(languageCode, l, {...sample, ..._fromArb(l), ..._formatted(l, was)});
  }

  /// Fixed "now" for previews and goldens: Fri 4 Dec 2026, 10:00 IST.
  static final now = DateTime.utc(2026, 12, 4, 4, 30);

  final AppLocalizations l10n;

  static Map<String, String> _fromArb(AppLocalizations l) => {
    'home': l.home,
    'search': l.search,
    'orders': l.orders,
    'profile': l.profile,
    'back': l.back,
    'close': l.close,
    'seeAll': l.seeAll,
    'notifications': l.notifications,
    'verified': l.verified,
    'saveShop': l.saveShop,
    'shopSaved': l.shopSaved,
    'bookVisit': l.bookVisit,
    'sendQuote': l.sendQuote,
    'cancelOrder': l.cancelOrder,
    'keepOrder': l.keepOrder,
    'addPhoto': l.addPhoto,
    'callShop': l.callShop,
    'whatsappShop': l.whatsappShop,
    'retry': l.retry,
    'undo': l.undo,
    'getHelp': l.getHelp,
    'statusWord': l.statusWord,
    'inProgress': l.inProgress,
    'statusRequested': l.statusRequested,
    'statusReady': l.statusReady,
    'revised': l.revised,
    'payAtShop': l.payAtShop,
    'chooseArea': l.chooseArea,
    'areaSheetTitle': l.areaSheetTitle,
    'areaSearch': l.areaSearch,
    'areaNoResults': l.areaNoResults,
    'fieldName': l.fieldName,
    'fieldPhone': l.fieldPhone,
    'fieldPhoneError': l.fieldPhoneError,
    'otpError': l.otpError,
    'emptyOrdersTitle': l.emptyOrdersTitle,
    'emptyOrdersBody': l.emptyOrdersBody,
    'findShop': l.findShop,
    'errorTitle': l.errorTitle,
    'errorBody': l.errorBody,
    'offline': l.offline,
    'loadingShops': l.loadingShops,
    'settingsLanguage': l.settingsLanguage,
    'settingsHelp': l.settingsHelp,
    'checklistTitle': l.checklistTitle,
    'setupHours': l.setupHours,
    'setupWorkPhotos': l.setupWorkPhotos,
    'setupLocation': l.setupLocation,
    'setupWorkCount': l.setupCount(3, 5),
    'setupOptional': l.setupOptional,
    'setupDone': l.setupDone,
    'setupToDo': l.setupToDo,
    'logout': l.logout,
    'removeOne': l.removeOne,
    'addOne': l.addOne,
    'closePhotos': l.closePhotos,
    'noPhotos': l.noPhotos,
    'unitIn': l.unitIn,
    'unitCm': l.unitCm,
    'kgUnit': l.kgUnit,
    'today': l.today,
    'tomorrow': l.tomorrow,
    'stepProgress': l.stepOfTotal(4, 7),
    'otpLabel': l.otpSentTo('98xxxxxx21'),
    'rated45': l.ratedOutOf5('4.5'),
    'rated3': l.ratedOutOf5('3'),
    'rated5': l.ratedOutOf5('5'),
  };

  /// Sample prices (paise) and dates (UTC) run through the real formatters.
  static Map<String, String> _formatted(AppLocalizations l, String was) {
    final f = GysFormat(l);
    DateTime dec(int day, [int hourUtc = 6, int minute = 0]) => DateTime.utc(2026, 12, day, hourUtc, minute);
    String ready(int day) => f.readyBy(dec(day), now: now);
    return {
      'stitchingFrom': f.fromPrice(35000),
      'alterationFrom': f.fromPrice(6000),
      'laundryFrom': l.fromPrice(f.perKg(8000)),
      'embroideryFrom': f.fromPrice(90000),
      'shop1Price': f.fromPrice(45000),
      'shop2Price': f.fromPrice(120000),
      'shop3Price': l.fromPrice(f.perKg(8000)),
      'longPrice': f.fromPrice(12500000),
      'shop1Ready': ready(12),
      'shop2Ready': ready(16),
      'shop3Ready': ready(4),
      'orderReady': ready(9),
      'amount': GysFormat.rupees(125000),
      // Order timeline: requested Tue 1 Dec 10:20, quote accepted 18:05,
      // measured Wed 2 Dec 11:40; ready date moved from 8 to 9 Dec.
      'stepRequestedDate': f.dayTime(dec(1, 4, 50), now: now),
      'stepConfirmedDate': f.dayTime(dec(1, 12, 35), now: now),
      'stepMeasuredDate': f.dayTime(dec(2, 6, 10), now: now),
      'stepInProgressDate': '${ready(9)} ($was ${f.day(dec(8), now: now)})',
    };
  }

  /// "en", "or" or "hi".
  final String languageCode;

  final Map<String, String> _m;

  String operator [](String key) => _m[key] ?? _en[key] ?? galleryEn[key] ?? key;

  /// "3 more photos", pluralised per language.
  String morePhotos(int n) => l10n.morePhotos(n);

  static const _en = <String, String>{
    'area': 'Saheed Nagar',
    'heading': 'Clothes care near you',
    'searchHint': 'Blouse stitching, pico, dry clean…',
    'stitching': 'Stitching',
    'alteration': 'Alterations',
    'laundry': 'Laundry',
    'embroidery': 'Embroidery',
    'fabric': 'Fabrics',
    'fabricFrom': 'from ₹180/m',
    'champions': 'Ready-date champions',
    'nearYou': 'Near you',
    'shop1': 'Sample Ladies Tailors',
    'shop1Area': 'Saheed Nagar · 1.2 km',
    'shop2': 'Sample Aari Works',
    'shop2Area': 'Nayapalli · 3.4 km',
    'shop3': 'Sample Dry Cleaners',
    'shop3Area': 'Saheed Nagar · 0.8 km',
    'shop4': 'Sample Handloom House',
    'shop4Area': 'Patia · 5.1 km',
    'shop4Price': 'from ₹180/m',
    'shop4Ready': 'Collect today',
    'onTime96': '96% on time',
    'onTime91': '91% on time',
    'onTime98': '98% on time',
    'orderItem': 'Blouse',
    'orderCode': 'BBS-2412-0042',
    // Order detail
    'orderDetail': 'Your order',
    'stepRequested': 'Request sent',
    'stepConfirmed': 'Quote accepted',
    'stepMeasured': 'Measured at shop',
    'stepInProgress': 'Stitching in progress',
    'stepInProgressNote': 'Waiting for matching lining from the market.',
    'stepTrial': 'Trial',
    'stepReady': 'Ready for pickup',
    'stepDelivered': 'Delivered',
    'amountLabel': 'Quoted price',
  };

  // TODO(l10n-review): machine-drafted Odia, review with a native speaker.
  static const _or = <String, String>{
    'area': 'ସହିଦ ନଗର',
    'heading': 'ଆପଣଙ୍କ ପାଖରେ ପୋଷାକ ସେବା',
    'searchHint': 'ବ୍ଲାଉଜ ସିଲେଇ, ପିକୋ, ଡ୍ରାଏ କ୍ଲିନ…',
    'stitching': 'ସିଲେଇ',
    'alteration': 'ଅଲଟରେସନ',
    'laundry': 'ଲଣ୍ଡ୍ରି',
    'embroidery': 'କାରୁକାର୍ଯ୍ୟ',
    'fabric': 'କପଡ଼ା',
    'fabricFrom': '₹180/ମି.ରୁ',
    'champions': 'ସମୟରେ ଦେଉଥିବା ଦୋକାନ',
    'nearYou': 'ଆପଣଙ୍କ ପାଖରେ',
    'shop1': 'ନମୁନା ଲେଡିଜ ଟେଲର୍ସ',
    'shop1Area': 'ସହିଦ ନଗର · 1.2 କି.ମି',
    'shop2': 'ନମୁନା ଆରି ୱର୍କସ',
    'shop2Area': 'ନୟାପଲ୍ଲୀ · 3.4 କି.ମି',
    'shop3': 'ନମୁନା ଡ୍ରାଏ କ୍ଲିନର୍ସ',
    'shop3Area': 'ସହିଦ ନଗର · 0.8 କି.ମି',
    'shop4': 'ନମୁନା ହ୍ୟାଣ୍ଡଲୁମ ହାଉସ',
    'shop4Area': 'ପାଟିଆ · 5.1 କି.ମି',
    'shop4Price': '₹180/ମି.ରୁ',
    'shop4Ready': 'ଆଜି ନିଅନ୍ତୁ',
    'onTime96': '96% ସମୟରେ',
    'onTime91': '91% ସମୟରେ',
    'onTime98': '98% ସମୟରେ',
    'orderItem': 'ବ୍ଲାଉଜ',
  };
}
