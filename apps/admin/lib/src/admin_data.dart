import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gys_core/gys_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime? _ts(Object? v) => v == null ? null : DateTime.parse(v as String);
int _n(Object? v) => (v! as num).toInt();

/// `public.partner_status` value.
String shopStatusDb(ShopStatus s) => switch (s) {
  ShopStatus.draft => 'draft',
  ShopStatus.submitted => 'submitted',
  ShopStatus.underReview => 'under_review',
  ShopStatus.live => 'live',
  ShopStatus.rejected => 'rejected',
  ShopStatus.suspended => 'suspended',
};

/// Ok, or an [AppFailure]; a refused change carries the database's own
/// explanation (our text, e.g. "cannot move a shop from draft to live"),
/// read with [refusalMessage]. Only admin screens show it.
typedef AdminResult = Result<void>;

/// The failure of a refused admin change carries the database's message.
String? refusalMessage(AppFailure f) => f.debugMessage != null && f.debugMessage!.startsWith('refused: ')
    ? f.debugMessage!.substring('refused: '.length)
    : null;

@immutable
class DashboardCounts {
  const new(this.values);

  factory fromRow(Map<String, dynamic> r) => DashboardCounts({for (final e in r.entries) e.key: _n(e.value)});

  /// shops_waiting, shops_draft, shops_live, shops_suspended, shops_rejected,
  /// review_requests, documents_pending, reports_open, customers,
  /// shop_people, new_people_7d.
  final Map<String, int> values;

  int operator [](String key) => values[key] ?? 0;
}

@immutable
class AdminShop {
  const new({
    required this.id,
    required this.name,
    required this.code,
    required this.status,
    required this.area,
    required this.createdAt,
    this.statusReason,
    this.ownerName,
    this.ownerPhone,
    this.gst,
    this.udyam,
    this.documentsPending = 0,
    this.reportsOpen = 0,
    this.submittedAt,
    this.reviewRequestedAt,
    this.vertical = 'clothing',
    this.shopKind,
  });

  factory fromRow(Map<String, dynamic> r) => AdminShop(
    id: r['partner_id'] as String,
    name: r['shop_name'] as String,
    code: r['shop_code'] as String,
    status: ShopStatus.parse(r['status'] as String),
    statusReason: r['status_reason'] as String?,
    area: r['area_name'] as String? ?? '',
    ownerName: r['owner_name'] as String?,
    ownerPhone: r['owner_phone'] as String?,
    gst: r['gst_number'] as String?,
    udyam: r['udyam_number'] as String?,
    documentsPending: _n(r['documents_pending']),
    reportsOpen: _n(r['reports_open']),
    submittedAt: _ts(r['submitted_at']),
    reviewRequestedAt: _ts(r['review_requested_at']),
    createdAt: _ts(r['created_at'])!,
    vertical: r['vertical'] as String? ?? 'clothing',
    shopKind: r['shop_kind'] as String?,
  );

  final String id;
  final String name;
  final String code;
  final ShopStatus status;
  final String? statusReason;
  final String area;
  final String? ownerName;
  final String? ownerPhone;
  final String? gst;
  final String? udyam;
  final int documentsPending;
  final int reportsOpen;
  final DateTime? submittedAt;
  final DateTime? reviewRequestedAt;
  final DateTime createdAt;

  /// `clothing` or `beauty`.
  final String vertical;

  /// Beauty shops: `hair_salon` or `beauty_parlour`.
  final String? shopKind;
}

@immutable
class AdminDocument {
  const new({
    required this.id,
    required this.kind,
    required this.status,
    required this.path,
    required this.createdAt,
    this.note,
  });

  final String id;

  /// id_proof, shop_proof, gst, other.
  final String kind;
  final DocStatus status;
  final String path;
  final String? note;
  final DateTime createdAt;
}

@immutable
class AdminStaff {
  const new({
    required this.memberId,
    required this.userId,
    required this.code,
    required this.role,
    required this.status,
    required this.permissions,
    required this.hasPassword,
    this.name,
    this.phone,
    this.idLast4,
    this.idPath,
    this.idDeleteAfter,
  });

