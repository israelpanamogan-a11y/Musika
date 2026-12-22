import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/widgets/splash_screen.dart';

void main() {
  testWidgets('the intro shows first and then fades away', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashOverlay(
          duration: Duration(milliseconds: 120),
          child: Text('APP'),
        ),
      ),
    );

    expect(find.text('Find your mix.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();

    expect(find.text('Find your mix.'), findsNothing);
    expect(find.text('APP'), findsOneWidget);
  });
}
