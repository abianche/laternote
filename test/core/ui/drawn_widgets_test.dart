import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/app_icon.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/hint_arrow.dart';
import 'package:laternote/core/ui/letter_paper.dart';
import 'package:laternote/core/ui/stitches.dart';
import 'package:laternote/core/ui/date_patch.dart';
import 'package:laternote/core/ui/button_seal.dart';
import 'package:laternote/core/ui/wordmark.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    group(mode, () => drawnWidgetTests(theme));
  }
}

void drawnWidgetTests(ThemeData theme) {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: Center(child: child)),
    ),
  );

  test('a stitched border with an open bottom goes on below its box', () {
    const box = Rect.fromLTWH(0, 0, 200, 100);
    const closed = StitchedBorder(radius: 28);
    const open = StitchedBorder(radius: 28, openBottom: true);

    // Rounded above, square down to the lower edge.
    for (final border in [closed, open]) {
      expect(border.getOuterPath(box).contains(const Offset(1, 1)), isFalse);
    }
    const corner = Offset(1, 99);
    expect(closed.getOuterPath(box).contains(corner), isFalse);
    expect(open.getOuterPath(box).contains(corner), isTrue);
    expect(open.copyWith(), open);
    expect(open, isNot(closed));
  });

  testWidgets('a hint arrow paints at its size and settles', (tester) async {
    await pump(tester, const HintArrow());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(HintArrow)), HintArrow.size);
  });

  testWidgets('a button paints sewn on, glowing and coming undone', (
    tester,
  ) async {
    for (final seal in const [
      ButtonSeal(),
      ButtonSeal(glow: 1),
      ButtonSeal(undone: 0.5),
      ButtonSeal(undone: 1, size: 96),
    ]) {
      await pump(tester, seal);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ButtonSeal)), Size.square(seal.size));
    }
  });

  testWidgets('the app icon paints at its size', (tester) async {
    await pump(tester, const AppIcon(size: 96));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AppIcon)), const Size.square(96));
  });

  testWidgets('an envelope paints every state', (tester) async {
    for (final envelope in const [
      Envelope(),
      Envelope(flap: 1, undone: 1, stamped: true),
      Envelope(calm: true, glow: 0.5),
      Envelope(calm: true, sewn: 0),
      Envelope(calm: true, sewn: 0.7),
      Envelope(flap: 0.5, sealed: false, letter: 0.3),
      Envelope(width: 220, flap: 1, sealed: false, letter: 1, glow: 1),
    ]) {
      await pump(tester, envelope);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(Envelope)),
        Size(envelope.width, envelope.width * Envelope.aspect),
      );
    }
  });

  testWidgets('drawings are decorative unless labelled', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ButtonSeal(),
          Envelope(semanticLabel: 'Sealed envelope'),
        ],
      ),
    );

    expect(find.bySemanticsLabel('Sealed envelope'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(ButtonSeal)).label,
      isNot(contains('L')),
    );
    semantics.dispose();
  });

  testWidgets('a date patch shows the day and year, or ?', (tester) async {
    await pump(tester, DatePatch(date: DateTime(2030, 6, 1)));
    expect(find.text('Jun 1'), findsOneWidget);
    expect(find.text('2030'), findsOneWidget);

    await pump(tester, const DatePatch(date: null));
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('letter paper holds its child', (tester) async {
    await pump(tester, const LetterPaper(child: Text('Dear me')));
    expect(find.text('Dear me'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the wordmark is in Fredoka', (tester) async {
    await pump(tester, const Wordmark());
    final text = tester.widget<Text>(find.text('Laternote'));
    expect(text.style?.fontFamily, 'Fredoka');
  });

  testWidgets('stitched shapes paint on screens with a woven background', (
    tester,
  ) async {
    await pump(
      tester,
      const SizedBox(
        width: 300,
        height: 300,
        child: Woven(
          child: Card(
            child: Padding(padding: EdgeInsets.all(24), child: Text('Hi')),
          ),
        ),
      ),
    );
    expect(find.text('Hi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
