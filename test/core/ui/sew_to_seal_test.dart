import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/sew_to_seal.dart';
import 'package:material_ui/material_ui.dart';

import 'sew.dart';

void main() {
  late int attempts;
  late int sealed;
  late Future<bool> Function() result;

  setUp(() {
    attempts = sealed = 0;
    result = () async => true;
  });

  Future<void> pump(
    WidgetTester tester, {
    bool enabled = true,
    bool animations = true,
    ThemeData? theme,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: theme ?? appTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
        child: child!,
      ),
      home: Scaffold(
        body: SewToSeal(
          label: 'Seal',
          instruction: 'Slide',
          sealingLabel: 'Sealing',
          onSewn: enabled
              ? () {
                  attempts++;
                  return result();
                }
              : null,
          onSealed: () => sealed++,
        ),
      ),
    ),
  );

  double sewn(WidgetTester tester) =>
      tester.widget<Envelope>(find.byType(Envelope)).sewn;

  void act(WidgetTester tester) => tester.semantics.performAction(
    find.semantics.byLabel('Seal'),
    SemanticsAction.tap,
  );

  for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    testWidgets('sews the button on as the needle moves, $mode', (
      tester,
    ) async {
      await pump(tester, theme: theme);
      expect(sewn(tester), 0);

      final gesture = await holdNeedle(tester, 0.5);
      expect(sewn(tester), closeTo(0.5, 0.01));
      expect(attempts, 0);

      await gesture.moveBy(const Offset(1000, 0));
      await tester.pump();
      expect(sewn(tester), 1);
      // At the end it seals once, without waiting for the finger to lift.
      expect(attempts, 1);
      await gesture.moveBy(const Offset(-300, 0));
      await gesture.moveBy(const Offset(300, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect((attempts, sealed, sewn(tester)), (1, 1, 1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('letting go at 90% pulls the thread out and seals nothing', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await holdNeedle(tester, 0.9);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(sewn(tester), inExclusiveRange(0, 0.9));

    await tester.pumpAndSettle();
    expect((attempts, sealed, sewn(tester)), (0, 0, 0));
  });

  testWidgets('grabbed again while the thread comes out, it starts over', (
    tester,
  ) async {
    await pump(tester);
    final first = await holdNeedle(tester, 0.9);
    await first.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(sewn(tester), greaterThan(0.5));

    final strip = tester.getRect(sewingStrip);
    final again = await tester.startGesture(strip.center);
    await again.moveBy(Offset(SewToSeal.travel(strip.width) * 0.6, 0));
    await tester.pump();
    expect(sewn(tester), closeTo(0.6, 0.01));
    await again.up();
    await tester.pumpAndSettle();
    expect((attempts, sewn(tester)), (0, 0));
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('a keyboard focuses it and seals with ${key.keyLabel}', (
      tester,
    ) async {
      await pump(tester);
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(attempts, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect((attempts, sealed, sewn(tester)), (1, 1, 1));
    });
  }

  testWidgets('a tap only nudges the needle', (tester) async {
    await pump(tester);
    await tester.tap(sewingStrip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(sewn(tester), inExclusiveRange(0, 0.11));

    await tester.pumpAndSettle();
    expect((attempts, sewn(tester)), (0, 0));
  });

  testWidgets('when sealing fails the thread comes out, ready to try again', (
    tester,
  ) async {
    final sealing = Completer<bool>();
    result = () => sealing.future;
    await pump(tester);
    await sew(tester);
    expect(find.text('Sealing'), findsOneWidget);
    // Off until it is known.
    await sew(tester);
    expect((attempts, sewn(tester)), (1, 1));

    sealing.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Slide'), findsOneWidget);
    expect((sealed, sewn(tester)), (0, 0));

    result = () async => true;
    await sew(tester);
    expect((attempts, sealed), (2, 1));
  });

  testWidgets('with animations off the thread jumps', (tester) async {
    await pump(tester, animations: false);
    final gesture = await holdNeedle(tester, 0.9);
    await gesture.up();
    await tester.pump();
    expect((attempts, sewn(tester)), (0, 0));

    act(tester);
    await tester.pump();
    expect((attempts, sealed, sewn(tester)), (1, 1, 1));
  });

  testWidgets('a screen reader gets one button that seals', (tester) async {
    await pump(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Seal')),
      isSemantics(
        label: 'Seal',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
        hasScrollLeftAction: false,
        hasScrollRightAction: false,
      ),
    );
    expect(find.bySemanticsLabel('Slide'), findsNothing);

    act(tester);
    await tester.pumpAndSettle();
    expect((attempts, sealed, sewn(tester)), (1, 1, 1));
  });

  testWidgets('turned off, it neither drags nor acts', (tester) async {
    await pump(tester, enabled: false);
    await sew(tester);
    expect((attempts, sewn(tester)), (0, 0));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Seal')),
      isSemantics(isEnabled: false, hasTapAction: false),
    );
  });
}
