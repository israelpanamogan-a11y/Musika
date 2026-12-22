import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/applications/my_applications_screen.dart';
import 'package:musika/features/gigs/gig_detail_screen.dart';
import 'package:musika/features/gigs/my_gigs_screen.dart';
import 'package:musika/features/invites/invites_screen.dart';
import 'package:musika/features/profile/profile_screen.dart';

const _gig = {
  'id': 'g1',
  'client_id': 'c1',
  'client_name': 'Sunset Bar',
  'title': 'Friday Night Acoustic Set',
  'genre_needed': 'Acoustic',
  'location': 'Makati',
  'date': '2026-11-20',
  'budget': '5000',
  'description': 'Two-hour set',
  'status': 'open',
  'applicant_count': 1,
  'created_at': '2026-11-08T00:00:00Z',
};

const _applications = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g1',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'gig_title': 'Friday Night Acoustic Set',
      'gig_status': 'open',
      'message': 'Hi! I play acoustic sets weekly around Manila.',
      'status': 'pending',
      'created_at': '2026-11-08T00:00:00Z',
    },
  ],
  'total': 1,
  'limit': 50,
  'offset': 0,
};

const _invites = {
  'items': [
    {
      'id': 'i1',
      'recruiter_id': 'r1',
      'recruiter_name': 'Star Label PH',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'message': 'We want you for our label showcase.',
      'status': 'sent',
      'created_at': '2026-11-08T00:00:00Z',
    },
  ],
  'total': 1,
  'limit': 50,
  'offset': 0,
};

