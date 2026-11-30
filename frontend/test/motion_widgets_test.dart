// The shared motion effects: reveal-on-mount, 3D hover tilt and hover scale.
//
// Each one is checked for its visible behaviour and for the reduce-motion
// contract: when the OS asks for less motion, the effect must be skipped
// entirely rather than played faster.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/widgets/musika_motion.dart';

Widget _host(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

/// True when neither the X nor the Y rotation is applied.
///
/// The matrix always carries a small perspective entry, so a plain
/// "is it the identity matrix" check would never pass.
bool _isLevel(Matrix4 m) =>
    m.storage[2].abs() < 0.0001 && m.storage[6].abs() < 0.0001;

void main() {
  group('RevealFade', () {
    testWidgets('fades its child in and settles fully opaque', (tester) async {
      await tester.pumpWidget(
        _host(
          const RevealFade(
            delay: Duration(milliseconds: 50),
            child: SizedBox(key: Key('content'), width: 120, height: 40),
          ),
        ),
      );

      double opacity() => tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(RevealFade),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

      // At the start of the run the content is still transparent.
      expect(opacity(), lessThan(0.1));

      // Halfway through it is part-way there, so the fade is real.
      await tester.pump(const Duration(milliseconds: 250));
      expect(opacity(), greaterThan(0.1));
      expect(opacity(), lessThan(1));

      await tester.pumpAndSettle();
      expect(opacity(), 1);
    });

    testWidgets('renders its child directly with reduced motion',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const RevealFade(
            child: SizedBox(key: Key('content'), width: 120, height: 40),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('content')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RevealFade),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(RevealFade),
          matching: find.byType(ImageFiltered),
        ),
        findsNothing,
      );
    });
  });

  group('TiltOnHover', () {
    testWidgets('tilts toward the pointer and levels out on exit',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const TiltOnHover(
            child: SizedBox(key: Key('art'), width: 200, height: 200),
          ),
        ),
      );

      Matrix4 matrix() => tester
          .widget<Transform>(
            find.descendant(
              of: find.byType(TiltOnHover),
              matching: find.byType(Transform),
            ),
          )
          .transform;

      expect(_isLevel(matrix()), isTrue);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      // Top-left of the artwork: both axes should tilt.
      await mouse.moveTo(
        tester.getTopLeft(find.byKey(const Key('art'))) + const Offset(4, 4),
      );
      await tester.pumpAndSettle();

      expect(_isLevel(matrix()), isFalse);

      await mouse.moveTo(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(_isLevel(matrix()), isTrue);
    });

    testWidgets('skips the tilt with reduced motion', (tester) async {
      await tester.pumpWidget(
        _host(
          const TiltOnHover(
            child: SizedBox(key: Key('art'), width: 200, height: 200),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('art')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TiltOnHover),
          matching: find.byType(MouseRegion),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(TiltOnHover),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
    });
  });

  group('HoverScale', () {
    testWidgets('grows on hover and returns to its resting size',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const HoverScale(
            child: SizedBox(key: Key('button'), width: 120, height: 44),
          ),
        ),
      );

      double scale() => tester
          .widget<ScaleTransition>(
            find.descendant(
              of: find.byType(HoverScale),
              matching: find.byType(ScaleTransition),
            ),
          )
          .scale
          .value;

      expect(scale(), 1);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(find.byKey(const Key('button'))));
      await tester.pumpAndSettle();
      expect(scale(), closeTo(hoverScaleAmount, 0.0001));

      await mouse.moveTo(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(scale(), 1);
    });

    testWidgets('skips the scale with reduced motion', (tester) async {
      await tester.pumpWidget(
        _host(
          const HoverScale(
            child: SizedBox(key: Key('button'), width: 120, height: 44),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('button')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HoverScale),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
    });
  });
}
