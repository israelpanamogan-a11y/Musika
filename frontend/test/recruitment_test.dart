import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/recruitment/recruitment_screen.dart';

const _placement = {
  'id': 'p1',
  'recruiter_id': 'r1',
  'recruiter_name': 'Star Label PH',
  'musician_id': 'm1',
  'musician_name': 'Luna Acoustic',
  'client_id': 'c1',
  'client_name': 'Sunset Bar',
  'invite_id': null,
  'project_name': 'Concert',
  'description': 'A paid live engagement.',
  'role_needed': 'Guitarist',
  'location': 'Butuan City',
  'performance_date': '2026-12-20',
  'compensation': '5000.00',
  'requirements': 'Own instrument',
  'message': 'We would like to hire you.',
  'fee_amount': '175.00',
  'fee_payer': 'recruiter',
  'status': 'pending_musician',
  'payment_status': 'pending',
  'musician_accepted_at': null,
  'client_confirmed_at': null,
  'successful_at': null,
  'verified_at': null,
  'dispute_note': '',
  'created_at': '2026-12-06T10:00:00Z',
  'fee_transaction': null,
  'audits': [],
};

const _summary = {
  'total_requests': 1,
  'musicians_discovered': 1,
  'shortlisted_musicians': 0,
  'successful_placements': 0,
  'pending_placements': 1,
  'total_fees': '0',
  'pending_fees': '0',
  'paid_fees': '0',
};

class _RoleNotifier extends AuthNotifier {
  _RoleNotifier(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: role == 'musician' ? 'm1' : 'r1',
          role: role,
          name: role == 'musician' ? 'Luna Acoustic' : 'Star Label PH',
          email: '$role@test.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

class _FakeDio {
  String? lastPost;
  Dio build() {
    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final p = options.path;
          if (options.method == 'POST') {
            lastPost = p;
            handler.resolve(Response(requestOptions: options, data: _placement));
          } else if (p.contains('/recruitment/placements/mine')) {
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'items': [_placement],
                  'total': 1,
                  'limit': 50,
                  'offset': 0,
                },
              ),
            );
          } else if (p.contains('/recruitment/summary')) {
            handler.resolve(Response(requestOptions: options, data: _summary));
          } else if (p.contains('/recruitment/clients')) {
            handler.resolve(
              Response(
                requestOptions: options,
                data: [
                  {'id': 'c1', 'name': 'Sunset Bar', 'location': 'Makati'},
                ],
              ),
            );
          } else if (p.contains('/musicians')) {
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'items': [
                    {
                      'id': 'm1',
                      'name': 'Luna Acoustic',
                      'email': 'luna@test.ph',
                      'location': 'Manila',
                      'genres': ['Acoustic'],
                      'bio': '',
                      'rate_min': '3000',
                      'available': true,
                      'demo_link': null,
                      'average_rating': 5,
                      'review_count': 1,
                      'created_at': '2026-01-01T00:00:00Z',
                    },
                  ],
                  'total': 1,
                  'limit': 50,
                  'offset': 0,
                },
              ),
            );
          } else {
            handler.resolve(Response(requestOptions: options, data: {}));
          }
        },
      ),
    );
    return dio;
  }
}

Future<_FakeDio> _pump(WidgetTester tester, String role) async {
  tester.view.physicalSize = const Size(1200, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = _FakeDio();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(fake.build()),
        authProvider.overrideWith(() => _RoleNotifier(role)),
      ],
      child: MaterialApp(
        theme: musikaTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(child: RecruitmentScreen()),
        ),
      ),
    ),
  );
  await tester.pump();
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  return fake;
}

void main() {
  testWidgets('recruiter sees fee summary, placement and fixed ₱175 fee', (
    tester,
  ) async {
    await _pump(tester, 'recruiter');

    expect(find.text('Recruitment placements'), findsOneWidget);
    expect(find.text('Recruitment success fees'), findsOneWidget);
    expect(
      find.textContaining('₱175 per verified successful musician placement'),
      findsOneWidget,
    );
    expect(find.text('Concert'), findsOneWidget);
    expect(find.textContaining('₱175'), findsWidgets);
    expect(find.widgetWithText(ElevatedButton, 'New placement'), findsOneWidget);
    expect(find.text('PENDING MUSICIAN'), findsOneWidget);
  });

  testWidgets('new placement dialog shows the fee before confirmation', (
    tester,
  ) async {
    await _pump(tester, 'recruiter');
    await tester.tap(find.widgetWithText(ElevatedButton, 'New placement'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('New recruitment placement'), findsOneWidget);
    expect(
      find.textContaining('Recruitment Success Fee: ₱175'),
      findsOneWidget,
    );
    expect(find.text('Create placement'), findsOneWidget);
  });

  testWidgets('musician can accept a pending placement', (tester) async {
    final fake = await _pump(tester, 'musician');

    expect(find.text('Recruitment offers'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Accept'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Decline'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Accept'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(fake.lastPost, '/recruitment/placements/p1/accept');
  });
}
