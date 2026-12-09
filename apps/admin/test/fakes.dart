import 'dart:async';

import 'package:gys_admin/src/admin_auth.dart';
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_core/gys_core.dart';

const qrSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10" fill="black"/></svg>';

class FakeAdminAuth implements AdminAuth {
  new({this.current = AdminStage.signedOut, this.hasFactor = false, this.isAdmin = true});

  AdminStage current;
  bool hasFactor;
  bool isAdmin;
  final calls = <String>[];
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> changes() => _changes.stream;

  @override
  Future<AdminStage> stage() async => current;

  @override
  Future<Result<void>> signIn(String email, String password) async {
    calls.add('signIn');
    if (email != 'admin@dwaartak.example' || password != 'right-password') {
      return const Err(ValidationFailure(field: 'login'));
    }
    current = hasFactor ? AdminStage.needsCode : AdminStage.needsEnrol;
    return const Ok(null);
  }

  @override
  Future<Result<TotpSetup>> startEnrol() async {
    calls.add('startEnrol');
    return const Ok(TotpSetup(factorId: 'f1', qrSvg: qrSvg, secret: 'JBSWY3DPEHPK3PXP'));
  }

  @override
  Future<Result<void>> verify(String code, {String? factorId}) async {
    calls.add('verify ${factorId ?? 'existing'}');
    if (code != '123456') return const Err(ValidationFailure(field: 'code'));
    hasFactor = true;
    current = isAdmin ? AdminStage.ready : AdminStage.notAdmin;
    return const Ok(null);
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    current = AdminStage.signedOut;
  }
}

final created = DateTime.utc(2026, 12, 8, 6);

AdminShop sampleShop({
  ShopStatus status = ShopStatus.submitted,
  String id = 'p1',
  String name = 'Maa Tarini Tailors',
}) => AdminShop(
  id: id,
  name: name,
  code: 'K7M2QX',
  status: status,
  area: 'Patia',
  ownerName: 'Olga Das',
  ownerPhone: '+919000000002',
  gst: id == 'p1' ? '21AAAAA0000A1Z5' : null,
  documentsPending: 1,
  submittedAt: created,
  createdAt: created,
);

class FakeAdminRepository implements AdminRepository {
  final calls = <String>[];
  ShopStatus status = ShopStatus.submitted;

  /// Make the next change come back refused with this text.
  String? refuse;

  AdminResult _change(String call) {
    calls.add(call);
    final r = refuse;
    refuse = null;
    return r == null ? const Ok(null) : Err(ValidationFailure(debugMessage: 'refused: $r'));
  }

  @override
  Future<Result<DashboardCounts>> dashboard() async => const Ok(
    DashboardCounts({
      'shops_waiting': 2,
      'shops_draft': 5,
      'shops_live': 44,
      'shops_suspended': 1,
      'shops_rejected': 0,
      'review_requests': 0,
      'documents_pending': 3,
      'reports_open': 1,
      'customers': 120,
      'shop_people': 61,
      'new_people_7d': 9,
    }),
  );

  @override
  Future<Result<List<AdminShop>>> shops({ShopStatus? status, String? query}) async {
    calls.add('shops ${status?.name} ${query ?? ''}');
    final all = [
      sampleShop(status: this.status),
      sampleShop(status: ShopStatus.live, id: 'p2', name: 'Neel Wash & Iron'),
    ];
    return Ok([
      for (final s in all)
        if (status == null || s.status == status) s,
    ]);
  }

