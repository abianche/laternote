import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/calendar.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/ui/tape_measure.dart';
import 'package:laternote/features/messages/presentation/opening_date_screen.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late DateTime now;
  DateTime? result;

  setUp(() {
    now = DateTime(2030, 1, 1, 12);
    result = null;
  });

  Future<void> open(
    WidgetTester tester, {
    DateTime? initial,
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool animations = true,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(() => now)],
        child: MaterialApp(
          theme: theme ?? appTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: !animations,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await Navigator.push(
                context,
                MaterialPageRoute<DateTime>(
                  builder: (_) => OpeningDateScreen(initial),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Pulls the tape to the left by [days], slowly enough not to run on.
  Future<void> pull(WidgetTester tester, int days) async {
    final tape = find.byType(TapeMeasure);
    await tester.ensureVisible(tape);
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(tape));
    // Past the touch slop, which the drag then starts from.
    await gesture.moveBy(const Offset(-30, 0));
    for (var left = days; left != 0;) {
      final step = left.clamp(-100, 100);
      await gesture.moveBy(Offset(-step * TapeMeasure.dayWidth, 0));
      left -= step;
    }
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  /// Picks a date and time in the exact date dialog, through the pickers'
  /// own input mode. [hour] is as the device writes it.
  Future<void> pickExact(
    WidgetTester tester,
    String date,
    String hour,
    String minute, {
    Locale locale = const Locale('en'),
    String? period,
  }) async {
    final l10n = lookupAppLocalizations(locale);
    await tap(tester, l10n.openingDateExact);
    final material = MaterialLocalizations.of(
      tester.element(find.byType(AlertDialog)),
    );
    await tap(tester, l10n.openingDateDay);
    await tester.tap(find.byTooltip(material.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), date);
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tap(tester, l10n.openingDateTime);
    await tester.tap(find.byTooltip(material.inputTimeModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, hour);
    await tester.enterText(find.byType(TextField).last, minute);
    if (period != null) await tap(tester, period);
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    await tap(tester, 'OK');
  }

  bool enabled(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  testWidgets('nothing is chosen until the user does', (tester) async {
    await open(tester);

    expect(find.text('Pick a date and time'), findsOneWidget);
    await tap(tester, 'Done');

    expect(find.text('Pick a delivery date and time.'), findsOneWidget);
    expect(find.byType(OpeningDateScreen), findsOneWidget);
  });

  testWidgets('a date chosen before is shown, and back keeps it', (
    tester,
  ) async {
    await open(tester, initial: DateTime(2030, 6, 1, 7, 30));
    expect(find.text('Saturday, June 1, 2030 at 7:30 AM'), findsOneWidget);

    await tap(tester, '1 year');
    expect(find.text('Wednesday, January 1, 2031 at 7:30 AM'), findsOneWidget);
    expect(find.text('in 1 year'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(OpeningDateScreen), findsNothing);
    expect(result, isNull);
  });

  group('dragging, a shortcut and a picked date agree', () {
    for (final (from, months, shortcut, picked) in [
      (DateTime(2030, 1, 31, 12), 1, '1 month', '2/28/2030'),
      (DateTime(2027, 8, 31, 12), 6, '6 months', '2/29/2028'),
      (DateTime(2028, 2, 29, 12), 12, '1 year', '2/28/2029'),
      (DateTime(2027, 3, 31, 12), 60, '5 years', '3/31/2032'),
    ]) {
      testWidgets('$shortcut from ${from.toIso8601String()}', (tester) async {
        now = from;
        final expected = addMonths(
          DateTime(from.year, from.month, from.day, 9),
          months,
        );

        await open(tester);
        await tap(tester, shortcut);
        await tap(tester, 'Done');
        expect(result, expected);

        result = null;
        await open(tester);
        await pull(tester, daysBetween(from, expected));
        await tap(tester, 'Done');
        expect(result, expected);

        result = null;
        await open(tester);
        await pickExact(tester, picked, '9', '00');
        await tap(tester, 'Done');
        expect(result, expected);
      });
    }
  });

  testWidgets('single days move the date, and stop at today', (tester) async {
    await open(tester);
    expect(enabled(tester, '−1 day'), isFalse);

    await tap(tester, '+1 day');
    expect(find.text('Wednesday, January 2, 2030 at 9:00 AM'), findsOneWidget);
    expect(find.text('in 1 day'), findsOneWidget);
    await tap(tester, '−1 day');
    // The morning has passed today.
    expect(find.text('Tuesday, January 1, 2030 at 3:00 PM'), findsOneWidget);
    expect(find.text('in 3 hours'), findsOneWidget);
    expect(enabled(tester, '−1 day'), isFalse);
    expect(enabled(tester, 'Morning'), isFalse);
    expect(enabled(tester, 'Evening'), isTrue);

    await tap(tester, '+1 day');
    expect(find.text('Wednesday, January 2, 2030 at 9:00 AM'), findsOneWidget);
    expect(enabled(tester, 'Morning'), isTrue);
  });

  testWidgets('from the evening on, today needs an exact time', (tester) async {
    now = DateTime(2030, 1, 1, 21, 30);
    await open(tester);

    await tap(tester, '+1 day');
    expect(enabled(tester, '−1 day'), isFalse);

    await pickExact(tester, '1/1/2030', '11', '00', period: 'AM');
    expect(find.text('Pick a time in the future.'), findsOneWidget);
    await tap(tester, 'Time');
    await tap(tester, 'PM');
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
    expect(find.text('Pick a time in the future.'), findsNothing);
    await tap(tester, 'OK');
    await tap(tester, 'Done');

    expect(result, DateTime(2030, 1, 1, 23));
  });

  testWidgets('times of day set the time and keep the date', (tester) async {
    await open(tester);
    await tap(tester, 'Evening');
    expect(find.text('Pick a date and time'), findsOneWidget);
    await tap(tester, '1 month');
    expect(find.text('Friday, February 1, 2030 at 9:00 PM'), findsOneWidget);

    await tap(tester, 'Afternoon');
    await tap(tester, 'Done');

    expect(result, DateTime(2030, 2, 1, 15));
  });

  testWidgets('the date must still be ahead when done', (tester) async {
    await open(tester);
    await tap(tester, '+1 day');
    now = DateTime(2030, 1, 3);
    await tap(tester, 'Done');

    expect(find.text('Pick a time in the future.'), findsOneWidget);
    expect(result, isNull);
  });

  group('picking the exact date', () {
    testWidgets('reaches 100 years, past the tape', (tester) async {
      await open(tester);
      await pickExact(tester, '12/31/2129', '10', '45');
      await tap(tester, 'Done');
      expect(result, DateTime(2129, 12, 31, 10, 45));
    });

    testWidgets('is a tap on a calendar and a clock, without a keyboard', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, 'Pick the date');
      expect(find.byType(EditableText), findsNothing);
      await tap(tester, 'Date');
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await tap(tester, '15');
      await tester.tap(find.text('OK').last);
      await tester.pumpAndSettle();
      expect(find.text('Tuesday, January 15, 2030'), findsOneWidget);
      await tap(tester, 'Time');
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK').last);
      await tester.pumpAndSettle();
      await tap(tester, 'OK');
      await tap(tester, 'Done');

      expect(result, DateTime(2030, 1, 15, 9));
    });

    testWidgets('needs a date', (tester) async {
      await open(tester);
      await tap(tester, 'Pick the date');
      await tap(tester, 'OK');

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Pick a delivery date and time.'), findsOneWidget);
    });

    testWidgets('uses day first and 24 hours in Italian', (tester) async {
      const italian = Locale('it');
      await open(tester, locale: italian);
      await pickExact(tester, '29/2/2032', '18', '20', locale: italian);
      await tap(tester, 'Fatto');

      expect(result, DateTime(2032, 2, 29, 18, 20));
    });
  });

  group('the tape', () {
    late int vibrations;

    setUp(() {
      vibrations = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') vibrations++;
            return null;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    for (final (locale, fromNow) in [
      (
        const Locale('en'),
        {
          1: 'in 1 day',
          30: 'in 30 days',
          31: 'in 1 month',
          45: 'in 1 month, 14 days',
          59: 'in 2 months',
        },
      ),
      (
        const Locale('it'),
        {
          1: 'tra 1 giorno',
          30: 'tra 30 giorni',
          31: 'tra 1 mese',
          45: 'tra 1 mese, 14 giorni',
          59: 'tra 2 mesi',
        },
      ),
    ]) {
      testWidgets('moves day by day and vibrates at each month in $locale', (
        tester,
      ) async {
        await open(tester, locale: locale);
        final material = MaterialLocalizations.of(
          tester.element(find.byType(TapeMeasure)),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(TapeMeasure)),
        );
        await gesture.moveBy(const Offset(-30, 0));
        vibrations = 0;
        for (var day = 1; day <= 60; day++) {
          await gesture.moveBy(const Offset(-TapeMeasure.dayWidth, 0));
          await tester.pump();
          expect(
            find.textContaining(material.formatFullDate(addDays(now, day))),
            findsOneWidget,
          );
          if (fromNow[day] case final text?) {
            expect(find.text(text), findsOneWidget);
          }
        }
        // February 1 and March 1.
        expect(vibrations, 2);
        await gesture.up();
        await tester.pumpAndSettle();
      });
    }

    testWidgets('pulled the wrong way chooses nothing', (tester) async {
      await open(tester);
      await pull(tester, -100);
      expect(find.text('Pick a date and time'), findsOneWidget);
    });

    testWidgets('ends after 10 years', (tester) async {
      await open(tester);
      await pull(tester, 5000);
      expect(
        find.text('Sunday, January 1, 2040 at 9:00 AM'),
        findsOneWidget,
      );
    });

    testWidgets('runs on to the same date with and without animations', (
      tester,
    ) async {
      final dates = <DateTime?>[];
      for (final animations in [true, false]) {
        await open(tester, animations: animations);
        await tester.fling(
          find.byType(TapeMeasure),
          const Offset(-200, 0),
          1500,
        );
        await tester.pumpAndSettle();
        await tap(tester, 'Done');
        dates.add(result);
      }
      expect(dates.first, dates.last);
      // Further than the finger went.
      expect(daysBetween(now, dates.first!), greaterThan(400));
    });

    for (final (locale, february, march) in [
      (const Locale('en'), 'Friday, February 1, 2030', 'Friday, March 1, 2030'),
      (const Locale('it'), 'venerdì 1 febbraio 2030', 'venerdì 1 marzo 2030'),
    ]) {
      testWidgets('goes from month to month with a screen reader in $locale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final l10n = lookupAppLocalizations(locale);
        await open(tester, locale: locale);
        final tape = find.bySemanticsLabel(l10n.openingDateTape);
        Future<void> act(SemanticsAction action) async {
          final node = tester.getSemantics(tape);
          node.owner!.performAction(node.id, action);
          await tester.pumpAndSettle();
        }

        expect(
          tester.getSemantics(tape),
          isSemantics(
            isSlider: true,
            value: l10n.composePickDateTime,
            hasIncreaseAction: true,
            hasDecreaseAction: false,
          ),
        );
        await act(SemanticsAction.increase);
        await act(SemanticsAction.increase);
        expect(tester.getSemantics(tape).value, march);
        await act(SemanticsAction.decrease);
        expect(tester.getSemantics(tape).value, february);
        await tap(tester, l10n.openingDateDone);

        expect(result, DateTime(2030, 2, 1, 9));
        semantics.dispose();
      });
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
      testWidgets('fits 320 wide at 2x text in $locale, $mode', (tester) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final semantics = tester.ensureSemantics();
        final l10n = lookupAppLocalizations(locale);

        await open(tester, locale: locale, textScale: 2, theme: theme);
        await tap(tester, l10n.countdownYears(5));
        await tap(tester, l10n.openingDateEvening);
        // Tall enough that no button is cut by the edge of the scroll view.
        tester.view.physicalSize = const Size(320, 1600);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        tester.view.physicalSize = const Size(320, 568);
        await tester.pumpAndSettle();
        await tap(tester, l10n.openingDateExact);
        for (final field in [l10n.openingDateDay, l10n.openingDateTime]) {
          await tap(tester, field);
          await tester.tap(find.text('OK').last);
          await tester.pumpAndSettle();
        }
        await tap(tester, 'OK');
        expect(find.byType(AlertDialog), findsNothing);
        await tap(tester, l10n.openingDateDone);

        expect(tester.takeException(), isNull);
        expect(result, DateTime(2035, 1, 1, 21));
        semantics.dispose();
      });
    }
  }
}