  factory fromRow(Map<String, dynamic> r) => AdminStaff(
    memberId: r['member_id'] as String,
    userId: r['user_id'] as String,
    name: r['display_name'] as String?,
    phone: r['phone'] as String?,
    code: r['employee_code'] as String,
    role: r['role'] as String,
    status: switch (r['status']) {
      'paused' => MemberStatus.paused,
      'removed' => MemberStatus.removed,
      _ => MemberStatus.active,
    },
    permissions: StaffPermissions(
      editPrices: r['can_edit_prices'] as bool,
      sendQuotes: r['can_send_quotes'] as bool,
      seeCustomerPhone: r['can_see_customer_phone'] as bool,
    ),
    hasPassword: r['has_password'] as bool,
    idLast4: r['id_last4'] as String?,
    idPath: r['id_path'] as String?,
    idDeleteAfter: _ts(r['id_delete_after']),
  );

  final String memberId;
  final String userId;
  final String? name;
  final String? phone;
  final String code;
  final String role;
  final MemberStatus status;
  final StaffPermissions permissions;
  final bool hasPassword;
  final String? idLast4;
  final String? idPath;
  final DateTime? idDeleteAfter;
}

/// Everything an admin needs to decide on a shop.
@immutable
class AdminShopDetail {
  const new({
    required this.shop,
    required this.partner,
    this.documents = const [],
    this.photos = const [],
    this.services = const [],
    this.hours = const [],
    this.staff = const [],
    this.reports = const [],
    this.feeThisMonth,
    this.agreement,
    this.upi,
  });

  final AdminShop shop;

  /// The `partners` row (address, description, languages, flags…).
  final Map<String, dynamic> partner;
  final List<AdminDocument> documents;

  /// (kind, public url).
  final List<(String, String)> photos;

  /// (name, price paise or null, pricing mode, active).
  final List<Map<String, dynamic>> services;
  final List<OpeningHours> hours;
  final List<AdminStaff> staff;
  final List<AdminReport> reports;

  /// This month's ₹99: due / paid / waived; null when not billable yet.
  final FeeStatus? feeThisMonth;

  /// (version, accepted at, fee paise, device info).
  final Map<String, dynamic>? agreement;
  final String? upi;
}

@immutable
class AdminPerson {
  const new({
    required this.userId,
    required this.createdAt,
    this.name,
    this.phone,
    this.area,
    this.language,
    this.orders = 0,
    this.shops = const [],
  });

  factory fromRow(Map<String, dynamic> r) => AdminPerson(
    userId: r['user_id'] as String,
    name: r['display_name'] as String?,
    phone: r['phone'] as String?,
    area: r['area_name'] as String?,
    language: r['language'] as String?,
    createdAt: _ts(r['created_at'])!,
    orders: _n(r['orders']),
    shops: (r['shops'] as List? ?? const []).cast<Map<String, dynamic>>(),
  );

  final String userId;
  final String? name;
  final String? phone;
  final String? area;
  final String? language;
  final DateTime createdAt;
  final int orders;

  /// {partner_id, shop_name, member_id, role, employee_code, status, name}.
  final List<Map<String, dynamic>> shops;
}

@immutable
class AdminReport {
  const new({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.note,
    this.resolution,
  });

  final String id;
  final String shopId;
  final String shopName;

  /// closed_or_moved, wrong_details, rude_or_unsafe, fake_or_stolen, other.
  final String reason;
  final String? note;

  /// open, actioned, dismissed.
  final String status;
  final String? resolution;
  final DateTime createdAt;
}

@immutable
class AuditEntry {
  const new({
    required this.action,
    required this.entity,
    required this.createdAt,
    this.entityId,
    this.before,
    this.after,
    this.reason,
  });

  final String action;
  final String entity;
  final String? entityId;
  final Object? before;
  final Object? after;
  final String? reason;
  final DateTime createdAt;
}

/// One row of the admin order search (`admin_orders`).
@immutable
class AdminOrderRow {
  const new({
    required this.id,
    required this.code,
    required this.status,
    required this.shopId,
    required this.shopName,
    required this.customerName,
    required this.createdAt,
    this.customerPhone,
    this.totalPaise,
    this.problem = false,
  });

