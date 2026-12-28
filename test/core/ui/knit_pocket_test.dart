import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/knit.dart';
import 'package:laternote/core/ui/knit_pocket.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// The envelopes are painted, not widgets, so they
  /// are counted by their felt.
  Future<int> envelopes(WidgetTester tester, int count) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 160,
            height: 140,
            child: KnitPocket(
              name: 'Inbox',
              count: count,
              countText: '$count new',
              selected: false,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    final canvas = TestRecordingCanvas();
    tester
        .widget<CustomPaint>(
          find
              .descendant(
                of: find.byType(KnitPocket),
                matching: find.byType(CustomPaint),
              )
              .first,
        )
        .painter!
        .paint(canvas, const Size(160, 140));
    return canvas.invocations
        .where(
          (call) =>
              call.invocation.memberName == #drawPath &&
              (call.invocation.positionalArguments[1] as Paint).color
                      .toARGB32() ==
                  Knit.light.envelope.toARGB32(),
        )
        .length;
  }

  testWidgets('one envelope per letter peeks out, at most five', (
    tester,
  ) async {
    for (final (count, shown) in [(0, 0), (1, 1), (5, 5), (6, 5)]) {
      expect(await envelopes(tester, count), shown, reason: '$count');
      expect(find.text('$count new'), findsOneWidget);
    }
  });
}
