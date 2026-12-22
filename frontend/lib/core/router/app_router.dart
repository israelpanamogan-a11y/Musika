import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../theme/musika_theme.dart';
import '../widgets/app_shell.dart';
import '../../features/admin/admin_audit_screen.dart';
import '../../features/admin/admin_monetization_screen.dart';
import '../../features/admin/admin_overview_screen.dart';
import '../../features/admin/admin_payments_screen.dart';
import '../../features/admin/admin_recruitment_screen.dart';
import '../../features/admin/admin_shell.dart';
import '../../features/admin/admin_user_detail_screen.dart';
import '../../features/admin/admin_users_screen.dart';
import '../../features/applications/my_applications_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/bulk_search/bulk_search_home_screen.dart';
import '../../features/bulk_search/bulk_search_session_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/examples/musician_card_example.dart';
import '../../features/gigs/gig_board_screen.dart';
import '../../features/gigs/gig_detail_screen.dart';
import '../../features/gigs/gig_form_screen.dart';
import '../../features/gigs/my_gigs_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/invites/invites_screen.dart';
import '../../features/musicians/musicians_screen.dart';
import '../../features/musicians/musician_detail_screen.dart';
import '../../features/pricing/pricing_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/recruitment/recruitment_screen.dart';
import '../../features/reviews/review_screen.dart';
import '../../features/songs/songs_screen.dart';

/// The screen transition used by every route.
///
/// A connected crossfade: the incoming screen fades in over the current one
/// while moving a very short distance (1.5% of the width). There is no scale,
/// so it does not read as a new tab or card appearing. The outgoing screen is
/// left fully opaque underneath, which keeps the dark canvas continuous and
/// avoids a flash between pages.
///
/// The page is wrapped in a [CustomTransitionPage] rather than left to the
/// platform default, so the web build behaves the same on Windows, macOS,
/// Linux, Android and iOS browsers.
Page<void> musikaTransitionPage(LocalKey key, Widget child) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Honour the OS "reduce motion" setting: no movement, no fade.
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;

      final incoming = CurvedAnimation(
        parent: animation,
        curve: Curves.easeInOutCubic,
        reverseCurve: Curves.easeInOutCubic,
      );

      return FadeTransition(
        opacity: incoming,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.015, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: child,
        ),
      );
    },
  );
}

bool _requiresAuth(String loc) =>
    loc.startsWith('/dashboard') ||
    loc.startsWith('/recruitment') ||
    loc.startsWith('/applications/mine') ||
    loc.startsWith('/profile/me') ||
    loc.startsWith('/invites/mine') ||
    loc.startsWith('/gigs/mine') ||
    loc.startsWith('/gigs/new') ||
    loc.startsWith('/bulk-search') ||
    loc.contains('/edit') ||
    // Only the venue and the booked musician may post a review; the server
    // checks that, but the form itself should not be open to anonymous users.
    loc.contains('/review');

bool _requiresMusician(String loc) => loc.startsWith('/applications/mine');

bool _requiresPoster(String loc) =>
    loc.startsWith('/gigs/new') || loc.startsWith('/gigs/mine') || loc.contains('/edit');

bool _requiresMusicianOrRecruiter(String loc) => loc.startsWith('/invites/mine');

bool _requiresAdmin(String loc) => loc.startsWith('/admin');

bool _requiresRecruiter(String loc) => loc.startsWith('/bulk-search');

/// A fixed screen route whose body (and footer) plays the shared transition.
GoRoute _screenRoute(String path, Widget screen) => GoRoute(
      path: path,
      pageBuilder: (_, state) =>
          musikaTransitionPage(state.pageKey, PageBody(child: screen)),
    );

/// Admin pages live inside [AdminShell], which owns scrolling and chrome.
GoRoute _adminRoute(String path, Widget screen) => GoRoute(
      path: path,
      pageBuilder: (_, state) => musikaTransitionPage(
        state.pageKey,
        Material(color: Colors.transparent, child: screen),
      ),
    );

/// The application router, as a provider so it can be built from a
/// ProviderContainer (which is how the access tests drive it).
final routerProvider = Provider<GoRouter>((ref) => appRouter(ref));