  factory fromRow(Map<String, dynamic> r) => AdminOrderRow(
    id: r['order_id'] as String,
    code: r['code'] as String,
    status: OrderStatus.parse(r['status']),
    shopId: r['partner_id'] as String,
    shopName: r['shop_name'] as String,
    customerName: r['customer_name'] as String,
    customerPhone: r['customer_phone'] as String?,
    totalPaise: (r['total_paise'] as num?)?.toInt(),
    createdAt: _ts(r['created_at'])!,
    problem: r['problem'] as bool? ?? false,
  );

  final String id;
  final String code;
  final OrderStatus status;
  final String shopId;
  final String shopName;
  final String customerName;
  final String? customerPhone;
  final int? totalPaise;
  final DateTime createdAt;

  /// An open problem report, or on hold after collection.
  final bool problem;
}

/// An order with its history, photos and problem reports, for the admin.
@immutable
class AdminOrderDetail {
  const new({required this.order, this.events = const [], this.photos = const [], this.issues = const []});

  final CustomerOrder order;
  final List<OrderEvent> events;
  final List<OrderPhoto> photos;
  final List<AdminIssue> issues;
}

/// A customer's problem report on an order (`admin_issues`).
@immutable
class AdminIssue {
  const new({
    required this.id,
    required this.orderId,
    required this.orderCode,
    required this.orderStatus,
    required this.shopId,
    required this.shopName,
    required this.customerName,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.note,
    this.photoPaths = const [],
    this.resolution,
  });

  factory fromRow(Map<String, dynamic> r) => AdminIssue(
    id: r['issue_id'] as String,
    orderId: r['order_id'] as String,
    orderCode: r['order_code'] as String,
    orderStatus: OrderStatus.parse(r['order_status']),
    shopId: r['partner_id'] as String,
    shopName: r['shop_name'] as String,
    customerName: r['customer_name'] as String,
    reason: IssueReason.parse(r['reason']),
    note: r['note'] as String?,
    photoPaths: [for (final x in r['photo_paths'] as List? ?? const []) x as String],
    status: switch (r['status']) {
      'in_review' => IssueStatus.inReview,
      'resolved' => IssueStatus.resolved,
      _ => IssueStatus.open,
    },
    resolution: r['resolution_note'] as String?,
    createdAt: _ts(r['created_at'])!,
  );

  final String id;
  final String orderId;
  final String orderCode;
  final OrderStatus orderStatus;
  final String shopId;
  final String shopName;
  final String customerName;
  final IssueReason reason;
  final String? note;
  final List<String> photoPaths;
  final IssueStatus status;
  final String? resolution;
  final DateTime createdAt;
}

/// A reported chat message with the chat it belongs to (`admin_chat_reports`).
@immutable
class AdminChatReport {
  const new({
    required this.id,
    required this.reason,
    required this.status,
    required this.createdAt,
    required this.messageId,
    required this.fromShop,
    required this.threadId,
    required this.shopName,
    required this.customerName,
    required this.byCustomer,
    this.note,
    this.resolution,
    this.body,
    this.photoPath,
    this.employeeCode,
    this.orderCode,
  });

  factory fromRow(Map<String, dynamic> r) => AdminChatReport(
    id: r['report_id'] as String,
    reason: r['reason'] as String,
    note: r['note'] as String?,
    status: r['status'] as String,
    resolution: r['resolution_note'] as String?,
    createdAt: _ts(r['created_at'])!,
    messageId: r['message_id'] as String,
    body: r['message_body'] as String?,
    photoPath: r['message_photo'] as String?,
    fromShop: r['sender_role'] == 'shop',
    employeeCode: r['employee_code'] as String?,
    threadId: r['thread_id'] as String,
    shopName: r['shop_name'] as String,
    customerName: r['customer_name'] as String,
    orderCode: r['order_code'] as String?,
    byCustomer: r['reporter_role'] == 'customer',
  );

  final String id;

  /// abusive, spam, unsafe, other.
  final String reason;
  final String? note;

  /// open, actioned, dismissed.
  final String status;
  final String? resolution;
  final DateTime createdAt;
  final String messageId;
  final String? body;
  final String? photoPath;
  final bool fromShop;
  final String? employeeCode;
  final String threadId;
  final String shopName;
  final String customerName;
  final String? orderCode;
  final bool byCustomer;
}

/// One shop's ₹99 for one month (`admin_fees`).
@immutable
class AdminFeeRow {
  const new({
    required this.shopId,
    required this.shopName,
    required this.status,
    required this.amountPaise,
    this.shopCode,
    this.method,
    this.note,
    this.recordedAt,
  });

