import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/dashboard/dashboard_screen.dart';

const _musician = {
  'role': 'musician',
  'user_id': 'm1',
  'applications_pending': 1,
  'applications_accepted': 2,
  'applications_rejected': 0,
  'upcoming_booked_gigs': 0,
  'average_rating': 5.0,
  'review_count': 2,
  'profile': {
    'name': 'Luna Acoustic',
    'location': 'Manila',
    'photo_url': null,
    'role': 'musician',
    'genres': ['Acoustic', 'Pop'],
    'available': true,
    'strength': 60,
    'missing': ['a photo', 'a bio'],
  },
  'reply_needed_count': 1,
  'reply_needed_from': 'Star Label PH',
  'reply_needed_context': null,
  'recent_activity': [
    {'type': 'application', 'id': 'a1', 'status': 'accepted', 'title': 'AUDIT loop gig'},
    {'type': 'invite', 'id': 'i1', 'status': 'sent', 'title': 'Star Label PH'},
  ],
};

const _client = {
  'role': 'client',
  'user_id': 'c1',
  'gigs_open': 2,
  'gigs_booked': 1,
  'gigs_completed': 3,
  'gigs_cancelled': 0,
  'gigs_total': 6,
  'applicants_awaiting_decision': 2,
  'profile': {
    'name': 'Sunset Bar',
    'location': 'Makati',
    'photo_url': null,
    'role': 'client',
    'genres': [],
    'available': true,
    'strength': 50,
    'missing': ['a photo'],
  },
  'reply_needed_count': 2,
  'reply_needed_from': 'Aria Santos',
  'reply_needed_context': 'Friday Night Acoustic Set',
  'venue_membership': {
    'status': 'active',
    'plan': 'founding_pass',
    'active': true,
    'started_at': '2026-12-06T08:39:03.047197Z',
    'expires_at': '2027-01-05T08:39:03.047197Z',
    'days_left': 30,
    'renewal_count': 0,
    'price': '299',
    'duration_days': 30,
    'postings_used': 3,
    'monthly_posting_limit': null,
    'postings_remaining': null,
    'unlimited_postings': true,
    'free_postings_reset_at': null,
    'booking_fee_enabled': false,
    'booking_fee_rate': '0',
    'simulated': true,
  },
  'recent_activity': [
    {'type': 'gig', 'id': 'g1', 'status': 'open', 'title': 'Friday Night Acoustic Set'},
  ],
};

final _freeClient = {
  ..._client,
  'venue_membership': {
    'status': 'none',
    'plan': 'free',
    'active': false,
    'started_at': null,
    'expires_at': null,
    'days_left': 0,
    'renewal_count': 0,
    'price': '299',
    'duration_days': 30,
    'postings_used': 1,
    'monthly_posting_limit': 2,
    'postings_remaining': 1,
    'unlimited_postings': false,
    'free_postings_reset_at': '2027-01-01T00:00:00+08:00',
    'booking_fee_enabled': false,
    'booking_fee_rate': '0',
    'simulated': true,
  },
};

class _LoggedInNotifier extends AuthNotifier {
  _LoggedInNotifier(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'm1',
          role: role,
          name: role == 'client' ? 'Sunset Bar' : 'Luna Acoustic',
          email: 'luna@test.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

Dio _fakeDio(Map<String, dynamic> data) {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      if (options.path.contains('/dashboard')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: data));
      } else {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: {}));
      }
    },
  ));
  return dio;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  Future<void> pumpDashboard(
    WidgetTester tester, {
    required Map<String, dynamic> data,
    required String role,
  }) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(_fakeDio(data)),
          authProvider.overrideWith(() => _LoggedInNotifier(role)),
        ],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('greets the user and shows their profile card', (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');

    expect(find.text('Hello, Luna Acoustic'), findsOneWidget);
    expect(find.text('Musician · Manila · Acoustic, Pop'), findsOneWidget);
    expect(find.text('Profile strength'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Available for gigs'), findsOneWidget);
  });

  testWidgets('says what is missing from the profile', (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');
    expect(
      find.text('Add a photo and a bio so venues recognise you.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the stat cards for the role', (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');

    expect(find.text('At a glance'), findsOneWidget);
    expect(find.text('Pending applications'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    // The status pill is uppercase in the design.
    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Upcoming booked gigs'), findsOneWidget);
    expect(find.text('Average rating'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
  });

  testWidgets('asks for a reply and names who is waiting', (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');

    expect(find.text('NEEDS YOUR REPLY'), findsOneWidget);
    expect(find.text('1 invite is waiting'), findsOneWidget);
    expect(
      find.text('Star Label PH sent you an invite. Respond soon so the slot stays open.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'View invite'), findsOneWidget);
  });

  testWidgets('a client is told an applicant is waiting', (tester) async {
    await pumpDashboard(tester, data: _client, role: 'client');

    expect(find.text('2 applicants are waiting'), findsOneWidget);
    expect(
      find.text('Aria Santos applied for Friday Night Acoustic Set. Review the applicants and pick one.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'View applicants'), findsOneWidget);
  });

  testWidgets('recent activity shows the title, the type and the status',
      (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');

    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('AUDIT loop gig'), findsOneWidget);
    expect(find.text('Application'), findsOneWidget);
    expect(find.text('Invite from Star Label PH'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('SENT'), findsOneWidget);
  });

  testWidgets('an activity row shows initials from the first two words',
      (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');
    // "AUDIT loop gig" -> AL, "Star Label PH" -> SL
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('SL'), findsOneWidget);
  });

  testWidgets('the profile card offers the photo and profile actions',
      (tester) async {
    await pumpDashboard(tester, data: _musician, role: 'musician');

    expect(find.widgetWithText(ElevatedButton, 'Upload photo'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Edit profile'), findsOneWidget);
  });

  testWidgets('a client edits its venue profile and can post a gig',
      (tester) async {
    await pumpDashboard(tester, data: _client, role: 'client');

    expect(find.widgetWithText(ElevatedButton, 'Upload photo'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Edit profile'), findsOneWidget);
    // The main action at the foot of the page is posting a gig.
    expect(find.widgetWithText(ElevatedButton, 'Post a gig'), findsOneWidget);
  });

  testWidgets('an active pass shows unlimited posting and the Phase 1 fee state',
      (tester) async {
    await pumpDashboard(tester, data: _client, role: 'client');

    expect(find.text('Founding Venue Pass'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(
      find.textContaining('Unlimited standard postings'),
      findsOneWidget,
    );
    expect(
      find.textContaining('No booking fee in the current phase'),
      findsOneWidget,
    );
  });

  testWidgets('a free venue shows the monthly posting usage and upgrade',
      (tester) async {
    await pumpDashboard(tester, data: _freeClient, role: 'client');

    expect(find.text('Free Venue Account'), findsOneWidget);
    expect(
      find.textContaining('1 of 2 standard gig postings used this month'),
      findsOneWidget,
    );
    expect(
      find.textContaining('No booking fee in the current phase'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Request 30-day pass'),
      findsOneWidget,
    );
  });
}
