import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/widgets/musician_card.dart';
import 'package:musika/features/examples/musician_card_example.dart';

void main() {
  testWidgets('shows the name, subtitle and status pill', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              child: MusicianCard(
                name: 'Aria Santos',
                city: 'Cebu',
                category: 'Vocalist',
                statusLabel: 'NEW',
                animate: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Aria Santos'), findsOneWidget);
    expect(find.text('Cebu · Vocalist'), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.byType(RotationTransition), findsWidgets);
  });

  testWidgets('the example grid lays out without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: MusicianCardExampleScreen()));
    await tester.pump();

    expect(find.text('Aria Santos'), findsOneWidget);
    expect(find.text('DJ Kiko Beats'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('animate: true spins the disc', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              child: MusicianCard(
                name: 'DJ Kiko Beats',
                city: 'Cebu',
                category: 'EDM',
                variant: MusicianCardVariant.blue,
                animate: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });
}
