import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';

DateTime _dt(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal() ?? DateTime.now();

class AdminAttention {
  final int pendingPayments;
  final int placementDisputes;
  final int suspendedUsers;
  final int stuckGigs;
  final int overduePayments;
  final String oldestPendingPayer;
  final String oldestPendingItem;
  final int oldestPendingHours;

  const AdminAttention({
    required this.pendingPayments,
    required this.placementDisputes,
    required this.suspendedUsers,
    required this.stuckGigs,
    required this.overduePayments,
    required this.oldestPendingPayer,
    required this.oldestPendingItem,
    required this.oldestPendingHours,
  });

  factory AdminAttention.fromJson(Map<String, dynamic> json) => AdminAttention(
        pendingPayments: (json['pending_payments'] as num?)?.toInt() ?? 0,
        placementDisputes: (json['placement_disputes'] as num?)?.toInt() ?? 0,
        suspendedUsers: (json['suspended_users'] as num?)?.toInt() ?? 0,
        stuckGigs: (json['stuck_gigs'] as num?)?.toInt() ?? 0,
        overduePayments: (json['overdue_payments'] as num?)?.toInt() ?? 0,
        oldestPendingPayer: json['oldest_pending_payer']?.toString() ?? '',
        oldestPendingItem: json['oldest_pending_item']?.toString() ?? '',
        oldestPendingHours:
            (json['oldest_pending_hours'] as num?)?.toInt() ?? 0,
      );
}

class AdminGrowth {
  final int users;
  final int musicians;
  final int clients;
  final int recruiters;
  final int openGigs;
  final int monthlyBookings;
  final String verifiedRevenue;
  final String pendingRevenue;
  final int newUsersWeek;
  final int newGigsWeek;

  const AdminGrowth({
    required this.users,
    required this.musicians,
    required this.clients,
    required this.recruiters,
    required this.openGigs,
    required this.monthlyBookings,
    required this.verifiedRevenue,
    required this.pendingRevenue,
    required this.newUsersWeek,
    required this.newGigsWeek,
  });

  factory AdminGrowth.fromJson(Map<String, dynamic> json) => AdminGrowth(
        users: (json['users'] as num?)?.toInt() ?? 0,
        musicians: (json['musicians'] as num?)?.toInt() ?? 0,
        clients: (json['clients'] as num?)?.toInt() ?? 0,
        recruiters: (json['recruiters'] as num?)?.toInt() ?? 0,
        openGigs: (json['open_gigs'] as num?)?.toInt() ?? 0,
        monthlyBookings: (json['monthly_bookings'] as num?)?.toInt() ?? 0,
        verifiedRevenue: json['verified_revenue']?.toString() ?? '0',
        pendingRevenue: json['pending_revenue']?.toString() ?? '0',
        newUsersWeek: (json['new_users_week'] as num?)?.toInt() ?? 0,
        newGigsWeek: (json['new_gigs_week'] as num?)?.toInt() ?? 0,
      );
}

class AdminActivityPoint {
  final DateTime date;
  final int signups;
  final int bookings;

  const AdminActivityPoint({
    required this.date,
    required this.signups,
    required this.bookings,
  });

  factory AdminActivityPoint.fromJson(Map<String, dynamic> json) =>
      AdminActivityPoint(
        date: _dt(json['date']),
        signups: (json['signups'] as num?)?.toInt() ?? 0,
        bookings: (json['bookings'] as num?)?.toInt() ?? 0,
      );
}

class AdminActivity {
  final String id;
  final String action;
  final String adminName;
  final String summary;
  final String targetType;
  final String targetId;
  final DateTime createdAt;

  const AdminActivity({
    required this.id,
    required this.action,
    required this.adminName,
    required this.summary,
    required this.targetType,
    required this.targetId,
    required this.createdAt,
  });

  factory AdminActivity.fromJson(Map<String, dynamic> json) => AdminActivity(
        id: json['id']?.toString() ?? '',
        action: json['action']?.toString() ?? '',
        adminName: json['admin_name']?.toString() ?? '',
        summary: json['summary']?.toString() ?? '',
        targetType: json['target_type']?.toString() ?? '',
        targetId: json['target_id']?.toString() ?? '',
        createdAt: _dt(json['created_at']),
      );
}

class AdminOverview {
  final AdminAttention attention;
  final AdminGrowth growth;
  final List<AdminActivity> recentActivity;
  final List<AdminActivityPoint> activity;

  const AdminOverview({
    required this.attention,
    required this.growth,
    required this.recentActivity,
    required this.activity,
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) => AdminOverview(
        attention: AdminAttention.fromJson(
          (json['attention'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        growth: AdminGrowth.fromJson(
          (json['growth'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        recentActivity: ((json['recent_activity'] as List?) ?? [])
            .map((e) => AdminActivity.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        activity: ((json['activity'] as List?) ?? [])
            .map((e) =>
                AdminActivityPoint.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class AdminPayment {
  final String id;
  final String source;
  final String referenceId;
  final String payerName;
  final String payerEmail;
  final String item;
  final String amount;
  final String status;
  final String? paymentReference;
  final DateTime createdAt;
  final int waitingHours;

  const AdminPayment({
    required this.id,
    required this.source,
    required this.referenceId,
    required this.payerName,
    required this.payerEmail,
    required this.item,
    required this.amount,
    required this.status,
    required this.paymentReference,
    required this.createdAt,
    required this.waitingHours,
  });

  bool get isPending => status == 'pending';

  factory AdminPayment.fromJson(Map<String, dynamic> json) => AdminPayment(
        id: json['id']?.toString() ?? '',
        source: json['source']?.toString() ?? '',
        referenceId: json['reference_id']?.toString() ?? '',
        payerName: json['payer_name']?.toString() ?? '',
        payerEmail: json['payer_email']?.toString() ?? '',
        item: json['item']?.toString() ?? '',
        amount: json['amount']?.toString() ?? '0',
        status: json['status']?.toString() ?? 'pending',
        paymentReference: json['payment_reference']?.toString(),
        createdAt: _dt(json['created_at']),
        waitingHours: (json['waiting_hours'] as num?)?.toInt() ?? 0,
      );
}

class AdminPaymentList {
  final List<AdminPayment> items;
  final int pending;
  final int verified;
  final int rejected;

  const AdminPaymentList({
    required this.items,
    required this.pending,
    required this.verified,
    required this.rejected,
  });

  factory AdminPaymentList.fromJson(Map<String, dynamic> json) =>
      AdminPaymentList(
        items: ((json['items'] as List?) ?? [])
            .map((e) => AdminPayment.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        pending: (json['pending'] as num?)?.toInt() ?? 0,
        verified: (json['verified'] as num?)?.toInt() ?? 0,
        rejected: (json['rejected'] as num?)?.toInt() ?? 0,
      );
}

class AdminUser {
  final String id;
  final String name;
  final String email;
  final String role;
  final String location;
  final DateTime createdAt;
  final bool isSuspended;
  final String suspendedReason;

  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.location,
    required this.createdAt,
    required this.isSuspended,
    required this.suspendedReason,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
        location: json['location']?.toString() ?? '',
        createdAt: _dt(json['created_at']),
        isSuspended: json['is_suspended'] == true,
        suspendedReason: json['suspended_reason']?.toString() ?? '',
      );
}

class AdminUserActivity {
  final String label;
  final String meta;
  final DateTime createdAt;

  const AdminUserActivity({
    required this.label,
    required this.meta,
    required this.createdAt,
  });

  factory AdminUserActivity.fromJson(Map<String, dynamic> json) =>
      AdminUserActivity(
        label: json['label']?.toString() ?? '',
        meta: json['meta']?.toString() ?? '',
        createdAt: _dt(json['created_at']),
      );
}

class AdminUserDetail extends AdminUser {
  final Map<String, int> counts;
  final List<AdminUserActivity> recentActivity;

  const AdminUserDetail({
    required super.id,
    required super.name,
    required super.email,
    required super.role,
    required super.location,
    required super.createdAt,
    required super.isSuspended,
    required super.suspendedReason,
    required this.counts,
    required this.recentActivity,
  });

  factory AdminUserDetail.fromJson(Map<String, dynamic> json) {
    final base = AdminUser.fromJson(json);
    return AdminUserDetail(
      id: base.id,
      name: base.name,
      email: base.email,
      role: base.role,
      location: base.location,
      createdAt: base.createdAt,
      isSuspended: base.isSuspended,
      suspendedReason: base.suspendedReason,
      counts: ((json['counts'] as Map?) ?? const {}).map(
        (key, value) => MapEntry(key.toString(), (value as num?)?.toInt() ?? 0),
      ),
      recentActivity: ((json['recent_activity'] as List?) ?? [])
          .map((e) =>
              AdminUserActivity.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }
}

class AdminAuditEntry {
  final String id;
  final String adminName;
  final String adminEmail;
  final String action;
  final String targetType;
  final String targetId;
  final String summary;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final DateTime createdAt;

  const AdminAuditEntry({
    required this.id,
    required this.adminName,
    required this.adminEmail,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.summary,
    required this.before,
    required this.after,
    required this.createdAt,
  });

  factory AdminAuditEntry.fromJson(Map<String, dynamic> json) => AdminAuditEntry(
        id: json['id']?.toString() ?? '',
        adminName: json['admin_name']?.toString() ?? '',
        adminEmail: json['admin_email']?.toString() ?? '',
        action: json['action']?.toString() ?? '',
        targetType: json['target_type']?.toString() ?? '',
        targetId: json['target_id']?.toString() ?? '',
        summary: json['summary']?.toString() ?? '',
        before: (json['before'] as Map?)?.cast<String, dynamic>(),
        after: (json['after'] as Map?)?.cast<String, dynamic>(),
        createdAt: _dt(json['created_at']),
      );
}

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverview>((ref) async {
  final res = await ref.watch(dioProvider).get('/admin/overview');
  return AdminOverview.fromJson((res.data as Map).cast<String, dynamic>());
});
