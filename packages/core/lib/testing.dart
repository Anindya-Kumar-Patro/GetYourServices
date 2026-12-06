/// In-memory fakes of the core repositories, for widget tests and previews.
library;

import 'dart:async';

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

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _uid = null;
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
  new({List<ShopSummary>? shops}) : allShops = shops ?? sampleShops;

  final List<ShopSummary> allShops;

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
  Future<Result<List<CategoryItem>>> categories() async => const Ok(categoryList);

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
