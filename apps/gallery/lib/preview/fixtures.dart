import 'package:gys_gallery/preview/gallery_strings.dart';

/// Sample content for design previews only — not app copy.
///
/// App strings live in ARB files (packages/l10n). These fixtures exist so the
/// gallery can show Odia before the l10n package lands. Odia here is a
/// machine draft: TODO(l10n-review) by a native speaker.
/// Shop names, prices and numbers are placeholders, never presented as real.
class PreviewCopy {
  const new _(this.languageCode, this._m);

  factory of(String languageCode) => PreviewCopy._(languageCode, switch (languageCode) {
    'or' => {..._or, ...galleryOr},
    'hi' => galleryHi,
    _ => {..._en, ...galleryEn},
  });

  /// "en", "or" or "hi".
  final String languageCode;

  final Map<String, String> _m;

  String operator [](String key) => _m[key] ?? _en[key] ?? galleryEn[key] ?? key;

  /// Fills a "{n}" placeholder.
  String count(String key, int n) => this[key].replaceAll('{n}', '$n');

  static const _en = <String, String>{
    'area': 'Saheed Nagar',
    'notifications': 'Notifications',
    'heading': 'Clothes care near you',
    'searchHint': 'Blouse stitching, pico, dry clean…',
    'stitching': 'Stitching',
    'stitchingFrom': 'from ₹350',
    'alteration': 'Alterations',
    'alterationFrom': 'from ₹60',
    'laundry': 'Laundry',
    'laundryFrom': 'from ₹80/kg',
    'embroidery': 'Embroidery',
    'embroideryFrom': 'from ₹900',
    'fabric': 'Fabrics',
    'fabricFrom': 'from ₹180/m',
    'champions': 'Ready-date champions',
    'nearYou': 'Near you',
    'seeAll': 'See all',
    'noPhotos': 'No photos yet',
    'verified': 'Verified',
    'shop1': 'Sample Ladies Tailors',
    'shop1Area': 'Saheed Nagar · 1.2 km',
    'shop1Price': 'from ₹450',
    'shop1Ready': 'Ready by Fri, 12 Dec',
    'shop2': 'Sample Aari Works',
    'shop2Area': 'Nayapalli · 3.4 km',
    'shop2Price': 'from ₹1,200',
    'shop2Ready': 'Ready by Tue, 16 Dec',
    'shop3': 'Sample Dry Cleaners',
    'shop3Area': 'Saheed Nagar · 0.8 km',
    'shop3Price': 'from ₹80/kg',
    'shop3Ready': 'Ready by Thu, 4 Dec',
    'shop4': 'Sample Handloom House',
    'shop4Area': 'Patia · 5.1 km',
    'shop4Price': 'from ₹180/m',
    'shop4Ready': 'Collect today',
    'onTime96': '96% on time',
    'onTime91': '91% on time',
    'onTime98': '98% on time',
    'orderItem': 'Blouse',
    'orderCode': 'BBS-2412-0042',
    'orderReady': 'Ready by Tue, 9 Dec',
    'revised': 'revised',
    'inProgress': 'In progress',
    'stepProgress': 'Step 4 of 7',
    'home': 'Home',
    'search': 'Search',
    'orders': 'Orders',
    'profile': 'Profile',
    // Order detail
    'back': 'Back',
    'orderDetail': 'Your order',
    'callShop': 'Call shop',
    'whatsappShop': 'WhatsApp shop',
    'stepRequested': 'Request sent',
    'stepRequestedDate': 'Mon, 1 Dec · 10:20 AM',
    'stepConfirmed': 'Quote accepted',
    'stepConfirmedDate': 'Mon, 1 Dec · 6:05 PM',
    'stepMeasured': 'Measured at shop',
    'stepMeasuredDate': 'Tue, 2 Dec · 11:40 AM',
    'stepInProgress': 'Stitching in progress',
    'stepInProgressDate': 'Ready by Tue, 9 Dec (was Mon, 8 Dec)',
    'stepInProgressNote': 'Waiting for matching lining from the market.',
    'stepTrial': 'Trial',
    'stepReady': 'Ready for pickup',
    'stepDelivered': 'Delivered',
    'amount': '₹1,250',
    'amountLabel': 'Quoted price',
    'payAtShop': 'Pay at shop',
    'getHelp': 'Get help with this order',
  };

