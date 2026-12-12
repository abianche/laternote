import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/features/tutorial/presentation/tutorial_screen.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const _titles = [
  'Write to your future self',
  'Seal it',
  "Open it when it's ready",
  'It stays on this device',
];

void main() {
  var done = 0;
  setUp(() => done = 0);

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeData? theme,
    bool disableAnimations = false,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? appTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appSupportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: TutorialScreen(onDone: () => done++),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  bool backEnabled(WidgetTester tester) =>
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled;

  testWidgets('goes forward and back through four steps', (tester) async {
    await pump(tester);
    expect(find.text(_titles[0]), findsOneWidget);
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(backEnabled(tester), isFalse);

    for (var step = 2; step <= 4; step++) {
      await tap(tester, 'Next');
      expect(find.text(_titles[step - 1]), findsOneWidget);
      expect(find.text('Step $step of 4'), findsOneWidget);
    }
    expect(find.text('Next'), findsNothing);

    await tap(tester, 'Back');
    expect(find.text(_titles[2]), findsOneWidget);
    expect(find.text('Step 3 of 4'), findsOneWidget);
    expect(done, 0);
  });

  testWidgets('swiping changes the step', (tester) async {
    await pump(tester);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 4'), findsOneWidget);
  });

  testWidgets('finishes on the last step', (tester) async {
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'Next');
    }

    await tap(tester, 'Finish');

    expect(done, 1);
  });

  for (var step = 1; step <= 4; step++) {
    testWidgets('can be skipped at step $step', (tester) async {
      await pump(tester);
      for (var i = 1; i < step; i++) {
        await tap(tester, 'Next');
      }

      await tap(tester, 'Skip');

      expect(done, 1);
    });
  }

  testWidgets('jumps between steps when animations are off', (tester) async {
    await pump(tester, disableAnimations: true);

    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text(_titles[1]), findsOneWidget);
    expect(find.text(_titles[0]), findsNothing);
  });

  testWidgets('reads the heading and the step to screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(find.text(_titles[0])),
      isSemantics(label: _titles[0], isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Step 1 of 4')),
      isSemantics(label: 'Step 1 of 4', isLiveRegion: true),
    );
    semantics.dispose();
  });

  for (final (name, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    for (final size in const [Size(320, 568), Size(568, 320)]) {
      testWidgets(
        'fits large Italian text on $size in $name mode',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            theme: theme,
            locale: const Locale('it'),
            textScale: 2,
          );
          expect(find.text('Scrivi al te del futuro'), findsOneWidget);
          for (var i = 0; i < 3; i++) {
            await tap(tester, 'Avanti');
          }
          await tap(tester, 'Fine');

          expect(tester.takeException(), isNull);
          expect(done, 1);
        },
      );
    }
  }
}