  final String shopId;
  final String shopName;
  final String? shopCode;
  final FeeStatus status;
  final int amountPaise;

  /// upi, cash or other (paid months).
  final String? method;

  /// The admin's reason (UPI reference, who collected it…).
  final String? note;
  final DateTime? recordedAt;
}

/// The admin website's reads and changes. Every change takes a reason.
abstract interface class AdminRepository {
  Future<Result<DashboardCounts>> dashboard();
  Future<Result<List<AdminShop>>> shops({ShopStatus? status, String? query});
  Future<Result<AdminShopDetail>> shop(String partnerId);

  /// [kind]: `customers` or `shop`.
  Future<Result<List<AdminPerson>>> people(String kind, {String? query});
  Future<Result<List<AdminReport>>> reports({bool openOnly = true});
  Future<Result<List<AuditEntry>>> audit({int limit = 100});

  /// A short-lived link to a private document (shop documents, staff IDs).
  Future<Result<String>> documentLink(String path);

  /// db value of [ShopStatus] plus `closed`.
  Future<AdminResult> setShopStatus(String partnerId, String status, String reason);
  Future<AdminResult> reviewDocument(String documentId, DocStatus status, String note);

  /// A live shop's new name or address was checked.
  Future<AdminResult> clearReview(String partnerId, String reason);
  Future<AdminResult> verifyWomenTailors(String partnerId, {required bool verified, required String reason});
  Future<AdminResult> updateShop(String partnerId, Map<String, Object?> changes, String reason);
  Future<AdminResult> updateShopPrivate(String partnerId, Map<String, Object?> changes, String reason);
  Future<AdminResult> updateProfile(String userId, Map<String, Object?> changes, String reason);
  Future<AdminResult> setMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
    required String reason,
    String? name,
  });

  /// [status]: actioned, dismissed or open (re-open).
  Future<AdminResult> resolveReport(String reportId, String status, String note);

  /// [filter]: null, active, done or problem.
  Future<Result<List<AdminOrderRow>>> orders({String? query, String? filter});
  Future<Result<AdminOrderDetail>> order(String orderId);

  /// A link to an order photo, valid for 5 minutes.
  Future<Result<String>> orderPhotoLink(String path);
  Future<Result<List<AdminIssue>>> issues({bool openOnly = true});

  /// [status]: in_review, resolved (answer shown to the customer) or open.
  Future<AdminResult> updateIssue(String issueId, IssueStatus status, String note);
  Future<Result<List<AdminChatReport>>> chatReports({bool openOnly = true});

  /// The whole reported chat, oldest first.
  Future<Result<List<ChatMessage>>> chatMessages(String threadId);
  Future<Result<String>> chatPhotoLink(String path);

  /// [status]: actioned, dismissed or open.
  Future<AdminResult> resolveChatReport(String reportId, String status, String note);
  Future<AdminResult> setDiscount(String partnerId, int pct, String reason);

  /// Every shop billable in the month of [month], unpaid first.
  Future<Result<List<AdminFeeRow>>> fees(DateTime month);

  /// [status]: paid ([method] upi / cash / other), waived, or due (undo).
  Future<AdminResult> setFee(String partnerId, DateTime month, FeeStatus status, String? method, String reason);
}

class SupabaseAdminRepository implements AdminRepository {
  const new(this._client);

