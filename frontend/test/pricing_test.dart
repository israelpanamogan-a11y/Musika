import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/api/monetization.dart';
import 'package:musika/core/config/pricing_config.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/pricing/pricing_screen.dart';

void main() {
  group('bookingFee', () {
    test('Phase 1 has no booking fee', () {
      expect(bookingFee(0), 0);
      expect(bookingFee(5000), 0);
      expect(venueTotal(5000), 5000);
    });

    test('Phase 3 preview uses 3% with no old min/max clamp', () {
      expect(bookingFee(0, percent: 3), 0);
      expect(bookingFee(2000, percent: 3), 60);
      expect(bookingFee(5000, percent: 3), 150);
      expect(bookingFee(10000, percent: 3), 300);
      expect(bookingFee(50000, percent: 3), 1500);
    });

    test('the fee is added on top of the musician fee', () {
      expect(venueTotal(5000, percent: 3), 5150);
    });
  });

  Future<void> pumpPricing(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 4200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          monetizationProvider.overrideWith(
            (ref) async => MonetizationStatus.defaults(),
          ),
        ],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: PricingScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('pricing page shows the phased roadmap and academic notice', (
    tester,
  ) async {
    await pumpPricing(tester);

    expect(
      find.text('Free to grow. Paid features arrive in phases.'),
      findsOneWidget,
    );
    expect(find.text('Free Venue Account'), findsWidgets);
    expect(find.text('Founding Venue Pass'), findsWidgets);
    expect(find.text('₱299'), findsWidgets);
    expect(find.text('₱199'), findsWidgets);
    expect(find.text('₱499'), findsWidgets);
    expect(find.text('₱99'), findsWidgets);
    expect(find.text('₱999'), findsWidgets);
    expect(find.text('₱799'), findsWidgets);
    expect(find.text('FAIR FOR BOTH SIDES'), findsOneWidget);
    expect(find.textContaining('₱5,000 + ₱150'), findsWidgets);
    expect(find.text('ACTIVE'), findsWidgets);
    expect(find.text('PLANNED'), findsWidgets);
    expect(
      find.text('Academic prototype. No payments are processed; prices and phases are proposed.'),
      findsWidgets,
    );
  });

  testWidgets('calculator shows no fee now and previews the 3% Phase 3 rate', (
    tester,
  ) async {
    await pumpPricing(tester);

    final field = find.byKey(const Key('pricingBudget'));
    await tester.enterText(field, '5000');
    await tester.pump();

    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱0',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingVenueTotal'))).data,
      '₱5,000',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingMusicianReceives'))).data,
      '₱5,000',
    );

    await tester.tap(find.byKey(const Key('pricingTierPhase3')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱150',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingVenueTotal'))).data,
      '₱5,150',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingMusicianReceives'))).data,
      '₱5,000',
    );

    await tester.enterText(field, '8000');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱240',
    );

    await tester.enterText(field, '10000');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱300',
    );

    await tester.enterText(field, '0');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('pricingFee'))).data,
      '₱0',
    );
  });

  testWidgets('calculator rejects an unreasonable budget', (tester) async {
    await pumpPricing(tester);

    await tester.enterText(
      find.byKey(const Key('pricingBudget')),
      '2000000',
    );
    await tester.pump();

    expect(find.text('Enter a number from ₱0 to ₱1,000,000.'), findsOneWidget);
  });

  testWidgets('pricing page fits a phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 3800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          monetizationProvider.overrideWith(
            (ref) async => MonetizationStatus.defaults(),
          ),
        ],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: PricingScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('₱199'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
