/// In-memory fakes of the core repositories, for widget tests and previews.
library;

import 'dart:async';
import 'dart:typed_data' show Uint8List;

import 'package:gys_core/gys_core.dart';

class FakeAuthRepository implements AuthRepository {
  new({String? signedInAs, this.validCode = '123456', this.googleAvailable = false, this.googleName})
    : _uid = signedInAs;

  @override
  final bool googleAvailable;
  @override
  String? googleName;

  /// Numbers that already belong to another account.
  final takenPhones = <String>{};

  /// What the Google sheet does next: null = the person closes it.
  String? googleAccount = 'google-user';

  /// Make linking Google fail after the code is accepted.
  bool linkFails = false;

  /// Calls, in order, for assertions.
  final calls = <String>[];
  String? confirmedPhone;

  /// Called when a mobile is verified for the signed-in account, so a fake
  /// account repository can mirror it into the profile (as the DB does).
  void Function(String phone)? onPhoneVerified;

  final String validCode;
  String? _uid;
  final _changes = StreamController<String?>.broadcast();

  /// Make the next [sendCode] fail with this.
  AppFailure? sendFailure;
  final sent = <String>[];

  @override
  String? get currentUserId => _uid;

  @override
  Stream<String?> userIdChanges() async* {
    yield _uid;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> sendCode(String phone) async {
    final f = sendFailure;
    if (f != null) return Err(f);
    sent.add(phone);
    return const Ok(null);
  }

  @override
  Future<Result<void>> verifyCode(String phone, String code) async {
    if (code != validCode) return const Err(ValidationFailure(field: 'code'));
    _uid = 'user-$phone';
    _changes.add(_uid);
    return const Ok(null);
  }

  /// Shop-code sign-in that works: (shop code, EMP ID, password) → user id.
  final staffLogins = <(String, String, String), String>{};

  /// Make shop-code sign-in answer "too many tries".
  bool staffLoginLimited = false;
  String? password;

  @override
  Future<Result<void>> signInWithShopCode(String shopCode, String employeeCode, String password) async {
    calls.add('signInWithShopCode');
    if (staffLoginLimited) return const Err(RateLimitedFailure());
    final uid = staffLogins[(shopCode.toUpperCase(), employeeCode.toUpperCase(), password)];
    if (uid == null) return const Err(ValidationFailure(field: 'staff_login'));
    _uid = uid;
    sharedDeviceSession = true;
    _changes.add(_uid);
    return const Ok(null);
  }

  @override
  bool sharedDeviceSession = false;

  @override
  Future<Result<void>> setPassword(String password) async {
    calls.add('setPassword');
    if (password.length < 8) return const Err(ValidationFailure(field: 'password'));
    this.password = password;
    return const Ok(null);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _uid = null;
    sharedDeviceSession = false;
    _changes.add(null);
  }

  @override
  Future<Result<bool>> signInWithGoogle() async {
    calls.add('google');
    final account = googleAccount;
    if (account == null) return const Ok(false);
    _uid = account;
    _changes.add(_uid);
    return const Ok(true);
  }

  @override
  Future<Result<void>> sendPhoneConfirmCode(String phone) async {
    calls.add('sendConfirm $phone');
    if (takenPhones.contains(phone)) return const Err(PhoneInUseFailure());
    sent.add(phone);
    return const Ok(null);
  }

  @override
  Future<Result<void>> confirmPhone(String phone, String code) async {
    if (code != validCode) return const Err(ValidationFailure(field: 'code'));
    calls.add('confirm $phone');
    confirmedPhone = phone;
    onPhoneVerified?.call(phone);
    return const Ok(null);
  }

  @override
  Future<Result<void>> switchToExistingAccount(String phone) async {
    calls.add('switch $phone');
    sent.add(phone);
    _uid = null;
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<bool>> verifyCodeAndLinkGoogle(String phone, String code) async {
    final r = await verifyCode(phone, code);
    if (r case Err(:final failure)) return Err(failure);
    calls.add('link');
    onPhoneVerified?.call(phone);
    return Ok(!linkFails);
  }
}

class FakeAccountRepository implements AccountRepository {
  new({Profile? profile, List<ShopMembership>? memberships, this.inviteCode = 'ABCD2345', this.block})
    : _profile = profile ?? const Profile(id: 'u1', phone: '+919800000001'),
      _memberships = memberships ?? [];

  Profile _profile;
  final List<ShopMembership> _memberships;
  final String inviteCode;

  /// When set, [requestDeletion] is refused for this reason.
  final DeletionBlock? block;

  /// Make [fetchProfile] fail with this once.
  AppFailure? profileFailure;
  final consentsRecorded = <String, bool>{};

  Profile get profile => _profile;

  /// Mirror a verified mobile into the profile, as the database trigger does.
  void setPhone(String phone) => _profile = Profile(
    id: _profile.id,
    displayName: _profile.displayName,
    phone: phone,
    languageCode: _profile.languageCode,
    areaId: _profile.areaId,
    onboarded: _profile.onboarded,
    deletionScheduled: _profile.deletionScheduled,
  );

  static const areaList = [
    AreaItem(
      id: 1,
      slug: 'patia',
      names: {'en': 'Patia', 'or': 'ପଟିଆ', 'hi': 'पटिया'},
      lat: 20.3545,
      lng: 85.8195,
      cityNames: {'en': 'Bhubaneswar', 'or': 'ଭୁବନେଶ୍ୱର', 'hi': 'भुवनेश्वर'},
    ),
    AreaItem(
      id: 2,
      slug: 'saheed-nagar',
      names: {'en': 'Saheed Nagar', 'or': 'ସହିଦ ନଗର', 'hi': 'शहीद नगर'},
      lat: 20.2896,
      lng: 85.8447,
      cityNames: {'en': 'Bhubaneswar', 'or': 'ଭୁବନେଶ୍ୱର', 'hi': 'भुवनेश्वर'},
    ),
  ];

  @override
  Future<Result<Profile>> fetchProfile() async {
    final f = profileFailure;
    if (f != null) {
      profileFailure = null;
      return Err(f);
    }
    return Ok(_profile);
  }

  @override
  Future<Result<List<AreaItem>>> areas() async => const Ok(areaList);

  @override
  Future<Result<void>> completeSetup({
    required String name,
    required int areaId,
    required String languageCode,
    required bool whatsappUpdates,
    required AppRole role,
  }) async {
    consentsRecorded.addAll({'terms': true, 'privacy_policy': true, 'whatsapp_updates': whatsappUpdates});
    _profile = Profile(
      id: _profile.id,
      displayName: name,
      phone: _profile.phone,
      languageCode: languageCode,
      areaId: areaId,
      onboarded: true,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> saveLanguage(String languageCode) async => const Ok(null);

  final savedAreas = <int>[];

  @override
  Future<Result<void>> saveArea(int areaId) async {
    savedAreas.add(areaId);
    _profile = Profile(
      id: _profile.id,
      displayName: _profile.displayName,
      phone: _profile.phone,
      languageCode: _profile.languageCode,
      areaId: areaId,
      onboarded: _profile.onboarded,
      deletionScheduled: _profile.deletionScheduled,
    );
    return const Ok(null);
  }

  @override
  Future<Result<DateTime>> requestDeletion() async {
    final b = block;
    if (b != null) return Err(DeletionBlockedFailure(b));
    _profile = Profile(
      id: _profile.id,
      displayName: _profile.displayName,
      phone: _profile.phone,
      languageCode: _profile.languageCode,
      areaId: _profile.areaId,
      onboarded: _profile.onboarded,
      deletionScheduled: true,
    );
    return Ok(DateTime.now().add(const Duration(hours: 24)));
  }

  @override
  Future<Result<void>> cancelDeletion() async {
    _profile = Profile(
      id: _profile.id,
      displayName: _profile.displayName,
      phone: _profile.phone,
      languageCode: _profile.languageCode,
      areaId: _profile.areaId,
      onboarded: _profile.onboarded,
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<ShopMembership>>> memberships() async => Ok(List.of(_memberships));

  /// Adds [m] as if the person had registered or joined a shop.
  void addMembership(ShopMembership m) => _memberships.add(m);

  @override
  Future<Result<String>> acceptInvite(String code) async {
    if (code.trim().toUpperCase() != inviteCode) return const Err(ValidationFailure(field: 'invite_code'));
    _memberships.add(
      const ShopMembership(partnerId: 'p1', shopName: 'Olga Tailors', role: 'staff', employeeCode: 'EMP-02'),
    );
    return const Ok('p1');
  }
}

/// A signed-in, set-up customer.
const onboardedProfile = Profile(
  id: 'u1',
  displayName: 'Asha',
  phone: '+919800000001',
  languageCode: 'en',
  areaId: 1,
  onboarded: true,
);

class FakeDiscoveryRepository implements DiscoveryRepository {
  new({List<ShopSummary>? shops, List<CategoryItem>? categories})
    : allShops = shops ?? sampleShops,
      allCategories = categories ?? categoryList;

  final List<ShopSummary> allShops;
  final List<CategoryItem> allCategories;

  /// Salon and parlour categories (vertical beauty), in admin order.
  static const beautyCategoryList = [
    CategoryItem(
      id: 101,
      slug: 'hair',
      names: {'en': 'Hair', 'or': 'କେଶ', 'hi': 'बाल'},
      iconKey: 'hair',
      vertical: 'beauty',
    ),
    CategoryItem(
      id: 102,
      slug: 'skin',
      names: {'en': 'Skin', 'or': 'ଚର୍ମ', 'hi': 'स्किन'},
      iconKey: 'skin',
      vertical: 'beauty',
    ),
    CategoryItem(
      id: 103,
      slug: 'spa',
      names: {'en': 'Spa & massage', 'or': 'ସ୍ପା ଓ ମାଲିସ୍', 'hi': 'स्पा और मसाज'},
      iconKey: 'spa',
      vertical: 'beauty',
    ),
  ];

  /// Make the next [shops] call fail with this.
  AppFailure? failure;
  final queries = <({int areaId, int? categoryId, String? query, ShopFilters filters})>[];

  /// Admin sort order, as in the database: the first three are home shortcuts.
  static const categoryList = [
    CategoryItem(
      id: 1,
      slug: 'tailoring',
      names: {'en': 'Tailoring', 'or': 'ସିଲେଇ', 'hi': 'सिलाई'},
      iconKey: 'tailoring',
    ),
    CategoryItem(
      id: 3,
      slug: 'laundry',
      names: {'en': 'Laundry', 'or': 'ଲଣ୍ଡ୍ରି', 'hi': 'लॉन्ड्री'},
      iconKey: 'laundry',
    ),
    CategoryItem(
      id: 7,
      slug: 'shoe_care',
      names: {'en': 'Shoe laundry', 'or': 'ଜୋତା ଧୁଆ', 'hi': 'जूता धुलाई'},
      iconKey: 'shoe_care',
    ),
    CategoryItem(
      id: 2,
      slug: 'alteration',
      names: {'en': 'Alterations', 'or': 'ମରାମତି', 'hi': 'ऑल्टरेशन'},
      iconKey: 'alteration',
    ),
    CategoryItem(
      id: 4,
      slug: 'dry_clean',
      names: {'en': 'Dry cleaning', 'or': 'ଡ୍ରାଇ କ୍ଲିନିଂ', 'hi': 'ड्राई क्लीनिंग'},
      iconKey: 'dry_clean',
    ),
    CategoryItem(
      id: 5,
      slug: 'embroidery',
      names: {'en': 'Embroidery', 'or': 'ଏମ୍ବ୍ରଏଡେରୀ', 'hi': 'कढ़ाई'},
      iconKey: 'embroidery',
    ),
    CategoryItem(
      id: 6,
      slug: 'fabric',
      names: {'en': 'Fabric & handloom', 'or': 'କପଡ଼ା ଓ ହସ୍ତତନ୍ତ', 'hi': 'कपड़ा और हथकरघा'},
      iconKey: 'fabric',
    ),
  ];

  static const sampleShops = [
    ShopSummary(
      id: 's1',
      slug: 'maa-tarini',
      name: 'Maa Tarini Tailors',
      areaNames: {'en': 'Patia', 'or': 'ପଟିଆ', 'hi': 'पटिया'},
      distanceMetres: 300,
      categoryIds: [1, 2],
      ratingAvg: 4.8,
      ratingCount: 126,
      replyRatePct: 92,
      replyMedianMinutes: 20,
      onTimePct: 96,
      womenTailorsVerified: true,
      openNow: true,
      acceptingRequests: true,
      homeMeasurement: true,
    ),
    ShopSummary(
      id: 's2',
      slug: 'sparkle',
      name: 'Sparkle Laundry & Dry Clean',
      areaNames: {'en': 'Patia', 'or': 'ପଟିଆ', 'hi': 'पटिया'},
      distanceMetres: 1200,
      categoryIds: [3, 4],
      ratingAvg: 4.3,
      ratingCount: 41,
      replyRatePct: 75,
      replyMedianMinutes: 48,
      onTimePct: 98,
      openNow: true,
      acceptingRequests: true,
      pickup: true,
      express: true,
    ),
    ShopSummary(
      id: 's3',
      slug: 'new-shop',
      name: 'Sambalpuri Saree Ghar',
      areaNames: {'en': 'Chandrasekharpur', 'or': 'ଚନ୍ଦ୍ରଶେଖରପୁର', 'hi': 'चंद्रशेखरपुर'},
      distanceMetres: 3800,
      categoryIds: [6],
      openNow: false,
      acceptingRequests: true,
    ),
  ];

  @override
  Future<Result<List<CategoryItem>>> categories() async => Ok(allCategories);

  @override
  Future<Result<List<ShopSummary>>> shops({
    required int areaId,
    int? categoryId,
    String? query,
    ShopFilters filters = ShopFilters.none,
    int limit = 40,
  }) async {
    queries.add((areaId: areaId, categoryId: categoryId, query: query, filters: filters));
    final f = failure;
    if (f != null) {
      failure = null;
      return Err(f);
    }
    final q = query?.trim().toLowerCase() ?? '';
    final list = [
      for (final s in allShops)
        if ((categoryId == null || s.categoryIds.contains(categoryId)) &&
            (q.isEmpty || s.name.toLowerCase().contains(q)) &&
            filters.matches(s))
          s,
    ];
    int desc(num? a, num? b) => (b ?? -1).compareTo(a ?? -1);
    switch (filters.sort) {
      case ShopSort.recommended:
        break; // sample order is already "recommended"
      case ShopSort.nearest:
        list.sort((a, b) => a.distanceMetres.compareTo(b.distanceMetres));
      case ShopSort.rating:
        list.sort((a, b) => desc(a.ratingAvg, b.ratingAvg));
      case ShopSort.onTime:
        list.sort((a, b) => desc(a.onTimePct, b.onTimePct));
      case ShopSort.reply:
        list.sort((a, b) => desc(a.replyRatePct, b.replyRatePct));
    }
    return Ok(list);
  }
}

class FakeLocationService implements LocationService {
  new([this.result = const LocationMissing(LocationProblem.denied)]);

  LocationResult result;
  int asked = 0;
  LocationProblem? openedSettingsFor;

  @override
  Future<LocationResult> approximatePosition() async {
    asked++;
    return result;
  }

  /// What [precisePosition] returns; defaults to [result].
  LocationResult? precise;
  int askedPrecise = 0;

  @override
  Future<LocationResult> precisePosition() async {
    askedPrecise++;
    return precise ?? result;
  }

  @override
  Future<bool> isGranted() async => result is LocationFound;

  @override
  Future<void> openSettings(LocationProblem problem) async => openedSettingsFor = problem;
}

/// In-memory [LocationPromptStore].
class FakeLocationPromptStore implements LocationPromptStore {
  new({this.wasAsked = false});

  bool wasAsked;

  @override
  Future<bool> asked() async => wasAsked;

  @override
  Future<void> markAsked() async => wasAsked = true;
}

/// In-memory [ShopRepository]: s1 has a full page; other ids have none.
class FakeShopRepository implements ShopRepository {
  new({Map<String, ShopProfile>? profiles, List<ReviewItem>? allReviews})
    : profiles = profiles ?? {'s1': sampleProfile},
      allReviews = allReviews ?? sampleReviews;

  final Map<String, ShopProfile> profiles;
  final List<ReviewItem> allReviews;

  /// Make the next call fail with this.
  AppFailure? failure;
  final reports = <({String shopId, ShopReportReason reason, String? note})>[];

  static final List<ReviewItem> sampleReviews = [
    for (var i = 0; i < 25; i++)
      ReviewItem(
        id: 'r$i',
        rating: 5 - i % 3,
        reviewerName: ['Asha', 'Rina', 'Deepak', 'Sunita', 'Pooja'][i % 5],
        createdAt: DateTime.utc(2026, 12, 5).subtract(Duration(days: i * 3)),
        body: i.isEven ? 'Neat finishing, fitted well the first time.' : null,
        reply: i == 0 ? 'Thank you, see you for Raja!' : null,
      ),
  ];

  static final sampleProfile = ShopProfile(
    id: 's1',
    name: 'Maa Tarini Tailors',
    description: 'Blouses, salwar suits and lehengas since 1998. Lining and fall-pico included.',
    areaNames: const {'en': 'Patia', 'or': 'ପଟିଆ', 'hi': 'पटिया'},
    cityNames: const {'en': 'Bhubaneswar', 'or': 'ଭୁବନେଶ୍ୱର', 'hi': 'भुवनेश्वर'},
    address: 'Plot 214, near KIIT Square, Patia',
    landmark: 'Opposite the SBI ATM',
    lat: 20.3515,
    lng: 85.8231,
    phone: '+911234500001',
    languages: const ['or', 'hi', 'en'],
    serves: const ['women', 'kids'],
    homeMeasurement: true,
    homeMeasurementFeePaise: 10000,
    homeMeasurementRadiusKm: 5,
    express: true,
    expressSurchargePct: 30,
    pickup: true,
    pickupFeePaise: 3000,
    pickupRadiusKm: 4,
    appDiscountPct: 10,
    acceptingRequests: true,
    womenTailorsVerified: true,
    ratingAvg: 4.8,
    ratingCount: 126,
    replyRatePct: 92,
    replyMedianMinutes: 20,
    onTimePct: 96,
    categoryIds: const [1, 2, 3],
    hours: [for (var d = 1; d <= 6; d++) OpeningHours(weekday: d, opensMinute: 10 * 60, closesMinute: 20 * 60 + 30)],
    holidays: [ShopHoliday(from: DateTime.utc(2026, 12, 24), to: DateTime.utc(2026, 12, 26), note: 'Family wedding')],
    services: [
      ServiceLine(
        id: 'sv1',
        categoryId: 1,
        names: const {'en': 'Blouse', 'or': 'ବ୍ଲାଉଜ୍', 'hi': 'ब्लाउज़'},
        mode: PricingMode.from,
        pricePaise: 45000,
        turnaroundDays: 4,
        expressAllowed: true,
        earliestReady: DateTime.utc(2026, 12, 11),
      ),
      ServiceLine(
        id: 'sv2',
        categoryId: 1,
        names: const {'en': 'Lehenga', 'or': 'ଲେହେଙ୍ଗା', 'hi': 'लहंगा'},
        mode: PricingMode.quoteOnly,
        turnaroundDays: 12,
        earliestReady: DateTime.utc(2026, 12, 19),
      ),
      ServiceLine(
        id: 'sv3',
        categoryId: 2,
        names: const {'en': 'Fall & pico', 'or': 'ଫଲ୍ ଓ ପିକୋ', 'hi': 'फॉल और पिको'},
        mode: PricingMode.perPiece,
        pricePaise: 6000,
        turnaroundDays: 1,
        earliestReady: DateTime.utc(2026, 12, 8),
        flowType: 'quick_job',
      ),
      ServiceLine(
        id: 'sv4',
        categoryId: 3,
        names: const {'en': 'Wash & iron', 'or': 'ଧୁଆ ଓ ଇସ୍ତ୍ରୀ', 'hi': 'धुलाई और इस्त्री'},
        mode: PricingMode.perKg,
        pricePaise: 8000,
        turnaroundDays: 2,
        earliestReady: DateTime.utc(2026, 12, 9),
        flowType: 'quick_job',
        expressAllowed: true,
      ),
    ],
    ratingBars: const [98, 20, 5, 2, 1],
    reviews: sampleReviews.take(3).toList(),
  );

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  @override
  Future<Result<ShopProfile?>> profile(String shopId) async => _fail() ?? Ok(profiles[shopId]);

  @override
  Future<Result<List<ReviewItem>>> reviews(String shopId, {DateTime? before, int limit = 20}) async =>
      _fail() ??
      Ok(
        [
          for (final r in allReviews)
            if (before == null || r.createdAt.isBefore(before)) r,
        ].take(limit).toList(),
      );

  @override
  Future<Result<void>> report(String shopId, ShopReportReason reason, {String? note}) async {
    final f = _fail<void>();
    if (f != null) return f;
    if (reports.any((r) => r.shopId == shopId)) return const Err(ConflictFailure());
    reports.add((shopId: shopId, reason: reason, note: note));
    return const Ok(null);
  }
}

/// Saved shops in memory. Saves are kept in order (newest first), and
/// [shops] is what [savedShops] can show (like the live-only list).
class FakeFavouritesRepository implements FavouritesRepository {
  new({Iterable<String> saved = const [], List<ShopSummary>? shops})
    : saved = [...saved],
      shops = shops ?? FakeDiscoveryRepository.sampleShops;

  /// Newest first.
  final List<String> saved;
  final List<ShopSummary> shops;

  /// Make the next call fail with this.
  AppFailure? failure;

  /// Completes [save] and [remove] only when set and completed (to see the
  /// optimistic state in tests).
  Completer<void>? gate;
  final calls = <String>[];

  Result<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  @override
  Future<Result<Set<String>>> savedIds() async => _fail() ?? Ok(saved.toSet());

  @override
  Future<Result<List<ShopSummary>>> savedShops({required int areaId}) async =>
      _fail() ??
      Ok([
        for (final id in saved)
          for (final s in shops)
            if (s.id == id) s,
      ]);

  @override
  Future<Result<void>> save(String shopId) async {
    calls.add('save $shopId');
    await gate?.future;
    final f = _fail<void>();
    if (f != null) return f;
    if (!saved.contains(shopId)) saved.insert(0, shopId);
    return const Ok(null);
  }

  @override
  Future<Result<void>> remove(String shopId) async {
    calls.add('remove $shopId');
    await gate?.future;
    final f = _fail<void>();
    if (f != null) return f;
    saved.remove(shopId);
    return const Ok(null);
  }
}

/// A new shop: nothing done yet.
List<SetupStep> emptyChecklist() => [
  for (final item in SetupItem.values)
    SetupStep(
      item: item,
      done: false,
      required: item != SetupItem.location,
      need: item == SetupItem.workPhotos ? 5 : 1,
    ),
];

class FakeShopSetupRepository implements ShopSetupRepository {
  new({List<SetupStep>? steps}) : steps = steps ?? emptyChecklist();

  List<SetupStep> steps;

  /// Fail the next call with this, once.
  AppFailure? failure;
  final calls = <String>[];

  Result<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  /// Shops registered through [createShop], newest last.
  final created = <NewShop>[];

  /// Called after a successful [createShop] (e.g. to add the membership).
  void Function(String id, NewShop shop)? onCreated;

  @override
  Future<Result<String>> createShop(NewShop shop) async {
    calls.add('createShop ${shop.name}');
    final failed = _fail<String>();
    if (failed != null) return failed;
    created.add(shop);
    final id = 'new${created.length}';
    onCreated?.call(id, shop);
    return Ok(id);
  }

  @override
  Future<Result<List<SetupStep>>> checklist(String partnerId) async {
    calls.add('checklist $partnerId');
    return _fail() ?? Ok(List.of(steps));
  }

  /// What [profile] returns; saves write back into it.
  ShopSettings shop = const ShopSettings(details: ShopDetails());
  int _nextLeave = 1;

  @override
  Future<Result<ShopSettings>> profile(String partnerId) async {
    calls.add('profile $partnerId');
    return _fail() ?? Ok(shop);
  }

  @override
  Future<Result<void>> saveDetails(String partnerId, ShopDetails details) async {
    calls.add('saveDetails $partnerId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    shop = ShopSettings(details: details, hours: shop.hours, leave: shop.leave, booking: shop.booking);
    return const Ok(null);
  }

  @override
  Future<Result<void>> setAppDiscount(String partnerId, int pct) async {
    calls.add('setAppDiscount $partnerId $pct');
    final failed = _fail<void>();
    if (failed != null) return failed;
    final d = shop.details;
    shop = ShopSettings(
      details: ShopDetails(
        description: d.description,
        languages: d.languages,
        serves: d.serves,
        homeMeasurement: d.homeMeasurement,
        pickup: d.pickup,
        expressEnabled: d.expressEnabled,
        expressSurchargePct: d.expressSurchargePct,
        appDiscountPct: pct,
      ),
      hours: shop.hours,
      leave: shop.leave,
      booking: shop.booking,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> saveHours(String partnerId, List<OpeningHours> hours) async {
    calls.add('saveHours $partnerId ${hours.length}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    shop = ShopSettings(details: shop.details, hours: List.of(hours), leave: shop.leave, booking: shop.booking);
    return const Ok(null);
  }

  @override
  Future<Result<int>> addLeave(String partnerId, DateTime from, DateTime to, {String? note}) async {
    calls.add('addLeave $partnerId');
    final failed = _fail<int>();
    if (failed != null) return failed;
    if (shop.leave.any((x) => x.overlaps(from, to))) return const Err(ConflictFailure());
    final id = _nextLeave++;
    shop = ShopSettings(
      details: shop.details,
      hours: shop.hours,
      leave: [...shop.leave, ShopLeave(id: id, from: from, to: to, note: note)]
        ..sort((a, b) => a.from.compareTo(b.from)),
      booking: shop.booking,
    );
    return Ok(id);
  }

  (double, double)? savedLocation;

  @override
  Future<Result<void>> saveLocation(String partnerId, double lat, double lng) async {
    calls.add('saveLocation $partnerId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    savedLocation = (lat, lng);
    steps = [
      for (final s in steps)
        if (s.item == SetupItem.location) SetupStep(item: s.item, done: true, required: s.required) else s,
    ];
    return const Ok(null);
  }

  @override
  Future<Result<void>> saveBookingSettings(String partnerId, BookingSettings settings) async {
    calls.add('saveBookingSettings $partnerId ${settings.shopKind} ${settings.seats} ${settings.slotStepMin}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    shop = ShopSettings(details: shop.details, hours: shop.hours, leave: shop.leave, booking: settings);
    return const Ok(null);
  }

  @override
  Future<Result<void>> removeLeave(int leaveId) async {
    calls.add('removeLeave $leaveId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    shop = ShopSettings(
      details: shop.details,
      hours: shop.hours,
      leave: [
        for (final x in shop.leave)
          if (x.id != leaveId) x,
      ],
      booking: shop.booking,
    );
    return const Ok(null);
  }
}

/// Categories a tailoring + fabric shop offers, with a few garments.
const tailoringCategory = ShopCategory(
  id: 1,
  names: {'en': 'Tailoring', 'or': 'ସିଲେଇ', 'hi': 'सिलाई'},
  iconKey: 'tailoring',
  flowTypes: ['custom_order'],
);
const fabricCategory = ShopCategory(
  id: 6,
  names: {'en': 'Fabric & handloom', 'or': 'କପଡ଼ା ଓ ହସ୍ତତନ୍ତ', 'hi': 'कपड़ा और हथकरघा'},
  iconKey: 'fabric',
  flowTypes: ['catalogue'],
);
const sampleGarments = [
  GarmentOption(id: 1, categoryId: 1, names: {'en': 'Blouse', 'or': 'ବ୍ଲାଉଜ୍', 'hi': 'ब्लाउज़'}),
  GarmentOption(id: 2, categoryId: 1, names: {'en': 'Kurti', 'or': 'କୁର୍ତ୍ତି', 'hi': 'कुर्ती'}),
  GarmentOption(id: 3, categoryId: 1, names: {'en': 'Salwar suit', 'or': 'ସାଲୱାର ସୁଟ୍', 'hi': 'सलवार सूट'}),
];

/// A salon's Hair and Spa categories, with menu templates.
const hairCategory = ShopCategory(
  id: 101,
  names: {'en': 'Hair', 'or': 'କେଶ', 'hi': 'बाल'},
  iconKey: 'hair',
  flowTypes: ['appointment'],
);
const spaCategory = ShopCategory(
  id: 103,
  names: {'en': 'Spa & massage', 'or': 'ସ୍ପା ଓ ମାଲିସ୍', 'hi': 'स्पा और मसाज'},
  iconKey: 'spa',
  flowTypes: ['appointment'],
);
const salonTemplates = [
  GarmentOption(
    id: 201,
    categoryId: 101,
    names: {'en': 'Female haircut', 'or': 'ମହିଳା ହେୟାରକଟ୍', 'hi': 'महिला हेयरकट'},
    defaultDurationMin: 45,
    defaultAudience: 'women',
  ),
  GarmentOption(
    id: 202,
    categoryId: 101,
    names: {'en': 'Male haircut', 'or': 'ପୁରୁଷ ହେୟାରକଟ୍', 'hi': 'पुरुष हेयरकट'},
    defaultDurationMin: 30,
    defaultAudience: 'men',
  ),
  GarmentOption(
    id: 203,
    categoryId: 101,
    names: {'en': 'Hair spa', 'or': 'ହେୟାର ସ୍ପା', 'hi': 'हेयर स्पा'},
    defaultDurationMin: 60,
    defaultAudience: 'unisex',
  ),
  GarmentOption(
    id: 204,
    categoryId: 103,
    names: {'en': 'Body massage', 'or': 'ଶରୀର ମାଲିସ୍', 'hi': 'बॉडी मसाज'},
    defaultDurationMin: 60,
    defaultAudience: 'unisex',
  ),
];

class FakePriceListRepository implements PriceListRepository {
  new({PriceList? list}) : list = list ?? const PriceList(categories: [tailoringCategory], garments: sampleGarments);

  PriceList list;
  final calls = <String>[];
  final days = <String, List<CapacityDay>>{};
  int _next = 1;

  /// Fail the next call with this, once.
  AppFailure? failure;

  Result<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  void _set({List<ShopService>? services, List<StockLine>? stock}) => list = PriceList(
    categories: list.categories,
    garments: list.garments,
    services: services ?? list.services,
    stock: stock ?? list.stock,
    expressEnabled: list.expressEnabled,
  );

  @override
  Future<Result<PriceList>> load(String partnerId) async {
    calls.add('load $partnerId');
    return _fail() ?? Ok(list);
  }

  @override
  Future<Result<String>> addService(String partnerId, ServiceDraft draft) async {
    calls.add('addService');
    final failed = _fail<String>();
    if (failed != null) return failed;
    final id = 's${_next++}';
    final names = list.garments.where((g) => g.id == draft.garmentTypeId).firstOrNull?.names ?? const {};
    _set(
      services: [
        ...list.services,
        ShopService(id: id, draft: draft, active: true, version: 1, garmentNames: names),
      ],
    );
    return Ok(id);
  }

  @override
  Future<Result<void>> updateService(String serviceId, ServiceDraft draft) async {
    calls.add('updateService $serviceId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    _set(
      services: [
        for (final s in list.services)
          if (s.id != serviceId)
            s
          else
            ShopService(
              id: s.id,
              draft: draft,
              active: s.active,
              version: s.draft.pricePaise != draft.pricePaise || s.draft.mode != draft.mode ? s.version + 1 : s.version,
              garmentNames: list.garments.where((g) => g.id == draft.garmentTypeId).firstOrNull?.names ?? const {},
            ),
      ],
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> setServiceActive(String serviceId, {required bool active}) async {
    calls.add('setServiceActive $serviceId $active');
    final failed = _fail<void>();
    if (failed != null) return failed;
    _set(
      services: [
        for (final s in list.services)
          if (s.id == serviceId)
            ShopService(id: s.id, draft: s.draft, active: active, version: s.version, garmentNames: s.garmentNames)
          else
            s,
      ],
    );
    return const Ok(null);
  }

  @override
  Future<Result<String>> addStock(String partnerId, StockDraft draft) async {
    calls.add('addStock');
    final failed = _fail<String>();
    if (failed != null) return failed;
    final id = 'i${_next++}';
    _set(
      stock: [
        ...list.stock,
        StockLine(id: id, draft: draft, active: true),
      ],
    );
    return Ok(id);
  }

  @override
  Future<Result<void>> updateStock(String itemId, StockDraft draft) async {
    calls.add('updateStock $itemId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    _set(
      stock: [
        for (final i in list.stock)
          if (i.id == itemId) StockLine(id: i.id, draft: draft, active: i.active) else i,
      ],
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> setStockActive(String itemId, {required bool active}) async {
    calls.add('setStockActive $itemId $active');
    final failed = _fail<void>();
    if (failed != null) return failed;
    _set(
      stock: [
        for (final i in list.stock)
          if (i.id == itemId) StockLine(id: i.id, draft: i.draft, active: active) else i,
      ],
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<CapacityDay>>> capacityDays(String serviceId) async {
    calls.add('capacityDays $serviceId');
    return _fail() ?? Ok(List.of(days[serviceId] ?? const []));
  }

  @override
  Future<Result<void>> setCapacityDay(String partnerId, String serviceId, DateTime day, int capacity) async {
    calls.add('setCapacityDay $serviceId $capacity');
    final failed = _fail<void>();
    if (failed != null) return failed;
    final list = [
      for (final d in days[serviceId] ?? const <CapacityDay>[])
        if (d.day != day) d,
      CapacityDay(id: _next++, day: day, capacity: capacity),
    ]..sort((a, b) => a.day.compareTo(b.day));
    days[serviceId] = list;
    return const Ok(null);
  }

  @override
  Future<Result<void>> removeCapacityDay(int id) async {
    calls.add('removeCapacityDay $id');
    final failed = _fail<void>();
    if (failed != null) return failed;
    days.updateAll(
      (_, v) => [
        for (final d in v)
          if (d.id != id) d,
      ],
    );
    return const Ok(null);
  }
}

/// A tiny JPEG header: enough for [sniffMime].
final Uint8List fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(32, 0)]);

/// A tiny PDF header.
final Uint8List fakePdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, ...List.filled(32, 0)]);

/// Fee months for one shop, newest first.
class FakeShopFeesRepository implements ShopFeesRepository {
  new([List<FeeMonth>? months]) : items = [...?months];

  final List<FeeMonth> items;
  AppFailure? failure;

  @override
  Future<Result<List<FeeMonth>>> months(String partnerId) async =>
      failure == null ? Ok(List.unmodifiable(items)) : Err(failure!);
}

class FakeShopMediaRepository implements ShopMediaRepository {
  new({List<ShopPhoto>? photos, this.docs = const [], AgreementState? agreement})
    : photoList = photos ?? [],
      agreementState = agreement ?? const AgreementState(needed: true);

  List<ShopPhoto> photoList;
  List<ShopDocument> docs;
  AgreementState agreementState;
  final calls = <String>[];
  Map<String, Object>? acceptedWith;
  int _next = 1;

  /// Fail the next call with this, once.
  AppFailure? failure;

  Result<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  @override
  Future<Result<List<ShopPhoto>>> photos(String partnerId) async {
    calls.add('photos');
    return _fail() ?? Ok(List.of(photoList));
  }

  @override
  Future<Result<ShopPhoto>> addPhoto(String partnerId, PhotoKind kind, Uint8List bytes, {int sort = 0}) async {
    calls.add('addPhoto ${kind.name}');
    final failed = _fail<ShopPhoto>();
    if (failed != null) return failed;
    if (sniffMime(bytes) == null) return const Err(FileRefused(FileProblem.wrongType));
    final id = 'ph${_next++}';
    final photo = ShopPhoto(
      id: id,
      kind: kind,
      path: '$partnerId/$id.jpg',
      url: 'https://example.invalid/$id.jpg',
      sort: sort,
    );
    photoList = [
      for (final p in photoList)
        if (kind == PhotoKind.work || p.kind != kind) p,
      photo,
    ];
    return Ok(photo);
  }

  @override
  Future<Result<void>> removePhoto(ShopPhoto photo) async {
    calls.add('removePhoto ${photo.id}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    photoList = [
      for (final p in photoList)
        if (p.id != photo.id) p,
    ];
    return const Ok(null);
  }

  @override
  Future<Result<void>> arrangeWorkPhotos(List<String> ids) async {
    calls.add('arrange ${ids.join(',')}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    photoList = [
      for (final p in photoList)
        ShopPhoto(
          id: p.id,
          kind: p.kind,
          path: p.path,
          url: p.url,
          garmentTypeId: p.garmentTypeId,
          sort: p.kind == PhotoKind.work ? ids.indexOf(p.id) : 0,
        ),
    ]..sort((a, b) => a.sort.compareTo(b.sort));
    return const Ok(null);
  }

  @override
  Future<Result<void>> setPhotoGarment(String photoId, int? garmentTypeId) async {
    calls.add('garment $photoId $garmentTypeId');
    return _fail() ?? const Ok(null);
  }

  @override
  Future<Result<List<ShopDocument>>> documents(String partnerId) async {
    calls.add('documents');
    return _fail() ?? Ok(List.of(docs));
  }

  @override
  Future<Result<void>> addDocument(String partnerId, DocKind kind, Uint8List bytes) async {
    calls.add('addDocument ${kind.name}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    if (sniffMime(bytes) == null) return const Err(FileRefused(FileProblem.wrongType));
    docs = [
      for (final d in docs)
        if (d.kind != kind) d,
      ShopDocument(id: 'd${_next++}', kind: kind, status: DocStatus.pending, uploadedAt: DateTime.utc(2026, 12, 9, 6)),
    ];
    return const Ok(null);
  }

  @override
  Future<Result<AgreementState>> agreement(String partnerId) async {
    calls.add('agreement');
    return _fail() ?? Ok(agreementState);
  }

  @override
  Future<Result<void>> acceptAgreement(String partnerId, Map<String, Object> deviceInfo) async {
    calls.add('accept');
    final failed = _fail<void>();
    if (failed != null) return failed;
    acceptedWith = deviceInfo;
    agreementState = AgreementState(
      feePaise: agreementState.feePaise,
      needed: false,
      acceptedVersion: agreementVersion,
      acceptedAt: DateTime.utc(2026, 12, 9, 6),
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> submit(String partnerId) async {
    calls.add('submit');
    return _fail() ?? const Ok(null);
  }
}

class FakeStaffRepository implements StaffRepository {
  new({List<StaffMember>? staff, List<StaffInvite>? invites}) : members = staff ?? [], openInvites = invites ?? [];

  List<StaffMember> members;
  List<StaffInvite> openInvites;
  final calls = <String>[];
  MyEmployeeId? mine;

  /// Numbers that already work at the shop.
  final memberPhones = <String>{};

  /// Fail the next call with this, once.
  AppFailure? failure;

  Result<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  @override
  Future<Result<List<StaffMember>>> staff(String partnerId) async {
    calls.add('staff');
    return _fail() ?? Ok(List.of(members));
  }

  @override
  Future<Result<List<StaffInvite>>> invites(String partnerId) async {
    calls.add('invites');
    return _fail() ?? Ok(List.of(openInvites));
  }

  ({String name, String phone, String role, StaffPermissions permissions})? lastInvite;

  @override
  Future<Result<String>> invite(
    String partnerId, {
    required String name,
    required String phone,
    required String role,
    required StaffPermissions permissions,
  }) async {
    calls.add('invite');
    final failed = _fail<String>();
    if (failed != null) return failed;
    if (memberPhones.contains(phone)) return const Err(ConflictFailure());
    lastInvite = (name: name, phone: phone, role: role, permissions: permissions);
    openInvites = [
      StaffInvite(
        id: 'inv${openInvites.length + 1}',
        name: name,
        role: role,
        phoneLast4: phone.substring(phone.length - 4),
        expiresAt: DateTime.utc(2026, 12, 11, 6),
      ),
      ...openInvites,
    ];
    return const Ok('K7MPQ2XA');
  }

  @override
  Future<Result<void>> revokeInvite(String inviteId) async {
    calls.add('revokeInvite $inviteId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    openInvites = [
      for (final i in openInvites)
        if (i.id != inviteId) i,
    ];
    return const Ok(null);
  }

  StaffMember _copy(
    StaffMember m, {
    String? name,
    String? role,
    MemberStatus? status,
    StaffPermissions? permissions,
    String? idLast4,
    bool clearId = false,
  }) => StaffMember(
    memberId: m.memberId,
    employeeCode: m.employeeCode,
    role: role ?? m.role,
    status: status ?? m.status,
    joinedAt: m.joinedAt,
    name: name ?? m.name,
    permissions: permissions ?? m.permissions,
    hasPassword: m.hasPassword,
    idLast4: clearId ? null : (idLast4 ?? m.idLast4),
    idUploadedAt: clearId ? null : (idLast4 != null ? DateTime.utc(2026, 12, 9, 6) : m.idUploadedAt),
  );

  @override
  Future<Result<void>> updateMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
  }) async {
    calls.add('updateMember $memberId ${status.name}');
    final failed = _fail<void>();
    if (failed != null) return failed;
    members = [
      for (final m in members)
        if (m.memberId == memberId) _copy(m, role: role, status: status, permissions: permissions) else m,
    ];
    return const Ok(null);
  }

  @override
  Future<Result<void>> rename(String memberId, String name) async {
    calls.add('rename $memberId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    members = [
      for (final m in members)
        if (m.memberId == memberId) _copy(m, name: name) else m,
    ];
    return const Ok(null);
  }

  @override
  Future<Result<void>> saveEmployeeId(
    String partnerId,
    String memberId,
    Uint8List bytes, {
    required String last4,
    required bool consent,
  }) async {
    calls.add('saveEmployeeId $memberId $last4');
    final failed = _fail<void>();
    if (failed != null) return failed;
    if (!consent) return const Err(ValidationFailure(field: 'consent'));
    if (sniffMime(bytes) == null) return const Err(FileRefused(FileProblem.wrongType));
    members = [
      for (final m in members)
        if (m.memberId == memberId) _copy(m, idLast4: last4) else m,
    ];
    mine = MyEmployeeId(last4: last4, uploadedAt: DateTime.utc(2026, 12, 9, 6));
    return const Ok(null);
  }

  @override
  Future<Result<void>> removeEmployeeId(String memberId) async {
    calls.add('removeEmployeeId $memberId');
    final failed = _fail<void>();
    if (failed != null) return failed;
    members = [
      for (final m in members)
        if (m.memberId == memberId) _copy(m, clearId: true) else m,
    ];
    mine = null;
    return const Ok(null);
  }

  @override
  Future<Result<MyEmployeeId?>> myEmployeeId(String memberId) async {
    calls.add('myEmployeeId');
    return _fail() ?? Ok(mine);
  }
}

/// A copy of [o] with some fields changed (fakes only).
CustomerOrder copyOrder(
  CustomerOrder o, {
  OrderStatus? status,
  String? statusNote,
  List<OrderLine>? lines,
  Bill? bill,
  DateTime? finalApprovalRequestedAt,
  DateTime? finalApprovedAt,
  String? finalAmountNote,
  DateTime? revisedReadyDate,
  int? amountPaidPaise,
  PaymentMode? paymentMode,
  double? pickupLat,
  double? pickupLng,
}) => CustomerOrder(
  id: o.id,
  code: o.code,
  status: status ?? o.status,
  shopId: o.shopId,
  shopName: o.shopName,
  customerName: o.customerName,
  handOver: o.handOver,
  createdAt: o.createdAt,
  respondBy: o.respondBy,
  slotStart: o.slotStart,
  slotEnd: o.slotEnd,
  readyDate: o.readyDate,
  revisedReadyDate: revisedReadyDate ?? o.revisedReadyDate,
  pickupAddress: o.pickupAddress,
  pickupLat: pickupLat ?? o.pickupLat,
  pickupLng: pickupLng ?? o.pickupLng,
  notes: o.notes,
  categoryId: o.categoryId,
  estimatePaise: o.estimatePaise,
  lines: lines ?? o.lines,
  bill: bill ?? o.bill,
  statusNote: statusNote ?? o.statusNote,
  finalApprovalRequestedAt: finalApprovalRequestedAt ?? o.finalApprovalRequestedAt,
  finalApprovedAt: finalApprovedAt ?? o.finalApprovedAt,
  finalAmountNote: finalAmountNote ?? o.finalAmountNote,
  amountPaidPaise: amountPaidPaise ?? o.amountPaidPaise,
  paymentMode: paymentMode ?? o.paymentMode,
  deliveredAt: o.deliveredAt,
);

/// Bookings in memory. [request] makes an order the customer can open;
/// ready dates are the day items arrive plus the service's turnaround.
class FakeBookingRepository implements BookingRepository {
  new({List<CustomerOrder>? orders}) : orders = [...?orders];

  final List<CustomerOrder> orders;
  final requests = <BookingRequest>[];

  /// Make the next call fail with this.
  AppFailure? failure;

  /// "Now" for new orders; the shop replies within an hour of it.
  DateTime Function() now = DateTime.now;

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  int _turnaround(String serviceId) =>
      FakeShopRepository.sampleProfile.services.where((s) => s.id == serviceId).firstOrNull?.turnaroundDays ?? 1;

  @override
  Future<Result<DateTime?>> earliestReady(String serviceId, DateTime from, {num qty = 1}) async =>
      _fail() ?? Ok(DateTime.utc(from.year, from.month, from.day).add(Duration(days: _turnaround(serviceId))));

  @override
  Future<Result<String>> request(BookingRequest r) async {
    final f = _fail<String>();
    if (f != null) return f;
    requests.add(r);
    final id = 'o${orders.length + 1}';
    var ready = r.readyDate;
    if (ready == null) {
      final from = istDay(r.window.start);
      ready = [for (final l in r.lines) from.add(Duration(days: l.service.turnaroundDays))]
          .reduce((a, b) => a.isAfter(b) ? a : b);
    }
    final shop = FakeShopRepository.sampleProfile;
    final created = now();
    orders.insert(
      0,
      CustomerOrder(
        id: id,
        code: 'BBS-2612-${(41 + orders.length).toString().padLeft(4, '0')}',
        status: OrderStatus.requested,
        shopId: r.shopId,
        shopName: shop.name,
        handOver: r.handOver,
        createdAt: created,
        slotStart: r.window.start,
        slotEnd: r.window.end,
        respondBy: created.add(const Duration(hours: 1)),
        readyDate: ready,
        pickupAddress: r.handOver == HandOver.pickup ? r.pickupAddress?.trim() : null,
        pickupLat: r.handOver == HandOver.pickup ? r.pickupLat : null,
        pickupLng: r.handOver == HandOver.pickup ? r.pickupLng : null,
        notes: r.notes,
        lines: [
          for (final l in r.lines)
            OrderLine(
              names: l.service.names,
              mode: l.service.mode,
              qty: l.qty,
              weightG: l.weightG,
              unitPricePaise: l.service.pricePaise,
            ),
        ],
        bill: Bill.estimate(
          r.lines,
          discountPct: shop.appDiscountPct,
          pickupFeePaise: r.handOver == HandOver.pickup ? shop.pickupFeePaise ?? 0 : 0,
          expressPct: r.express ? shop.expressSurchargePct ?? 0 : 0,
        ),
      ),
    );
    return Ok(id);
  }

  @override
  Future<Result<CustomerOrder?>> order(String id) async => _fail() ?? Ok(orders.where((o) => o.id == id).firstOrNull);

  @override
  Future<Result<List<CustomerOrder>>> myOrders({int limit = 50}) async => _fail() ?? Ok(orders.take(limit).toList());

  final cancels = <({String orderId, String reason})>[];

  /// History and photos per order, for the order page.
  final eventLog = <String, List<OrderEvent>>{};
  final photoList = <String, List<OrderPhoto>>{};
  final issueList = <String, List<OrderIssue>>{};
  final reportedPhotos = <Uint8List>[];

  @override
  Future<Result<List<OrderEvent>>> events(String orderId) async => _fail() ?? Ok([...?eventLog[orderId]]);

  @override
  Future<Result<List<OrderPhoto>>> photos(String orderId) async => _fail() ?? Ok([...?photoList[orderId]]);

  @override
  Future<Result<String>> photoUrl(String path) async => const Err(NetworkFailure());

  @override
  Future<Result<void>> reportProblem(
    String orderId,
    IssueReason reason, {
    String? note,
    List<Uint8List> photos = const [],
  }) async {
    final f = _fail<void>();
    if (f != null) return f;
    final list = issueList.putIfAbsent(orderId, () => []);
    if (list.any((i) => i.status != IssueStatus.resolved)) return const Err(ConflictFailure());
    reportedPhotos.addAll(photos);
    final oi = orders.indexWhere((o) => o.id == orderId);
    if (oi >= 0 && orders[oi].status == OrderStatus.delivered) {
      orders[oi] = copyOrder(orders[oi], status: OrderStatus.disputed, statusNote: reason.wire);
    }
    list.insert(
      0,
      OrderIssue(
        id: 'i${list.length + 1}',
        reason: reason,
        status: IssueStatus.open,
        note: note?.trim().isEmpty ?? true ? null : note!.trim(),
        createdAt: now(),
      ),
    );
    return const Ok(null);
  }

  @override
  Future<Result<List<OrderIssue>>> issues(String orderId) async => _fail() ?? Ok([...?issueList[orderId]]);

  /// The shop's UPI ID for "What to pay" (null = none set).
  String? upiId = 'maatarini@okaxis';

  @override
  Future<Result<PayInfo>> payInfo(String orderId) async {
    final f = _fail<PayInfo>();
    if (f != null) return f;
    final o = orders.firstWhere((o) => o.id == orderId);
    final shows = const {
      OrderStatus.received,
      OrderStatus.inProgress,
      OrderStatus.ready,
      OrderStatus.delivered,
    }.contains(o.status);
    return Ok(PayInfo(totalPaise: o.bill.totalPaise, payeeName: o.shopName, upiId: shows ? upiId : null));
  }

  @override
  Future<Result<void>> confirmCollected(String orderId) async {
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    if (i < 0 || orders[i].status != OrderStatus.delivered) return const Err(ServerFailure());
    orders[i] = copyOrder(orders[i], status: OrderStatus.completed);
    return const Ok(null);
  }

  @override
  Future<Result<void>> approveFinalAmount(String orderId) async {
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    if (i < 0 || !orders[i].approvalPending) return const Err(ServerFailure());
    orders[i] = copyOrder(orders[i], status: OrderStatus.received, finalApprovedAt: DateTime.utc(2026, 12, 7, 6));
    return const Ok(null);
  }

  @override
  Future<Result<void>> cancel(String orderId, String reason) async {
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    if (i < 0) return const Err(NotFoundFailure());
    cancels.add((orderId: orderId, reason: reason));
    final o = orders[i];
    orders[i] = CustomerOrder(
      id: o.id,
      code: o.code,
      status: OrderStatus.cancelledByCustomer,
      shopId: o.shopId,
      shopName: o.shopName,
      handOver: o.handOver,
      createdAt: o.createdAt,
      lines: o.lines,
      bill: o.bill,
      slotStart: o.slotStart,
      slotEnd: o.slotEnd,
      readyDate: o.readyDate,
      pickupAddress: o.pickupAddress,
      notes: o.notes,
      statusNote: reason,
    );
    return const Ok(null);
  }
}

/// Saved addresses in memory, oldest first, at most [maxSavedAddresses].
class FakeAddressRepository implements AddressRepository {
  new({List<SavedAddress>? addresses}) : addresses = [...?addresses];

  final List<SavedAddress> addresses;
  var _next = 1;

  /// Make the next call fail with this.
  AppFailure? failure;

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  @override
  Future<Result<List<SavedAddress>>> list() async => _fail() ?? Ok([...addresses]);

  @override
  Future<Result<SavedAddress>> add({
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  }) async {
    final f = _fail<SavedAddress>();
    if (f != null) return f;
    if (addresses.length >= maxSavedAddresses) return const Err(ConflictFailure());
    final a = SavedAddress(
      id: 'a${_next++}',
      kind: kind,
      name: kind == AddressKind.other ? name?.trim() : null,
      address: address.trim(),
      lat: lat,
      lng: lng,
    );
    addresses.add(a);
    return Ok(a);
  }

  @override
  Future<Result<void>> update(
    String id, {
    required AddressKind kind,
    required String address,
    String? name,
    double? lat,
    double? lng,
  }) async {
    final f = _fail<void>();
    if (f != null) return f;
    final i = addresses.indexWhere((a) => a.id == id);
    if (i < 0) return const Err(NotFoundFailure());
    addresses[i] = SavedAddress(
      id: id,
      kind: kind,
      name: kind == AddressKind.other ? name?.trim() : null,
      address: address.trim(),
      lat: lat,
      lng: lng,
    );
    return const Ok(null);
  }

  @override
  Future<Result<void>> delete(String id) async {
    final f = _fail<void>();
    if (f != null) return f;
    addresses.removeWhere((a) => a.id == id);
    return const Ok(null);
  }
}

/// Notifications in memory. [push] adds one and fires [changes], like
/// Realtime would.
class FakeNotificationsRepository implements NotificationsRepository {
  new({List<(NotificationAudience, AppNotification)>? items}) : items = [...?items];

  final List<(NotificationAudience, AppNotification)> items;
  final tokens = <String, ({String app, String platform})>{};
  final _changes = StreamController<void>.broadcast();

  /// Make the next call fail with this.
  AppFailure? failure;

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  void push(NotificationAudience audience, AppNotification n) {
    items.insert(0, (audience, n));
    _changes.add(null);
  }

  @override
  Future<Result<List<AppNotification>>> list(NotificationAudience audience, {int limit = 50}) async =>
      _fail() ??
      Ok(
        [
          for (final (a, n) in items)
            if (a == audience) n,
        ].take(limit).toList(),
      );

  @override
  Stream<void> changes() => _changes.stream;

  @override
  Future<Result<void>> markRead([List<String>? ids]) async {
    final f = _fail<void>();
    if (f != null) return f;
    for (var i = 0; i < items.length; i++) {
      final (a, n) = items[i];
      if (n.readAt == null && (ids == null || ids.contains(n.id))) {
        items[i] = (
          a,
          AppNotification(
            id: n.id,
            kind: n.kind,
            params: n.params,
            orderId: n.orderId,
            threadId: n.threadId,
            partnerId: n.partnerId,
            createdAt: n.createdAt,
            readAt: DateTime.utc(2026),
          ),
        );
      }
    }
    return const Ok(null);
  }

  @override
  Future<Result<void>> registerPushToken(String token, {required String app, required String platform}) async {
    tokens[token] = (app: app, platform: platform);
    return const Ok(null);
  }

  @override
  Future<Result<void>> unregisterPushToken(String token) async {
    tokens.remove(token);
    return const Ok(null);
  }
}

/// A shop's requests in memory; accept / decline change the status.
class FakeShopOrdersRepository implements ShopOrdersRepository {
  new({List<CustomerOrder>? orders}) : orders = [...?orders];

  final List<CustomerOrder> orders;
  final calls = <String>[];

  /// Make the next call fail with this.
  AppFailure? failure;

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  /// A pickup request for 2 kg of wash & iron, replying by [respondBy].
  static CustomerOrder sampleRequest({
    required DateTime createdAt,
    required DateTime respondBy,
    String id = 'r1',
    String code = 'BBS-2612-0042',
    HandOver handOver = HandOver.pickup,
    OrderStatus status = OrderStatus.requested,
  }) {
    final wash = FakeShopRepository.sampleProfile.services.firstWhere((s) => s.id == 'sv4');
    return CustomerOrder(
      id: id,
      code: code,
      status: status,
      shopId: 's1',
      shopName: 'Maa Tarini Tailors',
      customerName: 'Asha',
      handOver: handOver,
      createdAt: createdAt,
      respondBy: respondBy,
      slotStart: createdAt.add(const Duration(hours: 23)),
      slotEnd: createdAt.add(const Duration(hours: 24)),
      readyDate: DateTime.utc(2026, 12, 10),
      pickupAddress: handOver == HandOver.pickup ? 'Flat 4B, Sai Residency, Patia' : null,
      notes: 'Starch the cotton sarees',
      categoryId: 3,
      lines: [OrderLine(id: '$id-l1', names: wash.names, mode: wash.mode, qty: 1, weightG: 2000, unitPricePaise: 8000)],
      estimatePaise: 16000,
      bill: Bill(itemsPaise: 16000, discountPct: 10, pickupFeePaise: handOver == HandOver.pickup ? 3000 : 0),
    );
  }

  CustomerOrder _with(CustomerOrder o, OrderStatus status, [String? note]) =>
      copyOrder(o, status: status, statusNote: note);

  final eventLog = <String, List<OrderEvent>>{};
  final photoList = <String, List<OrderPhoto>>{};
  var _photoNo = 1;

  void _event(String id, String kind, OrderStatus? from, OrderStatus? to, [String? note]) => eventLog
      .putIfAbsent(id, () => <OrderEvent>[])
      .add(
        OrderEvent(
          kind: kind,
          fromStatus: from,
          toStatus: to,
          actorRole: 'shop',
          employeeCode: 'EMP-03',
          note: note,
          createdAt: DateTime.utc(2026, 12, 7, 5, 30),
        ),
      );

  Result<void> _moveTo(String id, OrderStatus from, OrderStatus to, String call) {
    calls.add('$call $id');
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == id);
    if (i < 0 || orders[i].status != from) return const Err(ServerFailure());
    orders[i] = _with(orders[i], to);
    _event(id, 'status', from, to);
    return const Ok(null);
  }

  @override
  Future<Result<List<CustomerOrder>>> active(String partnerId) async =>
      _fail() ??
      Ok([
        for (final o in orders)
          if (const {
            OrderStatus.accepted,
            OrderStatus.received,
            OrderStatus.inProgress,
            OrderStatus.ready,
          }.contains(o.status))
            o,
      ]);

  @override
  Future<Result<ReceiveOutcome>> receive(String orderId, List<ReceiveLine> lines, {String? note}) async {
    calls.add('receive $orderId');
    final f = _fail<ReceiveOutcome>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    final o = orders[i];
    final updated = [
      for (final l in o.lines)
        switch (lines.where((r) => r.id == l.id).firstOrNull) {
          null => l,
          final r => OrderLine(
            id: l.id,
            names: l.names,
            mode: l.mode,
            qty: r.qty ?? l.qty,
            weightG: r.weightG ?? l.weightG,
            unitPricePaise: r.unitPricePaise ?? l.unitPricePaise,
            tagNo: r.tagNo ?? l.tagNo,
          ),
        },
    ];
    if (updated.any((l) => l.amountPaise == null)) return const Err(ServerFailure(debugMessage: 'price missing'));
    final total = updated.fold<int>(0, (a, l) => a + l.amountPaise!);
    final bill = Bill(
      itemsPaise: total,
      discountPct: o.bill.discountPct,
      pickupFeePaise: o.bill.pickupFeePaise,
      expressPct: o.bill.expressPct,
      isFinal: true,
    );
    final estimate = o.estimatePaise;
    if (estimate != null && total * 100 > estimate * 115) {
      if ((note?.trim().length ?? 0) < 2) return const Err(ServerFailure(debugMessage: 'reason needed'));
      orders[i] = copyOrder(
        o,
        lines: updated,
        bill: bill,
        finalApprovalRequestedAt: DateTime.utc(2026, 12, 7, 6),
        finalAmountNote: note!.trim(),
      );
      return const Ok(ReceiveOutcome.approvalNeeded);
    }
    orders[i] = copyOrder(o, status: OrderStatus.received, lines: updated, bill: bill);
    _event(orderId, 'status', OrderStatus.accepted, OrderStatus.received);
    return const Ok(ReceiveOutcome.received);
  }

  @override
  Future<Result<void>> startWork(String orderId) async =>
      _moveTo(orderId, OrderStatus.received, OrderStatus.inProgress, 'startWork');

  @override
  Future<Result<void>> markReady(String orderId) async {
    final o = orders.where((o) => o.id == orderId).firstOrNull;
    return _moveTo(orderId, o?.status ?? OrderStatus.inProgress, OrderStatus.ready, 'markReady');
  }

  @override
  Future<Result<void>> handOver(String orderId, int amountPaise, PaymentMode mode) async {
    calls.add('handOver $orderId $amountPaise ${mode.wire}');
    final r = _moveTo(orderId, OrderStatus.ready, OrderStatus.delivered, 'deliver');
    if (r is Ok) {
      final i = orders.indexWhere((o) => o.id == orderId);
      orders[i] = copyOrder(orders[i], amountPaidPaise: amountPaise, paymentMode: mode);
    }
    return r;
  }

  @override
  Future<Result<void>> reviseReadyDate(String orderId, DateTime date, String reason) async {
    calls.add('revise $orderId ${date.toIso8601String().substring(0, 10)} $reason');
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    orders[i] = copyOrder(orders[i], revisedReadyDate: date);
    _event(orderId, 'date_revised', orders[i].status, orders[i].status, reason);
    return const Ok(null);
  }

  @override
  Future<Result<void>> undoLastChange(String orderId, String reason) async {
    calls.add('undo $orderId $reason');
    final f = _fail<void>();
    if (f != null) return f;
    final last = eventLog[orderId]?.where((e) => e.kind == 'status').lastOrNull;
    if (last == null || last.fromStatus == null) return const Err(ServerFailure());
    final i = orders.indexWhere((o) => o.id == orderId);
    orders[i] = _with(orders[i], last.fromStatus!);
    _event(orderId, 'revert', last.toStatus, last.fromStatus, reason);
    return const Ok(null);
  }

  @override
  Future<Result<List<OrderEvent>>> events(String orderId) async => _fail() ?? Ok([...?eventLog[orderId]]);

  @override
  Future<Result<List<OrderPhoto>>> photos(String orderId) async => _fail() ?? Ok([...?photoList[orderId]]);

  @override
  Future<Result<void>> addPhoto(String orderId, OrderPhotoStage stage, Uint8List bytes) async {
    final f = _fail<void>();
    if (f != null) return f;
    final n = _photoNo++;
    photoList.putIfAbsent(orderId, () => []).add(OrderPhoto(id: 'ph$n', stage: stage.wire, path: '$orderId/$n.jpg'));
    return const Ok(null);
  }

  @override
  Future<Result<String>> photoUrl(String path) async => const Err(NetworkFailure());

  @override
  Future<Result<List<CustomerOrder>>> requests(String partnerId) async =>
      _fail() ??
      Ok(
        [
          for (final o in orders)
            if (o.status == OrderStatus.requested) o,
        ]..sort((a, b) => a.respondBy!.compareTo(b.respondBy!)),
      );

  @override
  Future<Result<CustomerOrder?>> order(String id) async => _fail() ?? Ok(orders.where((o) => o.id == id).firstOrNull);

  @override
  Future<Result<void>> accept(String orderId) async {
    calls.add('accept $orderId');
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    orders[i] = _with(orders[i], OrderStatus.accepted);
    return const Ok(null);
  }

  @override
  Future<Result<void>> decline(String orderId, String reason) async {
    calls.add('decline $orderId $reason');
    final f = _fail<void>();
    if (f != null) return f;
    final i = orders.indexWhere((o) => o.id == orderId);
    orders[i] = _with(orders[i], OrderStatus.declined, reason);
    return const Ok(null);
  }
}

/// Chats in memory. [reply] adds a message from the other side, as Realtime
/// would deliver it.
class FakeChatRepository implements ChatRepository {
  new({List<ChatThread>? threads}) : threadList = [...?threads];

  final List<ChatThread> threadList;
  final messagesByThread = <String, List<ChatMessage>>{};
  final reports = <({String messageId, ChatReportReason reason, String? note})>[];
  final sentPhotos = <Uint8List>[];
  final _changes = StreamController<void>.broadcast();
  var _next = 1;

  /// Make the next call fail with this.
  AppFailure? failure;

  /// The person's side, for "mine" and unread.
  ChatSide side = ChatSide.customer;

  Err<T>? _fail<T>() {
    final f = failure;
    if (f == null) return null;
    failure = null;
    return Err(f);
  }

  ChatThread _copy(
    ChatThread t, {
    bool? unread,
    bool? blockedByMe,
    String? lastBody,
    bool? lastHasPhoto,
    bool? lastFromShop,
    DateTime? lastMessageAt,
  }) => ChatThread(
    id: t.id,
    partnerId: t.partnerId,
    shopName: t.shopName,
    customerName: t.customerName,
    orderId: t.orderId,
    orderCode: t.orderCode,
    lastMessageAt: lastMessageAt ?? t.lastMessageAt,
    lastBody: lastBody ?? t.lastBody,
    lastHasPhoto: lastHasPhoto ?? t.lastHasPhoto,
    lastFromShop: lastFromShop ?? t.lastFromShop,
    unread: unread ?? t.unread,
    blockedByMe: blockedByMe ?? t.blockedByMe,
    blockedByOther: t.blockedByOther,
    isOpen: t.isOpen,
  );

  void _update(String id, ChatThread Function(ChatThread) f) {
    final i = threadList.indexWhere((t) => t.id == id);
    if (i >= 0) threadList[i] = f(threadList[i]);
  }

  /// A message from the other side arrives.
  void reply(String threadId, String body, {String? employeeCode, DateTime? at}) {
    final fromShop = side == ChatSide.customer;
    final when = at ?? DateTime.utc(2026, 12, 7, 6);
    messagesByThread
        .putIfAbsent(threadId, () => [])
        .add(
          ChatMessage(id: 'm${_next++}', fromShop: fromShop, body: body, employeeCode: employeeCode, createdAt: when),
        );
    _update(
      threadId,
      (t) => _copy(t, unread: true, lastBody: body, lastFromShop: fromShop, lastMessageAt: when, lastHasPhoto: false),
    );
    _changes.add(null);
  }

  @override
  Future<Result<List<ChatThread>>> threads({String? partnerId}) async =>
      _fail() ??
      Ok([
        for (final t in threadList)
          if (t.lastMessageAt != null && (partnerId == null || t.partnerId == partnerId)) t,
      ]);

  @override
  Future<Result<ChatThread?>> thread(String threadId, {String? partnerId}) async =>
      _fail() ?? Ok(threadList.where((t) => t.id == threadId).firstOrNull);

  ChatThread _newThread(String id, String partnerId, {String? orderId, String? orderCode}) => ChatThread(
    id: id,
    partnerId: partnerId,
    shopName: FakeShopRepository.sampleProfile.name,
    customerName: 'Asha',
    orderId: orderId,
    orderCode: orderCode,
  );

  @override
  Future<Result<String>> openShopChat(String partnerId) async {
    final f = _fail<String>();
    if (f != null) return f;
    final existing = threadList.where((t) => t.partnerId == partnerId && t.orderId == null).firstOrNull;
    if (existing != null) return Ok(existing.id);
    final t = _newThread('ask-$partnerId', partnerId);
    threadList.add(t);
    return Ok(t.id);
  }

  @override
  Future<Result<String>> openOrderChat(String orderId) async {
    final f = _fail<String>();
    if (f != null) return f;
    final existing = threadList.where((t) => t.orderId == orderId).firstOrNull;
    if (existing != null) return Ok(existing.id);
    final t = _newThread('order-$orderId', 's1', orderId: orderId, orderCode: 'BBS-2612-0042');
    threadList.add(t);
    return Ok(t.id);
  }

  @override
  Future<Result<List<ChatMessage>>> messages(String threadId, {int limit = 200}) async =>
      _fail() ?? Ok([...?messagesByThread[threadId]]);

  @override
  Stream<void> messageChanges(String threadId) => _changes.stream;

  @override
  Stream<void> threadChanges() => _changes.stream;

  @override
  Future<Result<void>> send(String threadId, {String? body, Uint8List? photo}) async {
    final f = _fail<void>();
    if (f != null) return f;
    final t = threadList.firstWhere((t) => t.id == threadId);
    if (!t.canWrite) {
      return Err(ValidationFailure(field: t.isOpen ? 'chat:blocked' : 'chat:closed'));
    }
    if (photo != null) sentPhotos.add(photo);
    final fromShop = side == ChatSide.shop;
    final when = DateTime.utc(2026, 12, 7, 5, 31);
    messagesByThread
        .putIfAbsent(threadId, () => [])
        .add(
          ChatMessage(
            id: 'm${_next++}',
            fromShop: fromShop,
            body: body?.trim().isEmpty ?? true ? null : body!.trim(),
            photoPath: photo == null ? null : '$threadId/p${_next++}.jpg',
            employeeCode: fromShop ? 'EMP-03' : null,
            createdAt: when,
            mine: true,
          ),
        );
    _update(
      threadId,
      (t) => _copy(
        t,
        lastBody: body,
        lastHasPhoto: photo != null,
        lastFromShop: fromShop,
        lastMessageAt: when,
        unread: false,
      ),
    );
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void>> markRead(String threadId) async {
    _update(threadId, (t) => _copy(t, unread: false));
    return const Ok(null);
  }

  @override
  Future<Result<void>> setBlocked(String threadId, {required bool blocked}) async {
    final f = _fail<void>();
    if (f != null) return f;
    _update(threadId, (t) => _copy(t, blockedByMe: blocked));
    return const Ok(null);
  }

  @override
  Future<Result<void>> report(String messageId, ChatReportReason reason, {String? note}) async {
    final f = _fail<void>();
    if (f != null) return f;
    if (reports.any((r) => r.messageId == messageId)) return const Err(ConflictFailure());
    reports.add((messageId: messageId, reason: reason, note: note));
    return const Ok(null);
  }

  @override
  Future<Result<String>> photoUrl(String path) async => const Err(NetworkFailure());
}
