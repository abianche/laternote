import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/thread_of_time.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the thread grows with the wait, between two limits', () {
    expect(ThreadLength.min, greaterThanOrEqualTo(64));
    for (final days in [0, 1, 7]) {
      expect(ThreadLength.of(days), ThreadLength.min, reason: '$days');
    }
    final month = ThreadLength.of(30);
    final half = ThreadLength.of(183);
    expect(month, greaterThan(ThreadLength.min));
    expect(half, greaterThan(month));
    expect(half, lessThan(ThreadLength.max));
    for (final days in [366, 367, 36500]) {
      expect(ThreadLength.of(days), ThreadLength.max, reason: '$days');
    }
  });

  test('only a wait over a year, also a leap one, is a coil', () {
    expect(ThreadLength.coils(7), isFalse);
    expect(ThreadLength.coils(366), isFalse);
    expect(ThreadLength.coils(367), isTrue);
  });

  /// Paints [widget], [width] wide, and returns the whole thread, the first
  /// thing drawn, with its width, the widget's height and how many paths were
  /// drawn.
  Future<({PathMetric thread, double thick, double height, int paths})> draw(
    WidgetTester tester,
    double width,
    Widget widget,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(children: [widget]),
        ),
      ),
    );
    final drawn = find.byWidget(widget);
    final canvas = TestRecordingCanvas();
    tester
        .widget<CustomPaint>(
          find.descendant(of: drawn, matching: find.byType(CustomPaint)).first,
        )
        .painter!
        .paint(canvas, tester.getSize(drawn));
    final paths = [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawPath)
          call.invocation.positionalArguments,
    ];
    return (
      // One line, with no gaps.
      thread: (paths.first[0] as Path).computeMetrics().single,
      thick: (paths.first[1] as Paint).strokeWidth,
      height: tester.getSize(drawn).height,
      paths: paths.length,
    );
  }

  Widget needle(int days) => ThreadStart('today', days: days);
  Widget hung(ThreadSpot spot, ThreadSpot next, int days) => HungOnThread(
    spot: spot,
    next: (days: days, spot: next),
    child: SizedBox(
      width: double.infinity,
      height: HungLetter.widthAt(spot) * Envelope.body + 7,
    ),
  );

  /// Every place on the thread the app has.
  Map<String, Widget Function(int days)> places() => {
    'needle': needle,
    'large to left': (d) => hung(ThreadSpot.middle, ThreadSpot.left, d),
    'left to right': (d) => hung(ThreadSpot.left, ThreadSpot.right, d),
    'right to left': (d) => hung(ThreadSpot.right, ThreadSpot.left, d),
  };

  testWidgets('is slim, so the letters stand out', (tester) async {
    for (final MapEntry(key: place, value: build) in places().entries) {
      final (:thick, thread: _, height: _, paths: _) = await draw(
        tester,
        390,
        build(30),
      );
      expect(thick, inInclusiveRange(3, 5), reason: place);
    }
  });

  for (final width in [320.0, 430.0]) {
    for (final days in [0, 7, 30, 90, 366, 367]) {
      testWidgets('bends gently, $days days, $width wide', (tester) async {
        for (final MapEntry(key: place, value: build) in places().entries) {
          final (:thread, :height, thick: _, paths: _) = await draw(
            tester,
            width,
            build(days),
          );
          const step = 2.0;
          var radius = double.infinity;
          var last = thread.getTangentForOffset(0)!;
          for (var d = step; d <= thread.length; d += step) {
            final tangent = thread.getTangentForOffset(d)!;
            final (a, b) = (last.vector, tangent.vector);
            final turn = atan2(
              a.dx * b.dy - a.dy * b.dx,
              a.dx * b.dx + a.dy * b.dy,
            ).abs();
            if (turn > 0) radius = min(radius, step / turn);
            expect(tangent.position.dx, inInclusiveRange(4, width - 4));
            last = tangent;
          }
          // Less what measuring in steps loses.
          expect(radius, greaterThan(19.5), reason: place);
          // Straight down, to behind the envelope below.
          expect(last.position.dy, greaterThan(height), reason: place);
          expect(last.vector.dy, closeTo(1, 0.01), reason: place);
        }
      });
    }

    testWidgets('a coil passes over itself, $width wide', (tester) async {
      for (final MapEntry(key: place, value: build) in places().entries) {
        final year = await draw(tester, width, build(366));
        final coil = await draw(tester, width, build(367));
        expect(coil.height, year.height, reason: place);
        expect(
          coil.thread.length,
          greaterThan(year.thread.length + 100),
          reason: place,
        );
        // Drawn whole, then again over itself.
        expect(
          coil.paths,
          greaterThan(coil.thread.length / 9 * 2),
          reason: place,
        );
        // The needle itself is a few paths more.
        expect(year.paths, lessThan(year.thread.length / 9 + 8), reason: place);

        final points = [
          for (var d = 0.0; d < coil.thread.length; d++)
            coil.thread.getTangentForOffset(d)!.position,
        ];
        var crosses = false;
        for (var i = 0; i < points.length; i++) {
          for (var j = i + 40; j < points.length; j++) {
            crosses |= (points[i] - points[j]).distance < 1;
          }
        }
        expect(crosses, isTrue, reason: place);
      }
    });
  }
}