  @override
  Future<Result<AdminShopDetail>> shop(String partnerId) async => Ok(
    AdminShopDetail(
      shop: sampleShop(status: status),
      partner: const {
        'shop_name': 'Maa Tarini Tailors',
        'address': 'Plot 9, Patia',
        'landmark': 'Opposite KIIT gate',
        'languages': ['or', 'hi'],
        'serves': ['women'],
        'women_tailors_declared': true,
      },
      documents: [
        AdminDocument(id: 'd1', kind: 'id_proof', status: DocStatus.pending, path: 'p1/id.pdf', createdAt: created),
      ],
      staff: const [
        AdminStaff(
          memberId: 'm1',
          userId: 'u1',
          name: 'Olga Das',
          phone: '+919000000002',
          code: 'EMP-01',
          role: 'owner',
          status: MemberStatus.active,
          permissions: StaffPermissions(),
          hasPassword: false,
        ),
        AdminStaff(
          memberId: 'm2',
          userId: 'u2',
          name: 'Ravi',
          phone: '+919000000003',
          code: 'EMP-02',
          role: 'staff',
          status: MemberStatus.active,
          permissions: StaffPermissions(),
          hasPassword: true,
          idLast4: '4821',
          idPath: 'p1/staff/m2/a.jpg',
        ),
      ],
      services: const [
        {'name': 'Blouse stitching', 'mode': 'from', 'price_paise': 45000, 'active': true, 'days': 5},
      ],
      commissionBps: 1000,
    ),
  );

  @override
  Future<Result<List<AdminPerson>>> people(String kind, {String? query}) async {
    calls.add('people $kind ${query ?? ''}');
    return Ok([
      AdminPerson(
        userId: 'c1',
        name: 'Asha Demo',
        phone: '+919000000001',
        area: 'Patia',
        createdAt: created,
        orders: 3,
        shops: kind == 'shop'
            ? const [
                {
                  'partner_id': 'p1',
                  'shop_name': 'Maa Tarini Tailors',
                  'role': 'staff',
                  'employee_code': 'EMP-02',
                  'status': 'active',
                },
              ]
            : const [],
      ),
    ]);
  }

  @override
  Future<Result<List<AdminReport>>> reports({bool openOnly = true}) async => Ok([
    AdminReport(
      id: 'r1',
      shopId: 'p1',
      shopName: 'Maa Tarini Tailors',
      reason: 'wrong_details',
      note: 'Address is wrong',
      status: 'open',
      createdAt: created,
    ),
  ]);

  @override
  Future<Result<List<AuditEntry>>> audit({int limit = 100}) async => Ok([
    AuditEntry(
      action: 'admin_update_shop',
      entity: 'partners',
      entityId: 'p1',
      before: const {'shop_name': 'Maa Tarini'},
      after: const {'shop_name': 'Maa Tarini Tailors'},
      reason: 'Owner asked',
      createdAt: created,
    ),
  ]);

  @override
  Future<Result<String>> documentLink(String path) async {
    calls.add('link $path');
    return const Ok('https://example.invalid/doc');
  }

  @override
  Future<AdminResult> setShopStatus(String partnerId, String status, String reason) async =>
      _change('status $partnerId $status "$reason"');

  @override
  Future<AdminResult> reviewDocument(String documentId, DocStatus status, String note) async =>
      _change('document $documentId ${status.name}');

  @override
  Future<AdminResult> clearReview(String partnerId, String reason) async => _change('clearReview $partnerId');

  @override
  Future<AdminResult> setCommission(String partnerId, int bps, DateTime from, String reason) async =>
      _change('commission $partnerId $bps');

  @override
  Future<AdminResult> verifyWomenTailors(String partnerId, {required bool verified, required String reason}) async =>
      _change('women $partnerId $verified');

  @override
  Future<AdminResult> updateShop(String partnerId, Map<String, Object?> changes, String reason) async =>
      _change('updateShop $partnerId $changes');

  @override
  Future<AdminResult> updateShopPrivate(String partnerId, Map<String, Object?> changes, String reason) async =>
      _change('updateShopPrivate $partnerId $changes');

  @override
  Future<AdminResult> updateProfile(String userId, Map<String, Object?> changes, String reason) async =>
      _change('updateProfile $userId $changes');

  @override
  Future<AdminResult> setMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
    required String reason,
    String? name,
  }) async => _change('member $memberId ${status.name}');

  @override
  Future<AdminResult> resolveReport(String reportId, String status, String note) async =>
      _change('report $reportId $status');
}
