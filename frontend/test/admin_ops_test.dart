import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/admin/admin_audit_screen.dart';
import 'package:musika/features/admin/admin_overview_screen.dart';
import 'package:musika/features/admin/admin_payments_screen.dart';
import 'package:musika/features/admin/admin_user_detail_screen.dart';
import 'package:musika/features/admin/admin_users_screen.dart';

Dio _fakeDio() {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final path = options.path;
        if (path.contains('/admin/overview')) {
          handler.resolve(Response(requestOptions: options, data: _overview));
        } else if (path.contains('/admin/payments')) {
          handler.resolve(Response(requestOptions: options, data: _payments));
        } else if (path.endsWith('/admin/users/u1')) {
          handler.resolve(Response(requestOptions: options, data: _userDetail));
        } else if (path.endsWith('/admin/users')) {
          handler.resolve(Response(requestOptions: options, data: _users));
        } else if (path.contains('/admin/audit')) {
          handler.resolve(Response(requestOptions: options, data: _audit));
        } else {
          handler.resolve(Response(requestOptions: options, data: []));
        }
      },
    ),
  );
  return dio;
}

final _overview = {
  'attention': {
    'pending_payments': 2,
    'placement_disputes': 1,
    'suspended_users': 0,
    'stuck_gigs': 3,
    'overdue_payments': 1,
    'oldest_pending_payer': 'Star Records',
    'oldest_pending_item': 'Professional package',
    'oldest_pending_hours': 26,
  },
  'growth': {
    'users': 128,
    'musicians': 96,
    'clients': 24,
    'recruiters': 8,
    'open_gigs': 14,
    'monthly_bookings': 9,
    'verified_revenue': '2475',
    'pending_revenue': '1197',
    'new_users_week': 4,
    'new_gigs_week': 2,
  },
  'activity': [
    for (var i = 0; i < 30; i++)
      {
        'date': '2026-11-${(i + 1).toString().padLeft(2, '0')}',
        'signups': i % 4,
        'bookings': i % 3,
      },
  ],
  'recent_activity': [
    {
      'id': 'a1',
      'action': 'payment_verified',
      'admin_name': 'Ray Admin',
      'summary': 'Verified payment GC-8841 for Star Records.',
      'target_type': 'bulk_search',
      'target_id': 'p1',
      'created_at': '2026-12-08T10:42:00Z',
    },
  ],
};

final _payments = {
  'items': [
    {
      'id': 'bulk_search:p1',
      'source': 'bulk_search',
      'reference_id': 'p1',
      'payer_name': 'Star Records',
      'payer_email': 'star@label.ph',
      'item': 'Professional package · 100 searches',
      'amount': '999',
      'status': 'pending',
      'payment_reference': 'GC-8841-2207',
      'created_at': '2026-12-08T09:12:00Z',
      'waiting_hours': 26,
    },
  ],
  'pending': 1,
  'verified': 0,
  'rejected': 0,
};

final _users = [
  {
    'id': 'u1',
    'name': 'Luna Acoustic',
    'email': 'luna@musika.ph',
    'role': 'musician',
    'location': 'Manila',
    'created_at': '2026-11-02T09:00:00Z',
    'is_suspended': false,
    'suspended_reason': '',
  },
];

final _userDetail = {
  ..._users.first,
  'counts': {'applications': 4, 'accepted': 1},
  'recent_activity': [
    {
      'label': 'Friday Night Acoustic Set',
      'meta': 'Application pending · Makati',
      'created_at': '2026-12-07T10:00:00Z',
    },
  ],
};

final _audit = [
  {
    'id': 'e1',
    'admin_name': 'Ray Admin',
    'admin_email': 'admin@musika.ph',
    'action': 'payment_verified',
    'target_type': 'bulk_search',
    'target_id': 'p1',
    'summary': 'Verified payment GC-8841 for Star Records.',
    'before': {'status': 'pending'},
    'after': {'status': 'verified'},
    'created_at': '2026-12-08T10:42:00Z',
  },
];

void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(_fakeDio())],
        child: MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('overview shows attention, growth and recent activity', (tester) async {
    await pump(tester, const AdminOverviewScreen());
    expect(find.textContaining('Good '), findsOneWidget);
    expect(find.text('Payments to verify'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Verified revenue'), findsOneWidget);
    expect(find.text('₱2,475'), findsOneWidget);
    expect(find.textContaining('Verified payment GC-8841'), findsOneWidget);
  });

  testWidgets('payments queue shows pending item and detail action', (tester) async {
    await pump(tester, const AdminPaymentsScreen());
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Professional package · 100 searches'), findsOneWidget);
    expect(find.text('Star Records'), findsOneWidget);
    expect(find.text('₱999'), findsOneWidget);
    expect(find.text('Waiting 26h'), findsOneWidget);
  });

  testWidgets('users list shows account and status', (tester) async {
    await pump(tester, const AdminUsersScreen());
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Luna Acoustic'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('user detail shows actions and recent activity', (tester) async {
    await pump(tester, const AdminUserDetailScreen(userId: 'u1'));
    expect(find.text('Luna Acoustic'), findsOneWidget);
    expect(find.text('Suspend'), findsOneWidget);
    expect(find.text('Force logout'), findsOneWidget);
    expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
    expect(find.text('Applications'), findsOneWidget);
  });

  testWidgets('audit log is read-only and exportable', (tester) async {
    await pump(tester, const AdminAuditScreen());
    expect(find.text('Audit log'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    expect(find.text('payment verified'), findsOneWidget);
    expect(find.textContaining('Verified payment GC-8841'), findsOneWidget);
  });
}
