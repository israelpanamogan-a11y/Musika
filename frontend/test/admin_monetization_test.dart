import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/admin/admin_monetization_screen.dart';

class _FakeAdminDio {
  Map<String, dynamic>? lastPatch;

  Dio build() {
    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path.contains('/admin/bulk-search/purchases')) {
            handler.resolve(Response(requestOptions: options, data: []));
          } else if (options.method == 'PATCH') {
            lastPatch = Map<String, dynamic>.from(options.data as Map);
            handler.resolve(Response(requestOptions: options, data: _data));
          } else {
            handler.resolve(Response(requestOptions: options, data: _data));
          }
        },
      ),
    );
    return dio;
  }
}

final _data = {
  'status': MonetizationStatus.defaultJson(),
  'stats': {
    'registered_musicians': 8,
    'registered_venues': 2,
    'active_venues': 1,
    'monthly_successful_bookings': 1,
    'promotion_revenue': '0',
    'booking_fee_revenue': '0',
    'subscription_revenue': '0',
    'commission_revenue': '0',
    'monthly_booking_target': 50,
    'payment_integration_ready': false,
    'phase_5_ready': false,
  },
};

void main() {
  Future<_FakeAdminDio> pumpAdmin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fake = _FakeAdminDio();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(fake.build())],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: AdminMonetizationScreen()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    return fake;
  }

  testWidgets('shows growth, revenue and phase status', (tester) async {
    await pumpAdmin(tester);

    expect(find.text('Monetization'), findsOneWidget);
    expect(find.text('Phase 1: Initial growth'), findsOneWidget);
    expect(find.text('Registered musicians'), findsOneWidget);
    expect(find.text('Registered venues'), findsOneWidget);
    expect(find.text('Active venues'), findsOneWidget);
    expect(find.text('Bookings this month'), findsOneWidget);
    expect(find.text('Promotion revenue'), findsOneWidget);
    expect(find.text('Venue booking fees'), findsWidgets);
    expect(find.text('Subscription revenue'), findsOneWidget);
    expect(find.text('Transaction commissions'), findsOneWidget);
    expect(find.text('Recruitment success fees'), findsOneWidget);
    expect(find.text('Venue booking fee'), findsOneWidget);
    expect(find.textContaining('1 of 50 bookings this month'), findsOneWidget);
  });

  testWidgets('Phase 3 toggle and rate save send admin updates', (tester) async {
    final fake = await pumpAdmin(tester);

    await tester.tap(find.byKey(const Key('adminPhase3Toggle')));
    await tester.pumpAndSettle();
    expect(fake.lastPatch?['booking_fees_enabled'], isTrue);

    await tester.enterText(find.byKey(const Key('adminBookingFeeRate')), '4.00');
    await tester.tap(find.byKey(const Key('adminSaveRate')));
    await tester.pumpAndSettle();
    expect(fake.lastPatch?['booking_fee_percent'], '4.00');
  });
}