/// Root router. Stays logged in across a browser refresh (session restored from
/// token storage), redirects to login when logged out, and to the dashboard
/// after login.
GoRouter appRouter(Ref ref) {
  return GoRouter(
    // On the web the initial location comes from the browser's pathname
    // (see usePathUrlStrategy in main.dart), so a link to /gigs opens the
    // gig board rather than the home page.
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final authAsync = ref.read(authProvider);
      // While the session is still restoring, stay put on public routes.
      if (!authAsync.hasValue) return null;
      final auth = authAsync.requireValue;
      if (!auth.ready) return null;
      final loc = state.uri.toString();
      final user = auth.user;
      final role = user?.role;
      final isLogin = loc == '/login' || loc == '/signup';

      if (isLogin && user != null) {
        return role == 'admin' ? '/admin' : '/dashboard';
      }
      if (_requiresAuth(loc) && user == null) return '/login';
      if (_requiresAdmin(loc) && role != 'admin') {
        return user == null ? '/login' : '/dashboard';
      }
      if (role == 'admin' && loc.startsWith('/dashboard')) {
        return '/admin';
      }
      if (_requiresMusician(loc) && user != null && role != 'musician') return '/dashboard';
      if (_requiresRecruiter(loc) && role != 'recruiter') {
        return user == null ? '/login' : '/dashboard';
      }
      if (_requiresPoster(loc) && user != null && role != 'client') return '/dashboard';
      if (_requiresMusicianOrRecruiter(loc) && user != null && role != 'musician' && role != 'recruiter') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          Material(color: MusikaColors.bg, child: const LoginScreen()),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.uri.path, child: child),
        routes: [
          _adminRoute('/admin', const AdminOverviewScreen()),
          GoRoute(
            path: '/admin/payments',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              Material(
                color: Colors.transparent,
                child: AdminPaymentsScreen(
                  initialQuery: state.uri.queryParameters['q'],
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/admin/users',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              Material(
                color: Colors.transparent,
                child: AdminUsersScreen(
                  initialQuery: state.uri.queryParameters['q'],
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/admin/users/:id',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              Material(
                color: Colors.transparent,
                child: AdminUserDetailScreen(
                  userId: state.pathParameters['id']!,
                ),
              ),
            ),
          ),
          _adminRoute('/admin/monetization', const AdminMonetizationScreen()),
          _adminRoute('/admin/recruitment', const AdminRecruitmentScreen()),
          _adminRoute('/admin/audit', const AdminAuditScreen()),
        ],
      ),
      ShellRoute(
        // Built once, so the header never re-enters the transition. The
        // child is the routed body, which is what animates.
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          _screenRoute('/', const HomeScreen()),
      _screenRoute('/signup', const SignupScreen()),
      _screenRoute('/forgot-password', const ForgotPasswordScreen()),
      GoRoute(
            path: '/reset-password',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: ResetPasswordScreen(
                  token: state.uri.queryParameters['token'],
                ),
              ),
            ),
          ),
          _screenRoute('/dashboard', const DashboardScreen()),
          _screenRoute('/recruitment', const RecruitmentScreen()),
          _screenRoute('/gigs', const GigBoardScreen()),
          _screenRoute('/gigs/new', const GigFormScreen()),
          _screenRoute('/gigs/mine', const MyGigsScreen()),
          _screenRoute('/bulk-search', const BulkSearchHomeScreen()),
          GoRoute(
            path: '/bulk-search/sessions/:id',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: BulkSearchSessionScreen(
                  sessionId: state.pathParameters['id']!,
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/gigs/:id',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: GigDetailScreen(gigId: state.pathParameters['id']!),
              ),
            ),
          ),
          GoRoute(
            path: '/gigs/:id/edit',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: GigFormScreen(gigId: state.pathParameters['id']),
              ),
            ),
          ),
          _screenRoute('/musicians', const MusiciansScreen()),
          _screenRoute('/songs', const SongsScreen()),
          _screenRoute('/pricing', const PricingScreen()),
          _screenRoute(
            '/examples/musician-card',
            const MusicianCardExampleScreen(),
          ),
          GoRoute(
            path: '/musicians/:id',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: MusicianDetailScreen(
                  musicianId: state.pathParameters['id']!,
                ),
              ),
            ),
          ),
          _screenRoute('/profile/me', const ProfileScreen()),
          _screenRoute('/applications/mine', const MyApplicationsScreen()),
          _screenRoute('/invites/mine', const InvitesScreen()),
          GoRoute(
            path: '/gigs/:id/review',
            pageBuilder: (_, state) => musikaTransitionPage(
              state.pageKey,
              PageBody(
                child: ReviewScreen(gigId: state.pathParameters['id']!),
              ),
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => AppShell(
      location: state.uri.path,
      child: PageBody(
        child: Scaffold(
          body: Center(child: Text('Not found: ${state.uri}')),
        ),
      ),
    ),
  );
}

class _AuthListenable extends ChangeNotifier {
  final Ref ref;
  _AuthListenable(this.ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}

