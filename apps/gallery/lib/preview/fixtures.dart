/// Sample content for design previews only — not app copy.
///
/// App strings live in ARB files (packages/l10n). These fixtures exist so the
/// gallery can show Odia before the l10n package lands. Odia here is a
/// machine draft: TODO(l10n-review) by a native speaker.
/// Shop names and numbers are placeholders, never presented as real shops.
class PreviewCopy {
  const new _(this._m);

  factory of(String languageCode) => PreviewCopy._(languageCode == 'or' ? _or : _en);

  final Map<String, String> _m;

  String operator [](String key) => _m[key] ?? key;

  static const _en = <String, String>{
    'area': 'Saheed Nagar',
    'notifications': 'Notifications',
    'greeting': 'What needs stitching today?',
    'searchHint': 'Blouse stitching, pico, dry clean…',
    'stitching': 'Stitching',
    'alteration': 'Alterations',
    'laundry': 'Laundry',
    'embroidery': 'Embroidery',
    'fabric': 'Fabrics',
    'womenTailors': 'Women tailors',
    'openNow': 'Open now',
    'express': 'Express',
    'champions': 'Ready-date champions',
    'seeAll': 'See all',
    'shopName': 'Sample Ladies Tailors',
    'shopMeta': 'Saheed Nagar · 1.2 km · from ₹450',
    'photoPlaceholder': "Shop's work photo",
    'onTime': '96% on time',
    'readyBy': 'Ready by Fri, 12 Dec',
    'bookVisit': 'Book visit',
    'orderTitle': 'Blouse · BBS-2412-0042',
    'orderReady': 'Ready by Tue, 9 Dec',
    'inProgress': 'In progress',
    'home': 'Home',
    'search': 'Search',
    'orders': 'Orders',
    'profile': 'Profile',
    'verified': 'Verified',
    // Order detail
    'orderDetail': 'Your order',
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
    'callShop': 'Call shop',
    'getHelp': 'Get help',
  };

  // TODO(l10n-review): machine-drafted Odia, review with a native speaker.
  static const _or = <String, String>{
    'area': 'ସହିଦ ନଗର',
    'notifications': 'ବିଜ୍ଞପ୍ତି',
    'greeting': 'ଆଜି କ’ଣ ସିଲେଇ କରିବେ?',
    'searchHint': 'ବ୍ଲାଉଜ ସିଲେଇ, ପିକୋ, ଡ୍ରାଏ କ୍ଲିନ…',
    'stitching': 'ସିଲେଇ',
    'alteration': 'ଅଲଟରେସନ',
    'laundry': 'ଲଣ୍ଡ୍ରି',
    'embroidery': 'କାରୁକାର୍ଯ୍ୟ',
    'fabric': 'କପଡ଼ା',
    'womenTailors': 'ମହିଳା ଦରଜି',
    'openNow': 'ଏବେ ଖୋଲା',
    'express': 'ଏକ୍ସପ୍ରେସ',
    'champions': 'ସମୟରେ ଦେଉଥିବା ଦୋକାନ',
    'seeAll': 'ସବୁ ଦେଖନ୍ତୁ',
    'shopName': 'ନମୁନା ଲେଡିଜ ଟେଲର୍ସ',
    'shopMeta': 'ସହିଦ ନଗର · 1.2 କି.ମି · ₹450ରୁ',
    'photoPlaceholder': 'ଦୋକାନର କାମର ଫଟୋ',
    'onTime': '96% ସମୟରେ',
    'readyBy': 'ଶୁକ୍ର, 12 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'bookVisit': 'ଭିଜିଟ ବୁକ କରନ୍ତୁ',
    'orderTitle': 'ବ୍ଲାଉଜ · BBS-2412-0042',
    'orderReady': 'ମଙ୍ଗଳ, 9 ଡିସେ. ସୁଦ୍ଧା ପ୍ରସ୍ତୁତ',
    'inProgress': 'କାମ ଚାଲିଛି',
    'home': 'ହୋମ',
    'search': 'ଖୋଜନ୍ତୁ',
    'orders': 'ଅର୍ଡର',
    'profile': 'ପ୍ରୋଫାଇଲ',
    'verified': 'ଯାଞ୍ଚ ହୋଇଛି',
  };
}