  // TODO(l10n-review): machine-drafted Odia, review with a native speaker.
  static const _or = <String, String>{
    'area': 'ସହିଦ ନଗର',
    'notifications': 'ବିଜ୍ଞପ୍ତି',
    'heading': 'ଆପଣଙ୍କ ପାଖରେ ପୋଷାକ ସେବା',
    'searchHint': 'ବ୍ଲାଉଜ ସିଲେଇ, ପିକୋ, ଡ୍ରାଏ କ୍ଲିନ…',
    'stitching': 'ସିଲେଇ',
    'stitchingFrom': '₹350ରୁ',
    'alteration': 'ଅଲଟରେସନ',
    'alterationFrom': '₹60ରୁ',
    'laundry': 'ଲଣ୍ଡ୍ରି',
    'laundryFrom': '₹80/କି.ଗ୍ରାରୁ',
    'embroidery': 'କାରୁକାର୍ଯ୍ୟ',
    'embroideryFrom': '₹900ରୁ',
    'fabric': 'କପଡ଼ା',
    'fabricFrom': '₹180/ମି.ରୁ',
    'champions': 'ସମୟରେ ଦେଉଥିବା ଦୋକାନ',
    'nearYou': 'ଆପଣଙ୍କ ପାଖରେ',
    'seeAll': 'ସବୁ ଦେଖନ୍ତୁ',
    'noPhotos': 'ଏପର୍ଯ୍ୟନ୍ତ ଫଟୋ ନାହିଁ',
    'verified': 'ଯାଞ୍ଚ ହୋଇଛି',
    'shop1': 'ନମୁନା ଲେଡିଜ ଟେଲର୍ସ',
    'shop1Area': 'ସହିଦ ନଗର · 1.2 କି.ମି',
    'shop1Price': '₹450ରୁ',
    'shop1Ready': 'ଶୁକ୍ର, 12 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'shop2': 'ନମୁନା ଆରି ୱର୍କସ',
    'shop2Area': 'ନୟାପଲ୍ଲୀ · 3.4 କି.ମି',
    'shop2Price': '₹1,200ରୁ',
    'shop2Ready': 'ମଙ୍ଗଳ, 16 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'shop3': 'ନମୁନା ଡ୍ରାଏ କ୍ଲିନର୍ସ',
    'shop3Area': 'ସହିଦ ନଗର · 0.8 କି.ମି',
    'shop3Price': '₹80/କି.ଗ୍ରାରୁ',
    'shop3Ready': 'ଗୁରୁ, 4 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'shop4': 'ନମୁନା ହ୍ୟାଣ୍ଡଲୁମ ହାଉସ',
    'shop4Area': 'ପାଟିଆ · 5.1 କି.ମି',
    'shop4Price': '₹180/ମି.ରୁ',
    'shop4Ready': 'ଆଜି ନିଅନ୍ତୁ',
    'onTime96': '96% ସମୟରେ',
    'onTime91': '91% ସମୟରେ',
    'onTime98': '98% ସମୟରେ',
    'orderItem': 'ବ୍ଲାଉଜ',
    'orderReady': 'ମଙ୍ଗଳ, 9 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'revised': 'ବଦଳିଛି',
    'inProgress': 'କାମ ଚାଲିଛି',
    'stepProgress': '7ରୁ 4ର୍ଥ ପଦକ୍ଷେପ',
    'home': 'ହୋମ',
    'search': 'ଖୋଜନ୍ତୁ',
    'orders': 'ଅର୍ଡର',
    'profile': 'ପ୍ରୋଫାଇଲ',
  };
}