  final SupabaseClient _client;
  static const _timeout = Duration(seconds: 20);

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run().timeout(_timeout));
    } on PostgrestException catch (e) {
      // Our own messages from the admin functions: safe to show to admins.
      if (e.code == 'P0001' || e.code == '22023' || e.code == '23514') {
        return Err(ValidationFailure(debugMessage: 'refused: ${e.message}'));
      }
      return Err(AppFailure.from(e));
    } on Object catch (e) {
      return Err(AppFailure.from(e));
    }
  }

  Future<AdminResult> _rpc(String fn, Map<String, Object?> params) =>
      _guard(() => _client.rpc<void>(fn, params: params));

  @override
  Future<Result<DashboardCounts>> dashboard() => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('admin_dashboard');
    return DashboardCounts.fromRow((rows.first as Map).cast<String, dynamic>());
  });

  @override
  Future<Result<List<AdminShop>>> shops({ShopStatus? status, String? query}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'admin_shops',
      params: {'p_status': status == null ? null : shopStatusDb(status), 'p_query': query, 'p_limit': 300},
    );
    return [for (final r in rows.cast<Map<String, dynamic>>()) AdminShop.fromRow(r)];
  });

  @override
  Future<Result<AdminShopDetail>> shop(String partnerId) => _guard(() async {
    final partner = await _client.from('partners').select().eq('id', partnerId).single();
    final results = await Future.wait<Object?>([
      _client.rpc<List<dynamic>>('admin_shops', params: {'p_query': partner['shop_code'], 'p_limit': 5}),
      Future.value(partner),
      _client
          .from('partner_documents')
          .select('id, kind, status, storage_path, review_note, created_at')
          .eq('partner_id', partnerId)
          .order('created_at', ascending: false),
      _client
          .from('partner_photos')
          .select('kind, storage_path, sort')
          .eq('partner_id', partnerId)
          .order('sort', ascending: true),
      _client
          .from('services')
          .select(
            'custom_name, pricing_mode, price_paise, active, turnaround_days, duration_min, audience, garment_types(name)',
          )
          .eq('partner_id', partnerId)
          .order('created_at', ascending: true),
      _client
          .from('partner_hours')
          .select('weekday, opens, closes')
          .eq('partner_id', partnerId)
          .order('weekday', ascending: true),
      _client.rpc<List<dynamic>>('admin_shop_staff', params: {'p_partner': partnerId}),
      _client
          .from('shop_reports')
          .select('id, reason, note, status, resolution_note, created_at')
          .eq('partner_id', partnerId)
          .order('created_at', ascending: false),
      _client.rpc<List<dynamic>>('admin_fees'),
      _client
          .from('partner_agreements')
          .select('version, accepted_at, fee_paise, device_info')
          .eq('partner_id', partnerId)
          .order('accepted_at', ascending: false)
          .limit(1),
      _client.from('partner_private').select('upi_id').eq('partner_id', partnerId).maybeSingle(),
    ]);
    final shopRow = (results[0]! as List).cast<Map<String, dynamic>>().firstWhere((r) => r['partner_id'] == partnerId);
    List<Map<String, dynamic>> rows(int i) => (results[i]! as List).cast<Map<String, dynamic>>();
    final shop = AdminShop.fromRow(shopRow);
    return AdminShopDetail(
      shop: shop,
      partner: partner,
      documents: [
        for (final d in rows(2))
          AdminDocument(
            id: d['id'] as String,
            kind: d['kind'] as String,
            status: switch (d['status']) {
              'approved' => DocStatus.approved,
              'rejected' => DocStatus.rejected,
              _ => DocStatus.pending,
            },
            path: d['storage_path'] as String,
            note: d['review_note'] as String?,
            createdAt: _ts(d['created_at'])!,
          ),
      ],
      photos: [
        for (final p in rows(3))
          (p['kind'] as String, _client.storage.from('work-photos').getPublicUrl(p['storage_path'] as String)),
      ],
      services: [
        for (final s in rows(4))
          {
            'name': s['custom_name'] ?? ((s['garment_types'] as Map?)?['name'] as Map?)?['en'] ?? '',
            'mode': s['pricing_mode'],
            'price_paise': s['price_paise'],
            'active': s['active'],
            'days': s['turnaround_days'],
            'minutes': s['duration_min'],
            'audience': s['audience'],
          },
      ],
      hours: [for (final h in rows(5)) OpeningHours.fromJson(h)],
      staff: [for (final s in rows(6)) AdminStaff.fromRow(s)],
      reports: [
        for (final r in rows(7))
          AdminReport(
            id: r['id'] as String,
            shopId: partnerId,
            shopName: shop.name,
            reason: r['reason'] as String,
            note: r['note'] as String?,
            status: r['status'] as String,
            resolution: r['resolution_note'] as String?,
            createdAt: _ts(r['created_at'])!,
          ),
      ],
      feeThisMonth: switch (rows(8).where((r) => r['partner_id'] == partnerId).firstOrNull?['status']) {
        final String s => FeeStatus.values.byName(s),
        _ => null,
      },
      agreement: rows(9).isEmpty ? null : rows(9).first,
      upi: (results[10] as Map<String, dynamic>?)?['upi_id'] as String?,
    );
  });

  @override
  Future<Result<List<AdminPerson>>> people(String kind, {String? query}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'admin_people',
      params: {'p_kind': kind, 'p_query': query, 'p_limit': 300},
    );
    return [for (final r in rows.cast<Map<String, dynamic>>()) AdminPerson.fromRow(r)];
  });

  @override
  Future<Result<List<AdminReport>>> reports({bool openOnly = true}) => _guard(() async {
    var q = _client
        .from('shop_reports')
        .select('id, partner_id, reason, note, status, resolution_note, created_at, partners(shop_name)');
    if (openOnly) q = q.eq('status', 'open');
    final rows = await q.order('created_at', ascending: false).limit(300);
    return [
      for (final r in rows)
        AdminReport(
          id: r['id'] as String,
          shopId: r['partner_id'] as String,
          shopName: (r['partners'] as Map?)?['shop_name'] as String? ?? '',
          reason: r['reason'] as String,
          note: r['note'] as String?,
          status: r['status'] as String,
          resolution: r['resolution_note'] as String?,
          createdAt: _ts(r['created_at'])!,
        ),
    ];
  });

  @override
  Future<Result<List<AuditEntry>>> audit({int limit = 100}) => _guard(() async {
    final rows = await _client
        .from('audit_log')
        .select('action, entity, entity_id, before, after, reason, created_at')
        .order('created_at', ascending: false)
        .limit(limit);
    return [
      for (final r in rows)
        AuditEntry(
          action: r['action'] as String,
          entity: r['entity'] as String,
          entityId: r['entity_id'] as String?,
          before: r['before'],
          after: r['after'],
          reason: r['reason'] as String?,
          createdAt: _ts(r['created_at'])!,
        ),
    ];
  });

  @override
  Future<Result<String>> documentLink(String path) =>
      _guard(() => _client.storage.from('partner-docs').createSignedUrl(path, 300));

  @override
  Future<AdminResult> setShopStatus(String partnerId, String status, String reason) =>
      _rpc('admin_set_shop_status', {'p_partner': partnerId, 'p_status': status, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> clearReview(String partnerId, String reason) =>
      _rpc('admin_clear_shop_review', {'p_partner': partnerId, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> reviewDocument(String documentId, DocStatus status, String note) =>
      _rpc('admin_review_document', {'p_document': documentId, 'p_status': status.name, 'p_note': note.trim()});

  @override
  Future<AdminResult> verifyWomenTailors(String partnerId, {required bool verified, required String reason}) =>
      _rpc('admin_verify_women_tailors', {'p_partner': partnerId, 'p_verified': verified, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> updateShop(String partnerId, Map<String, Object?> changes, String reason) =>
      _rpc('admin_update_shop', {'p_partner': partnerId, 'p_changes': changes, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> updateShopPrivate(String partnerId, Map<String, Object?> changes, String reason) =>
      _rpc('admin_update_shop_private', {'p_partner': partnerId, 'p_changes': changes, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> updateProfile(String userId, Map<String, Object?> changes, String reason) =>
      _rpc('admin_update_profile', {'p_user': userId, 'p_changes': changes, 'p_reason': reason.trim()});

  @override
  Future<AdminResult> setMember(
    String memberId, {
    required String role,
    required MemberStatus status,
    required StaffPermissions permissions,
    required String reason,
    String? name,
  }) => _rpc('admin_set_member', {
    'p_member': memberId,
    'p_role': role,
    'p_status': status.name,
    'p_can_edit_prices': permissions.editPrices && role == 'manager',
    'p_can_send_quotes': permissions.sendQuotes,
    'p_can_see_customer_phone': permissions.seeCustomerPhone,
    'p_name': name,
    'p_reason': reason.trim(),
  });

  @override
  Future<Result<List<AdminOrderRow>>> orders({String? query, String? filter}) => _guard(() async {
    final q = query?.trim();
    final rows = await _client.rpc<List<dynamic>>(
      'admin_orders',
      params: {'p_query': q == null || q.isEmpty ? null : q, 'p_filter': filter, 'p_limit': 300},
    );
    return [for (final r in rows.cast<Map<String, dynamic>>()) AdminOrderRow.fromRow(r)];
  });

  @override
  Future<Result<AdminOrderDetail>> order(String orderId) => _guard(() async {
    final results = await Future.wait<Object?>([
      _client.from('orders').select(orderSelectColumns).eq('id', orderId).single(),
      readOrderEvents(_client, orderId),
      readOrderPhotos(_client, orderId),
      _client.rpc<List<dynamic>>('admin_issues', params: {'p_open_only': false}),
    ]);
    return AdminOrderDetail(
      order: CustomerOrder.fromJson(results[0]! as Map<String, dynamic>),
      events: results[1]! as List<OrderEvent>,
      photos: results[2]! as List<OrderPhoto>,
      issues: [
        for (final r in (results[3]! as List).cast<Map<String, dynamic>>())
          if (r['order_id'] == orderId) AdminIssue.fromRow(r),
      ],
    );
  });

  @override
  Future<Result<String>> orderPhotoLink(String path) =>
      _guard(() => _client.storage.from('order-media').createSignedUrl(path, 300));

  @override
  Future<Result<List<AdminIssue>>> issues({bool openOnly = true}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('admin_issues', params: {'p_open_only': openOnly});
    return [for (final r in rows.cast<Map<String, dynamic>>()) AdminIssue.fromRow(r)];
  });

  @override
  Future<AdminResult> updateIssue(String issueId, IssueStatus status, String note) => _rpc('admin_update_issue', {
    'p_issue': issueId,
    'p_status': switch (status) {
      IssueStatus.open => 'open',
      IssueStatus.inReview => 'in_review',
      IssueStatus.resolved => 'resolved',
    },
    'p_note': note.trim(),
  });

  @override
  Future<Result<List<AdminChatReport>>> chatReports({bool openOnly = true}) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('admin_chat_reports', params: {'p_open_only': openOnly});
    return [for (final r in rows.cast<Map<String, dynamic>>()) AdminChatReport.fromRow(r)];
  });

  @override
  Future<Result<List<ChatMessage>>> chatMessages(String threadId) => _guard(() async {
    final rows = await _client
        .from('chat_messages')
        .select('id, sender_id, sender_role, employee_code, body, photo_path, created_at')
        .eq('thread_id', threadId)
        .order('created_at', ascending: true)
        .limit(500);
    return [for (final r in rows) ChatMessage.fromJson(r)];
  });

  @override
  Future<Result<String>> chatPhotoLink(String path) =>
      _guard(() => _client.storage.from('chat-photos').createSignedUrl(path, 300));

  @override
  Future<AdminResult> resolveChatReport(String reportId, String status, String note) =>
      _rpc('admin_resolve_chat_report', {'p_report': reportId, 'p_status': status, 'p_note': note.trim()});

  @override
  Future<AdminResult> setDiscount(String partnerId, int pct, String reason) =>
      _rpc('admin_set_discount', {'p_partner': partnerId, 'p_pct': pct, 'p_reason': reason.trim()});

  static String _monthParam(DateTime m) =>
      '${m.year.toString().padLeft(4, '0')}-${m.month.toString().padLeft(2, '0')}-01';

  @override
  Future<Result<List<AdminFeeRow>>> fees(DateTime month) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('admin_fees', params: {'p_month': _monthParam(month)});
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        AdminFeeRow(
          shopId: r['partner_id'] as String,
          shopName: r['shop_name'] as String,
          shopCode: r['shop_code'] as String?,
          status: FeeStatus.values.byName(r['status'] as String),
          amountPaise: _n(r['amount_paise']),
          method: r['method'] as String?,
          note: r['note'] as String?,
          recordedAt: _ts(r['recorded_at']),
        ),
    ];
  });

  @override
  Future<AdminResult> setFee(String partnerId, DateTime month, FeeStatus status, String? method, String reason) =>
      _rpc('admin_set_fee', {
        'p_partner': partnerId,
        'p_month': _monthParam(month),
        'p_status': status.name,
        'p_method': method,
        'p_reason': reason.trim(),
      });

  @override
  Future<AdminResult> resolveReport(String reportId, String status, String note) =>
      _rpc('admin_resolve_report', {'p_report': reportId, 'p_status': status, 'p_note': note.trim()});
}

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => SupabaseAdminRepository(ref.watch(supabaseClientProvider)),
);
