// Per-role access control: which screens each role can reach.
//
// The router redirects a role that opens a page it may not use, back to the
// dashboard. This test asserts that for every role and every protected route,
// so "is it functional for each user" is answered at the navigation level too.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/api/token_storage.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/router/app_router.dart';

class _As extends AuthNotifier {
  _As(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(id: 'u1', role: role, name: 'Tester', email: 't@test.ph', location: 'Manila'),
        loading: false,
        ready: true,
      );
}

class _Out extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(user: null, loading: false, ready: true);
}

class _Store extends TokenStorage {
  @override
  Future<String?> readAccess() async => 'token';
  @override
  Future<String?> readRefresh() async => 'token';
}

/// Route -> who is allowed to open it.
const _musicianOnly = {'/applications/mine'};
const _posterOnly = {'/gigs/new', '/gigs/mine'};
const _musicianOrRecruiter = {'/invites/mine'};
const _protected = {
  '/dashboard',
  '/profile/me',
  '/applications/mine',
  '/invites/mine',
  '/gigs/new',
  '/gigs/mine',
  // Both the venue and the booked musician may review, but nobody who is
  // signed out may open the form.
  '/gigs/g1/review',
};

bool allowed(String role, String route) {
  if (_musicianOnly.contains(route)) return role == 'musician';
  if (_posterOnly.contains(route)) return role == 'client';
  if (_musicianOrRecruiter.contains(route)) return role == 'musician' || role == 'recruiter';
  return true; // /dashboard and everything public
}

/// Open a route as a given role and return where the app actually landed.
Future<String> openRoute(WidgetTester tester, String route, {required String role}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => role == 'guest' ? _Out() : _As(role)),
      tokenStorageProvider.overrideWithValue(_Store()),
    ],
  );
  addTearDown(container.dispose);

  final router = container.read(routerProvider);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
    ),
  );
  await tester.pump();
  router.go(route);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return router.routerDelegate.currentConfiguration.uri.path;
}

void main() {
  // Load the real bundled font so layout measurements match the shipped app.
  // Without it, flutter_test substitutes a wider placeholder font and the
  // footer overflows at ordinary widths.
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final role in ['musician', 'client', 'recruiter', 'guest']) {
    for (final route in _protected) {
      testWidgets('$role opening $route lands where it should', (tester) async {
        final location = await openRoute(tester, route, role: role);

        if (role == 'guest') {
          // Anyone not signed in is sent to the login page.
          expect(location, '/login', reason: 'signed-out visitors must land on /login');
        } else if (allowed(role, route)) {
          expect(location, route, reason: '$role is allowed to open $route');
        } else {
          expect(location, '/dashboard', reason: '$role must be redirected away from $route');
        }
      });
    }
  }

  testWidgets('a signed-in musician reaches the musician pages', (tester) async {
    for (final route in ['/profile/me', '/applications/mine', '/invites/mine', '/dashboard']) {
      final location = await openRoute(tester, route, role: 'musician');
      expect(location, route);
    }
  });

  testWidgets('a client reaches the client pages', (tester) async {
    for (final route in ['/gigs/new', '/gigs/mine', '/profile/me', '/dashboard', '/gigs', '/musicians']) {
      final location = await openRoute(tester, route, role: 'client');
      expect(location, route);
    }
  });

  testWidgets('a recruiter reaches the recruiter pages', (tester) async {
    for (final route in ['/invites/mine', '/profile/me', '/dashboard', '/musicians']) {
      final location = await openRoute(tester, route, role: 'recruiter');
      expect(location, route);
    }
  });

  testWidgets('a recruiter cannot open standard gig posting or management', (
    tester,
  ) async {
    for (final route in ['/gigs/new', '/gigs/mine']) {
      final location = await openRoute(tester, route, role: 'recruiter');
      expect(location, '/dashboard');
    }
  });
}
