import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/thread_of_time.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the thread grows with the wait, between two limits', () {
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

  testWidgets('a coil draws more thread in the same height', (tester) async {
    Future<(double, int)> hang(int days) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topCenter,
            child: HungOnThread(
              days: days,
              above: ThreadSpot.left,
              spot: ThreadSpot.right,
              last: true,
              child: const SizedBox(height: 60),
            ),
          ),
        ),
      );
      final hung = find.byType(HungOnThread);
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(
            find.descendant(of: hung, matching: find.byType(CustomPaint)),
          )
          .painter!
          .paint(canvas, tester.getSize(hung));
      return (tester.getSize(hung).height, canvas.invocations.length);
    }

    final (yearHeight, yearThread) = await hang(366);
    final (coilHeight, coilThread) = await hang(3000);
    expect(coilHeight, yearHeight);
    expect(coilThread, greaterThan(yearThread * 1.5));
  });
}
