import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/bulk_search/bulk_search_home_screen.dart';
import 'package:musika/features/bulk_search/bulk_search_session_screen.dart';

const _packages = [
  {
    'code': 'basic',
    'name': 'Basic Bulk Search',
    'description': 'Advanced filters for a focused search.',
    'price': '499',
    'shortlist_limit': 30,
    'features': ['Up to 30 musician profiles', 'Downloadable shortlist'],
    'active': true,
  },
  {
    'code': 'advanced',
    'name': 'Advanced Bulk Search',
    'description': 'More discovery and comparison.',
    'price': '699',
    'shortlist_limit': 60,
    'features': ['Up to 60 musician profiles', 'Bulk invitations'],
    'active': true,
  },
  {
    'code': 'professional',
    'name': 'Professional Bulk Search',
    'description': 'The widest discovery and a report.',
    'price': '999',
    'shortlist_limit': 100,
    'features': ['Up to 100 musician profiles', 'Recruitment report'],
    'active': true,
  },
];

final _overview = {
  'packages': _packages,
  'purchases': [],
  'sessions': [],
  'available_credits': 0,
};

const _musician = {
  'id': 'm1',
  'name': 'Luna Acoustic',
  'email': 'luna@musika.ph',
  'location': 'Manila',
  'photo_url': null,
  'genres': ['Acoustic', 'Pop'],
  'bio': 'Acoustic covers and original OPM pop.',
  'rate_min': '3000',
  'available': true,
  'demo_link': 'https://youtu.be/demo',
  'primary_role': 'Vocalist',
  'experience_level': 'Professional',
  'years_experience': 6,
  'availability_status': 'available',
  'performance_type': 'Solo',
  'skills': ['Acoustic guitar', 'Harmony'],
  'qualifications': 'Regular acoustic sets.',
  'province': 'Metro Manila',
  'region': 'NCR',
  'open_to_opportunities': true,
  'average_rating': 4.9,
  'review_count': 12,
  'created_at': '2026-01-01T00:00:00Z',
};

final _session = {
  'id': 's1',
  'title': 'Butuan concert search',
  'package_code': 'basic',
  'package_name': 'Basic Bulk Search',
  'shortlist_limit': 30,
  'shortlist_count': 0,
  'invitation_pending': 0,
  'invitation_accepted': 0,
  'status': 'active',
  'created_at': '2026-12-06T00:00:00Z',
};

class _FakeBulkDio {
  List<Map<String, dynamic>> shortlist = [];
  Map<String, dynamic>? lastPatch;

  Dio build() {
    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final path = options.path;
          if (path == '/bulk-search' && options.method == 'GET') {
            return handler.resolve(
              Response(requestOptions: options, data: _overview),
            );
          }
          if (path == '/bulk-search/purchases' && options.method == 'POST') {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'id': 'p1',
                  'package_code': 'basic',
                  'package_name': 'Basic Bulk Search',
                  'price': '499',
                  'shortlist_limit': 30,
                  'status': 'pending_payment',
                  'created_at': '2026-12-06T00:00:00Z',
                  'transaction': {
                    'id': 't1',
                    'provider': 'manual',
                    'payment_reference': 'BTS-TEST123',
                    'provider_reference': null,
                    'amount': '499',
                    'currency': 'PHP',
                    'status': 'pending',
                    'verified_at': null,
                    'created_at': '2026-12-06T00:00:00Z',
                  },
                },
              ),
            );
          }
          if (path == '/bulk-search/sessions/s1') {
            return handler.resolve(
              Response(requestOptions: options, data: _session),
            );
          }
          if (path == '/bulk-search/sessions/s1/shortlist') {
            if (options.method == 'POST') {
              shortlist = [_musician];
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'session_id': 's1',
                  'items': shortlist,
                  'count': shortlist.length,
                  'limit': 30,
                  'remaining': 30 - shortlist.length,
                },
              ),
            );
          }
          if (path == '/bulk-search/sessions/s1/invitations') {
            return handler.resolve(
              Response(requestOptions: options, data: []),
            );
          }
          if (path == '/bulk-search/sessions/s1/musicians') {
            return handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'items': [_musician],
                  'total': 1,
                  'limit': 50,
                  'offset': 0,
                },
              ),
            );
          }
          if (options.method == 'PATCH') {
            lastPatch = Map<String, dynamic>.from(options.data as Map);
          }
          return handler.resolve(
            Response(requestOptions: options, data: {}),
          );
        },
      ),
    );
    return dio;
  }
}

void main() {
  Future<_FakeBulkDio> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final fake = _FakeBulkDio();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(fake.build())],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: BulkSearchHomeScreen()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return fake;
  }

  testWidgets('shows the three packages and the payment-pending order flow', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Bulk Talent Search'), findsWidgets);
    expect(find.text('Basic Bulk Search'), findsOneWidget);
    expect(find.text('Advanced Bulk Search'), findsOneWidget);
    expect(find.text('Professional Bulk Search'), findsOneWidget);
    expect(find.text('₱499'), findsOneWidget);
    expect(find.text('₱699'), findsOneWidget);
    expect(find.text('₱999'), findsOneWidget);
    expect(find.text('Purchase Package'), findsNWidgets(3));

    await tester.tap(find.text('Purchase Package').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Order summary'), findsOneWidget);
    await tester.tap(find.text('Create order'));
    await tester.pumpAndSettle();
    expect(find.text('Payment pending verification'), findsOneWidget);
    expect(find.textContaining('BTS-TEST123'), findsOneWidget);
  });

  testWidgets('session page renders filters, real results and shortlist capacity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final fake = _FakeBulkDio();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(fake.build())],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BulkSearchSessionScreen(sessionId: 's1'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Butuan concert search'), findsOneWidget);
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Luna Acoustic'), findsOneWidget);
    expect(find.text('Instrument / role'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.textContaining('0 / 30 shortlist slots used'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(find.textContaining('Add Selected to Shortlist (1)'), findsOneWidget);
    await tester.tap(find.textContaining('Add Selected to Shortlist (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('1 / 30 shortlist slots used'), findsOneWidget);
  });
}
