// Regressions for the reachability gaps found in the role audit: links that
// existed in the API but could not be clicked from the right screen.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';
import 'package:musika/core/widgets/filter_pill.dart';
import 'package:musika/features/applications/my_applications_screen.dart';
import 'package:musika/features/dashboard/dashboard_screen.dart';
import 'package:musika/features/gigs/gig_board_screen.dart';

class _As extends AuthNotifier {
  _As(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: role == 'musician' ? 'm1' : (role == 'client' ? 'c1' : 'r1'),
          role: role,
          name: 'Tester',
          email: 't@test.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

const _dashboard = {
  'role': 'recruiter',
  'user_id': 'r1',
  'invites_sent': 4,
  'invites_accepted': 1,
  'invites_declined': 1,
  'invites_pending': 2,
  'gigs_open': 1,
  'gigs_booked': 0,
  'gigs_completed': 0,
  'gigs_cancelled': 0,
  'gigs_total': 1,
  'applicants_awaiting_decision': 2,
  'reply_needed_count': 2,
  'reply_needed_from': 'Luna Acoustic',
  'reply_needed_context': null,
  'recent_activity': <dynamic>[],
  'profile': {
    'name': 'Star Label PH',
    'location': 'Quezon City',
    'photo_url': null,
    'role': 'recruiter',
    'genres': [],
    'available': true,
    'strength': 75,
    'missing': <String>[],
  },
};

Map<String, dynamic> _clientDashboard() => {
      ..._dashboard,
      'role': 'client',
      'user_id': 'c1',
      'applicants_awaiting_decision': 3,
      'reply_needed_count': 3,
      'reply_needed_from': 'Luna Acoustic',
      'reply_needed_context': 'Friday Acoustic Set',
    };

const _applications = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g1',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'gig_title': 'Friday Acoustic Set',
      'gig_status': 'completed',
      'message': 'I can play',
      'status': 'accepted',
      'created_at': '2026-11-08T00:00:00Z',
    },
  ],
  'total': 1,
  'limit': 50,
  'offset': 0,
};

Dio _dio({
  Map<String, dynamic>? lastRequest,
  Map<String, dynamic> dashboardData = _dashboard,
}) {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      lastRequest?['path'] = options.path;
      lastRequest?['query'] = options.queryParameters;
      if (options.path.contains('/dashboard')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: dashboardData));
      } else if (options.path.contains('/applications/mine')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
      } else if (options.path.contains('/gigs')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'items': <dynamic>[], 'total': 0, 'limit': 12, 'offset': 0},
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

  Future<GoRouter> pumpApp(
    WidgetTester tester,
    Widget screen, {
    required String role,
    Dio? dio,
    Size size = const Size(1280, 1100),
    List<String> extraRoutes = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        for (final path in {'/', '/dashboard', '/gigs/mine', ...extraRoutes})
          GoRoute(
            path: path,
            builder: (_, state) => AppShell(child: PageBody(child: screen)),
          ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio ?? _dio()),
          authProvider.overrideWith(() => _As(role)),
        ],
        child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    return router;
  }

  testWidgets('the narrow account menu still offers My gigs', (tester) async {
    await pumpApp(
      tester,
      const SizedBox(),
      role: 'client',
      size: const Size(800, 900),
    );
    await tester.tap(find.byTooltip('Account menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('My gigs'), findsOneWidget);
    // "Post gig" is both the header pill and the menu item at this width.
    expect(find.text('Post gig'), findsWidgets);
  });

  testWidgets('a musician footer does not offer the forbidden Post a gig link', (tester) async {
    await pumpApp(tester, const SizedBox(), role: 'musician');
    expect(find.text('Post a gig'), findsNothing);
    expect(find.text('My applications'), findsWidgets);
  });

  testWidgets('a recruiter dashboard focuses on recruitment, not gig posting', (
    tester,
  ) async {
    await pumpApp(tester, const DashboardScreen(), role: 'recruiter');
    expect(find.text('Recruitment requests'), findsOneWidget);
    expect(find.text('Pending placements'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Upload photo'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Edit profile'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Open recruitment'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Post a gig'), findsNothing);
    expect(find.text('Applicants awaiting decision'), findsNothing);
  });

  testWidgets('a completed application offers a direct Review action', (tester) async {
    await pumpApp(tester, const MyApplicationsScreen(), role: 'musician');
    expect(find.byKey(const Key('filter-completed')), findsOneWidget);
    expect(find.byKey(const Key('review-a1')), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'View gig'), findsOneWidget);
  });

  testWidgets('Open only really filters on the server', (tester) async {
    final last = <String, dynamic>{};
    await pumpApp(tester, const GigBoardScreen(), role: 'musician', dio: _dio(lastRequest: last));
    expect(find.byKey(const Key('open-only')), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-only')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(last['query']['status'], 'open');

    await tester.tap(find.byKey(const Key('open-only')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(last['query'].containsKey('status'), isFalse);
  });

  testWidgets('Open only is exclusive with All gigs', (tester) async {
    await pumpApp(tester, const GigBoardScreen(), role: 'musician');

    await tester.tap(find.byKey(const Key('open-only')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final all = tester.widget<FilterPill>(find.byKey(const Key('genre-all')));
    final open = tester.widget<FilterPill>(find.byKey(const Key('open-only')));
    expect(all.selected, isFalse);
    expect(open.selected, isTrue);
  });

  testWidgets('View applicants on the dashboard opens My gigs', (tester) async {
    final router = await pumpApp(
      tester,
      const DashboardScreen(),
      role: 'client',
      dio: _dio(dashboardData: _clientDashboard()),
    );
    final button = find.widgetWithText(ElevatedButton, 'View applicants');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(router.routerDelegate.currentConfiguration.uri.path, '/gigs/mine');
  });
}