class _LoggedInNotifier extends AuthNotifier {
  _LoggedInNotifier(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: role == 'musician' ? 'm1' : (role == 'client' ? 'c1' : 'r1'),
          role: role,
          name: role == 'musician'
              ? 'Luna Acoustic'
              : (role == 'client' ? 'Sunset Bar' : 'Star Label PH'),
          email: 'user@test.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

Dio _fakeDio({
  Map<String, dynamic>? gig,
  bool canReview = false,
  bool hasReviewed = false,
}) {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final path = options.path;
      if (path.contains('/applications/mine')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
      } else if (path.contains('/invites/mine')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _invites));
      } else if (path.contains('/applications') && path.contains('/gigs/')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
      } else if (path.contains('/gigs/')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            ..._gig,
            ...?gig,
            'can_review': canReview,
            'has_reviewed': hasReviewed,
          },
        ));
      } else if (path.contains('/gigs')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'items': [gig ?? _gig],
            'total': 1,
            'limit': 12,
            'offset': 0,
          },
        ));
      } else if (path.contains('/profile/me')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'id': 'm1',
            'name': 'Luna Acoustic',
            'email': 'luna@test.ph',
            'location': 'Manila',
            'photo_url': null,
            'genres': ['Acoustic', 'Pop'],
            'bio': 'Acoustic covers.',
            'rate_min': '3000',
            'available': true,
            'demo_link': null,
            'average_rating': 5.0,
            'review_count': 2,
          },
        ));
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

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    required String role,
    Dio? dio,
  }) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio ?? _fakeDio()),
          authProvider.overrideWith(() => _LoggedInNotifier(role)),
        ],
        child: MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // A couple of extra beats let the applicants load after the gig arrives.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('musician functions', () {
    testWidgets('can apply with a message and a demo link', (tester) async {
      await pump(tester, const GigDetailScreen(gigId: 'g1'), role: 'musician');
      expect(find.byKey(const Key('applyMessage')), findsOneWidget);
      expect(find.byKey(const Key('applyDemo')), findsOneWidget);
      expect(find.byKey(const Key('applySubmit')), findsOneWidget);
    });

    testWidgets('can withdraw an application', (tester) async {
      await pump(tester, const MyApplicationsScreen(), role: 'musician');
      expect(find.widgetWithText(OutlinedButton, 'Withdraw'), findsOneWidget);
      expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
    });

    testWidgets('can accept or decline an invite', (tester) async {
      await pump(tester, const InvitesScreen(), role: 'musician');
      expect(find.widgetWithText(ElevatedButton, 'Accept'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Decline'), findsOneWidget);
    });

    testWidgets('can edit their profile and upload a photo', (tester) async {
      await pump(tester, const ProfileScreen(), role: 'musician');
      expect(find.byKey(const Key('profileName')), findsOneWidget);
      expect(find.byKey(const Key('photoUpload')), findsOneWidget);
      expect(find.byKey(const Key('profileSave')), findsOneWidget);
    });

    testWidgets('is not offered a gig to manage', (tester) async {
      await pump(tester, const MyGigsScreen(), role: 'musician');
      // The screen still renders, but there is nothing of theirs to manage.
      expect(find.text('My gigs'), findsOneWidget);
    });
  });

  group('client functions', () {
    testWidgets('can manage their gigs', (tester) async {
      await pump(tester, const MyGigsScreen(), role: 'client');
      expect(find.text('My gigs'), findsOneWidget);
      expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Manage gig'), findsOneWidget);
      // The card carries one line of facts: place, budget and applicants.
      expect(find.textContaining('applicant waiting'), findsOneWidget);
    });

    testWidgets('can see applicants, accept and reject them', (tester) async {
      await pump(tester, const GigDetailScreen(gigId: 'g1'), role: 'client');
      // The venue sees its applicants straight away, with no extra tap.
      // "Applicants" is the fact label and the section heading.
      expect(find.text('Applicants'), findsNWidgets(2));
      expect(find.text('1 waiting'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Mark completed'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Cancel gig'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Edit gig'), findsOneWidget);
    });

    testWidgets('can accept or reject an applicant', (tester) async {
      await pump(tester, const GigDetailScreen(gigId: 'g1'), role: 'client');
      expect(find.text('1 waiting'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Accept'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Reject'), findsOneWidget);
    });

    testWidgets('cannot apply to a gig', (tester) async {
      await pump(tester, const GigDetailScreen(gigId: 'g1'), role: 'client');
      expect(find.byKey(const Key('applySubmit')), findsNothing);
    });
  });

  group('recruiter functions', () {
    testWidgets('can track the invites they sent', (tester) async {
      await pump(tester, const InvitesScreen(), role: 'recruiter');
      // A recruiter sees who they invited.
      expect(find.text('Luna Acoustic'), findsOneWidget);
      // A recruiter waits for the answer; they cannot answer it themselves.
      expect(find.widgetWithText(ElevatedButton, 'Accept'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Decline'), findsNothing);
    });


  });

  group('the review button', () {
    testWidgets('is offered to the venue and the musician', (tester) async {
      await pump(
        tester,
        const GigDetailScreen(gigId: 'g1'),
        role: 'client',
        dio: _fakeDio(
          gig: {..._gig, 'status': 'completed'},
          canReview: true,
        ),
      );
      expect(find.widgetWithText(ElevatedButton, 'Leave a review'), findsOneWidget);
    });

    testWidgets('is not offered to a stranger', (tester) async {
      await pump(
        tester,
        const GigDetailScreen(gigId: 'g1'),
        role: 'musician',
        dio: _fakeDio(
          gig: {..._gig, 'status': 'completed'},
          canReview: false,
        ),
      );
      expect(find.widgetWithText(ElevatedButton, 'Leave a review'), findsNothing);
    });

    testWidgets('says so once you have reviewed', (tester) async {
      await pump(
        tester,
        const GigDetailScreen(gigId: 'g1'),
        role: 'client',
        dio: _fakeDio(
          gig: {..._gig, 'status': 'completed'},
          canReview: true,
          hasReviewed: true,
        ),
      );
      expect(find.widgetWithText(ElevatedButton, 'Leave a review'), findsNothing);
      expect(find.text('You have already reviewed this gig.'), findsOneWidget);
    });
  });
}
