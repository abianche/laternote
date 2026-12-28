import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/sew_to_seal.dart';
import 'package:material_ui/material_ui.dart';

final sewingStrip = find.descendant(
  of: find.byType(SewToSeal),
  matching: find.byType(GestureDetector),
);

/// Drags the needle [share] of the way across, from where it rests, and
/// holds it there.
Future<TestGesture> holdNeedle(WidgetTester tester, double share) async {
  await tester.ensureVisible(sewingStrip);
  await tester.pumpAndSettle();
  final strip = tester.getRect(sewingStrip);
  final gesture = await tester.startGesture(
    strip.centerLeft + const Offset(50, 0),
  );
  final distance = SewToSeal.travel(strip.width) * share;
  for (var step = 0; step < 10; step++) {
    await gesture.moveBy(Offset(distance / 10, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  return gesture;
}

/// Drags the needle [share] of the way across and lets go.
Future<void> sew(WidgetTester tester, [double share = 1.01]) async {
  final gesture = await holdNeedle(tester, share);
  await gesture.up();
  await tester.pumpAndSettle();
}
