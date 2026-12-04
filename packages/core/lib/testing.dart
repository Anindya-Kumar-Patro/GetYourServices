/// In-memory fakes of the core repositories, for widget tests and previews.
library;

import 'dart:async';

import 'package:gys_core/gys_core.dart';

class FakeAuthRepository implements AuthRepository {
  new({String? signedInAs, this.validCode = '123456'}) : _uid = signedInAs;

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
    _uid = null;
    _changes.add(null);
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

  static const areaList = [
    AreaItem(id: 1, slug: 'patia', names: {'en': 'Patia', 'or': 'ପଟିଆ', 'hi': 'पटिया'}),
    AreaItem(id: 2, slug: 'saheed-nagar', names: {'en': 'Saheed Nagar', 'or': 'ସହିଦ ନଗର', 'hi': 'शहीद नगर'}),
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
