import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/features/admin/admin_colors.dart';
import 'package:musika/features/admin/admin_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AdminAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async =>
      AuthState(loading: false, ready: true);
}

Dio _fakeDio() {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.resolve(
          Response(
            requestOptions: options,
            data: {
              'attention': {
                'pending_payments': 0,
                'placement_disputes': 0,
                'suspended_users': 0,
                'stuck_gigs': 0,
                'overdue_payments': 0,
                'oldest_pending_payer': '',
                'oldest_pending_item': '',
                'oldest_pending_hours': 0,
              },
              'growth': {
                'users': 0,
                'musicians': 0,
                'clients': 0,
                'recruiters': 0,
                'open_gigs': 0,
                'monthly_bookings': 0,
                'verified_revenue': '0',
                'pending_revenue': '0',
                'new_users_week': 0,
                'new_gigs_week': 0,
              },
              'activity': <Map<String, dynamic>>[],
              'recent_activity': <Map<String, dynamic>>[],
            },
          ),
        );
      },
    ),
  );
  return dio;
}

Future<void> _pumpShell(
  WidgetTester tester, {
  Size size = const Size(1400, 1000),
  Widget child = const SizedBox(height: 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_AdminAuth.new),
        dioProvider.overrideWithValue(_fakeDio()),
      ],
      child: MaterialApp(
        home: AdminShell(location: '/admin', child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('probe $taps'),
      );
}

void main() {
  tearDown(() => AdminColors.light = false);

  testWidgets('toggle flips the admin palette and shows the clock',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpShell(tester);

    expect(AdminColors.light, isFalse);
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'\d{1,2}:\d{2} (AM|PM)')),
      findsOneWidget,
    );
    final fade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey<String>('admin-theme-fade')),
    );
    expect(fade.opacity.value, 0,
        reason: 'the theme veil must never cover the admin frame');

    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();

    expect(AdminColors.light, isTrue);
    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
    final settledFade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey<String>('admin-theme-fade')),
    );
    expect(settledFade.opacity.value, 0);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFFF4F6F2));
  });

  testWidgets('saved light preference is restored', (tester) async {
    SharedPreferences.setMockInitialValues({'admin.theme.dark': false});
    await _pumpShell(tester);

    expect(AdminColors.light, isTrue);
    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
  });

  testWidgets('theme switch keeps page state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpShell(tester, child: const _Probe());

    await tester.tap(find.text('probe 0'));
    await tester.pump();
    expect(find.text('probe 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();

    expect(AdminColors.light, isTrue);
    expect(find.text('probe 1'), findsOneWidget);
  });

  testWidgets('narrow header keeps the compact clock and toggle',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpShell(tester, size: const Size(380, 800));

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Switch to light mode'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'\d{1,2}:\d{2} (AM|PM)')),
      findsOneWidget,
    );
  });
}
