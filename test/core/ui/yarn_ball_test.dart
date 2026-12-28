import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/yarn_ball.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test("the ball's area is the time left", () {
    final full = RecordingYarn.ballRadius(1);
    final half = RecordingYarn.ballRadius(0.5);
    expect(full, greaterThan(0));
    expect(half * half, closeTo(full * full / 2, 1e-9));
    expect(RecordingYarn.ballRadius(0), 0);
  });

  for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    testWidgets('paints in $mode from start to end', (tester) async {
      for (final levels in [
        const <double>[],
        [0.0, 1.0, 0.5],
        null,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final share in [1.0, 0.5, 0.0]) ...[
                      RecordingYarn(left: share, levels: levels),
                      PlaybackYarn(share),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
