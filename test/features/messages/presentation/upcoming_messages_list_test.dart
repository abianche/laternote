import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/growing_scarf.dart';
import 'package:laternote/core/ui/thread_of_time.dart';
import 'package:laternote/features/messages/data/giver_name_repository.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/capsule.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/application/upcoming_messages.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/messages/presentation/letter_codes_screen.dart';
import 'package:laternote/features/messages/presentation/upcoming_messages_list.dart';
import 'package:laternote/features/messages/presentation/whenever_cards.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_letter_file_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late DateTime now;
  late FakeMessagesRepository repository;

  Future<void> pump(
    WidgetTester tester, {
    List<Override> extra = const [],
    Locale locale = const Locale('en'),
    ThemeData? theme,
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        ...extra,
      ],
      child: MaterialApp(
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: UpcomingMessagesList()),
      ),
    ),
  );

  final sheet = find.byType(BottomSheet);
  Finder inSheet(String text) =>
      find.descendant(of: sheet, matching: find.text(text));

  /// Taps letter [index] of the list, which opens its sheet.
  Future<void> openSheet(WidgetTester tester, [int index = 0]) async {
    final letter = find
        .byWidgetPredicate((w) => w is HungLetter || w is WheneverCard)
        .at(index);
    await tester.ensureVisible(letter);
    await tester.pumpAndSettle();
    await tester.tap(letter);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
  }

  /// Closes the sheet with a tap outside.
  Future<void> closeSheet(WidgetTester tester) async {
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  }

  /// The details on the sheet, each with its value.
  List<(String, String)> details(WidgetTester tester) => [
    for (final line in tester.widgetList<Wrap>(
      find.descendant(of: sheet, matching: find.byType(Wrap)),
    ))
      (
        (line.children.first as Text).data!,
        (line.children.last as Text).data!,
      ),
  ];

  Finder inDialog(String text) => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text(text),
  );

  // The test font is much wider, so less would fit than on a device.
  setUpAll(() async {
    for (final family in ['Fredoka', 'Caveat']) {
      final font = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
      await font.load();
    }
  });

  setUp(() {
    now = DateTime(2030, 1, 1, 12);
    repository = FakeMessagesRepository();
  });

  testWidgets('loading explains what to do meanwhile', (tester) async {
    await pump(
      tester,
      extra: [
        upcomingMessagesProvider.overrideWith(
          (_) => Completer<List<ScheduledMessage>>().future,
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('start a new one'), findsOneWidget);
  });

  testWidgets('empty list points to the button', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Tap the page below'), findsOneWidget);
  });

  testWidgets('shows delivery and sealed dates, never content', (
    tester,
  ) async {
    repository.upcoming.addAll([
      ScheduledMessage(
        id: 'future',
        scheduledFor: DateTime(2030, 6, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
      ),
      ScheduledMessage(
        id: 'overdue',
        scheduledFor: now.subtract(const Duration(minutes: 1)),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 11, 2),
      ),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Jun 1, 2030'), findsOneWidget);
    // Only the one still waiting counts down.
    expect(find.text('in 4 months, 30 days'), findsOneWidget);
    expect(find.textContaining('in '), findsOneWidget);
    expect(find.text('Opening soon'), findsOneWidget);
    // The rest is on the sheet.
    expect(find.text('Opens'), findsNothing);
    expect(find.text('Sealed on'), findsNothing);

    await openSheet(tester, 1);
    expect(details(tester), [
      ('Opens', 'at 9:00 AM'),
      ('Sealed on', 'Dec 24, 2029'),
    ]);
    expect(inSheet('Jun 1, 2030'), findsOneWidget);
    expect(inSheet('in 4 months, 30 days'), findsOneWidget);

    await closeSheet(tester);
    await openSheet(tester);
    expect(details(tester), [
      ('Opens', 'Jan 1, 2030 at 11:59 AM'),
      ('Sealed on', 'Nov 2, 2029'),
    ]);
    expect(inSheet('Opening soon'), findsOneWidget);
  });

  group('the next to open', () {
    final large = find.byWidgetPredicate(
      (widget) => widget is HungLetter && widget.spot == ThreadSpot.middle,
    );
    ScheduledMessage sealed(String id, DateTime? at, {Capsule? capsule}) =>
        ScheduledMessage(
          id: id,
          scheduledFor: at,
          openWhen: at == null ? 'Open when sad' : null,
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
          capsule: capsule,
        );
    Finder inLarge(String text) => find.descendant(
      of: large,
      matching: find.text(text),
    );

    testWidgets('is large, once, and opens its sheet', (tester) async {
      repository.upcoming.addAll([
        sealed('a', DateTime(2030, 2)),
        sealed('b', DateTime(2030, 3)),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(large, findsOneWidget);
      expect(inLarge('Next to open'), findsOneWidget);
      expect(inLarge('Feb 1, 2030'), findsOneWidget);
      expect(find.text('Feb 1, 2030'), findsOneWidget);
      expect(find.text('Mar 1, 2030'), findsOneWidget);

      await openSheet(tester);
      expect(find.text('Give'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();
      expect(repository.deleted, ['a']);
      expect(inLarge('Mar 1, 2030'), findsOneWidget);
    });

    testWidgets('can be one opening soon', (tester) async {
      repository.upcoming.add(
        sealed('a', now.subtract(const Duration(minutes: 1))),
      );
      await pump(tester);
      await tester.pumpAndSettle();

      expect(inLarge('Opening soon'), findsOneWidget);
    });

    testWidgets('can be a capsule', (tester) async {
      const party = (id: 'party', name: 'Party');
      repository.upcoming.addAll([
        sealed('a', DateTime(2030, 2), capsule: party),
        sealed('b', DateTime(2030, 2), capsule: party),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(inLarge('Party'), findsOneWidget);
      expect(inLarge('2 letters\nFeb 1, 2030'), findsOneWidget);
    });

    testWidgets('is none of the ones that open when chosen', (tester) async {
      repository.upcoming.add(sealed('a', null));
      await pump(tester);
      await tester.pumpAndSettle();

      expect(large, findsNothing);
      expect(find.text('Open when sad'), findsOneWidget);
    });
  });

  group('the thread', () {
    const party = (id: 'party', name: 'Party');
    ScheduledMessage sealed(String id, DateTime? at, {Capsule? capsule}) =>
        ScheduledMessage(
          id: id,
          scheduledFor: at,
          openWhen: at == null ? 'Note $id' : null,
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
          sender: capsule == null ? null : 'Guest $id',
          capsule: capsule,
        );
    List<HungOnThread> hung(WidgetTester tester) =>
        tester.widgetList<HungOnThread>(find.byType(HungOnThread)).toList();

    void tall(WidgetTester tester) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 2000);
      addTearDown(tester.view.reset);
    }

    testWidgets('starts today, soonest first, as long as each wait', (
      tester,
    ) async {
      tall(tester);
      repository.upcoming.addAll([
        sealed('late', now.subtract(const Duration(days: 2))),
        sealed('week', DateTime(2030, 1, 6)),
        sealed('spring', DateTime(2030, 4, 6)),
        sealed('p1', DateTime(2033), capsule: party),
        sealed('p2', DateTime(2033), capsule: party),
        sealed('same', DateTime(2033)),
        sealed('chosen', null),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('today'), findsOneWidget);
      final letters = hung(tester);
      expect(tester.widget<ThreadStart>(find.byType(ThreadStart)).days, 0);
      expect(letters.map((l) => l.next?.days), [5, 90, 1001, 0, null]);
      // The next to open is large, then they alternate from the left.
      const spots = [
        ThreadSpot.middle,
        ThreadSpot.left,
        ThreadSpot.right,
        ThreadSpot.left,
        ThreadSpot.right,
      ];
      expect(letters.map((l) => l.spot), spots);
      expect(letters.map((l) => l.next?.spot), [...spots.skip(1), null]);

      // Each lower than the one before, and the undated one first.
      final tops = [
        for (final text in [
          'Open whenever you like',
          'Note chosen',
          'today',
          'Opening soon',
          'Jan 6, 2030',
          'Apr 6, 2030',
          'Party',
          'Jan 1, 2033',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
    });

    testWidgets('draws a capsule as one stack that names no writer', (
      tester,
    ) async {
      tall(tester);
      repository.upcoming.addAll([
        sealed('a', DateTime(2030, 2)),
        sealed('p1', DateTime(2030, 3), capsule: party),
        sealed('p2', DateTime(2030, 3), capsule: party),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.byType(EnvelopeStack), findsOneWidget);
      expect(find.text('Party'), findsOneWidget);
      expect(find.textContaining('2 letters'), findsOneWidget);
      expect(find.textContaining('Guest'), findsNothing);
    });

    testWidgets('is not there with only letters that open when chosen', (
      tester,
    ) async {
      repository.upcoming.addAll([sealed('a', null), sealed('b', null)]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('today'), findsNothing);
      expect(find.byType(HungOnThread), findsNothing);
      expect(find.byType(WheneverCard), findsNWidgets(2));
      await openSheet(tester, 1);
      expect(inSheet('Note b'), findsOneWidget);
    });

    testWidgets('refreshes when pulled down', (tester) async {
      repository.upcoming.add(sealed('a', DateTime(2030, 2)));
      await pump(tester);
      await tester.pumpAndSettle();
      repository.upcoming.add(sealed('b', DateTime(2030, 3)));

      await tester.fling(find.text('today'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(find.text('Mar 1, 2030'), findsOneWidget);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('is read in order and fits large text, $locale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 4000);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        repository.upcoming.addAll([
          sealed('a', DateTime(2030, 2)),
          sealed('b', DateTime(2030, 3)),
          sealed('p1', DateTime(2033), capsule: party),
          sealed('p2', DateTime(2033), capsule: party),
          sealed('chosen', null),
        ]);
        await pump(tester, locale: locale, theme: appTheme);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final material = MaterialLocalizations.of(
          tester.element(find.byType(UpcomingMessagesList)),
        );
        final first = material.formatShortDate(DateTime(2030, 2));
        final second = material.formatShortDate(DateTime(2030, 3));
        expect(
          [
            for (final node in tester.semantics.simulatedAccessibilityTraversal(
              startNode: find.semantics.byLabel(l10n.sealedWhenever),
            ))
              node.getSemanticsData().label,
          ],
          [
            l10n.sealedWhenever,
            contains('Note chosen'),
            l10n.sealedToday,
            allOf(contains(l10n.sealedNext), contains(first)),
            contains(second),
            allOf(contains('Party'), contains(l10n.inboxGroupCount(2))),
          ],
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // With what is merged into it.
        SemanticsFinder button(String name) => find.semantics.byPredicate(
          (node) =>
              !node.isMergedIntoParent &&
              node.getSemanticsData().label.contains(name),
        );
        for (final name in [first, second, 'Party', 'Note chosen']) {
          expect(
            button(name),
            isSemantics(isButton: true, hasTapAction: true),
          );
        }
        tester.semantics.tap(button('Note chosen'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.sealedOpenNow), findsOneWidget);
        semantics.dispose();
      });
    }
  });

  group('the ones to open whenever', () {
    const title = 'Open whenever you like';
    const party = (id: 'party', name: 'Party');
    final cards = find.byType(WheneverCard);
    ScheduledMessage chosen(String id, {String? note, Capsule? capsule}) =>
        ScheduledMessage(
          id: id,
          scheduledFor: null,
          openWhen: note ?? 'Note $id',
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
          capsule: capsule,
        );
    ScheduledMessage dated(String id, DateTime at) => ScheduledMessage(
      id: id,
      scheduledFor: at,
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, 24),
    );
    void screen(WidgetTester tester, double width, [double height = 800]) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, height);
      addTearDown(tester.view.reset);
    }

    testWidgets('are not there with only dated letters', (tester) async {
      repository.upcoming.add(dated('a', DateTime(2030, 2)));
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text(title), findsNothing);
      expect(cards, findsNothing);
      expect(find.text('today'), findsOneWidget);
    });

    for (final width in [320.0, 360.0, 393.0, 430.0, 800.0]) {
      testWidgets('are one row with a card cut at the edge, $width wide', (
        tester,
      ) async {
        screen(tester, width);
        repository.upcoming.addAll([
          dated('a', DateTime(2030, 2)),
          for (var i = 0; i < 9; i++) chosen('$i'),
        ]);
        await pump(tester, theme: appTheme);
        await tester.pumpAndSettle();

        final rects = [for (var i = 0; i < 9; i++) tester.getRect(cards.at(i))];
        expect(rects.map((r) => r.top).toSet(), hasLength(1));
        final cut = rects.singleWhere(
          (r) => r.left < width && r.right > width,
        );
        // Enough of it to be seen, with its envelope.
        expect(width - cut.left, greaterThan(50));
        expect(cut.right - width, greaterThan(50));

        await tester.drag(cards.first, const Offset(-3000, 0));
        await tester.pumpAndSettle();
        expect(tester.getRect(cards.last).right, lessThanOrEqualTo(width));
        await tester.tap(cards.last);
        await tester.pumpAndSettle();
        expect(inSheet('Note 8'), findsOneWidget);
      });
    }

    testWidgets('scrolled away are not drawn over the next tab', (
      tester,
    ) async {
      screen(tester, 393);
      repository.upcoming.addAll([
        dated('a', DateTime(2030, 2)),
        for (var i = 0; i < 9; i++) chosen('$i'),
      ]);
      await pump(tester, theme: appTheme);
      await tester.pumpAndSettle();
      await tester.drag(cards.first, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(cards.first).right, lessThan(0));

      final content = tester.renderObject(
        find.ancestor(of: cards.first, matching: find.byType(Wrap)),
      );
      // The clip of the scroll view, around everything in it.
      RenderObject child = content;
      while (child.parent is! RenderAbstractViewport) {
        child = child.parent!;
      }
      final viewport = child.parent! as RenderBox;
      final clip = viewport.describeApproximatePaintClip(child);
      expect(clip, isNotNull);
      final seen = clip!.shift(viewport.localToGlobal(Offset.zero));
      expect((seen.left, seen.right), (0, 393));
      // With room for the shadow of a card.
      final card = tester.getRect(cards.first);
      expect(seen.top, lessThan(card.top - 2));
      expect(seen.bottom, greaterThan(card.bottom + 4));
    });

    testWidgets('wrap onto more lines without dated letters', (tester) async {
      screen(tester, 320);
      repository.upcoming.addAll([for (var i = 0; i < 5; i++) chosen('$i')]);
      await pump(tester, theme: appTheme);
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
      expect(find.text('today'), findsNothing);
      final rects = [for (var i = 0; i < 5; i++) tester.getRect(cards.at(i))];
      expect(rects.map((r) => r.top).toSet(), hasLength(3));
      for (final rect in rects) {
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
      }
    });

    testWidgets('show a capsule as a stack with its name and note', (
      tester,
    ) async {
      repository.upcoming.addAll([
        chosen('p1', note: 'When we meet', capsule: party),
        chosen('p2', note: 'When we meet', capsule: party),
        chosen('a'),
      ]);
      await pump(tester, theme: appTheme);
      await tester.pumpAndSettle();

      expect(cards, findsNWidgets(2));
      Finder inFirst(Finder matching) =>
          find.descendant(of: cards.first, matching: matching);
      expect(inFirst(find.byType(EnvelopeStack)), findsOneWidget);
      expect(inFirst(find.text('Party')), findsOneWidget);
      expect(inFirst(find.text('When we meet')), findsOneWidget);
      expect(tester.getSize(cards.first), tester.getSize(cards.last));
    });

    testWidgets('refresh the list when pulled down', (tester) async {
      repository.upcoming.addAll([
        dated('a', DateTime(2030, 2)),
        chosen('b'),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      repository.upcoming.add(chosen('c'));

      await tester.fling(cards.first, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(find.text('Note c'), findsOneWidget);
    });

    testWidgets('keep the open sheet when the last dated letter goes', (
      tester,
    ) async {
      repository.upcoming.addAll([
        dated('a', DateTime(2030, 2)),
        chosen('b'),
        chosen('c'),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester, 1);
      repository.upcoming.removeWhere((m) => m.id == 'a');
      ProviderScope.containerOf(
        tester.element(find.byType(UpcomingMessagesList)),
      ).invalidate(upcomingMessagesProvider);
      await tester.pumpAndSettle();

      expect(find.text('today'), findsNothing);
      expect(inSheet('Note c'), findsOneWidget);
    });

    testWidgets('are given from what is seen of the card', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      screen(tester, 393);
      final files = FakeLetterFileRepository();
      const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';
      repository.upcoming.addAll([
        chosen('a'),
        chosen('b'),
        chosen(id),
        dated('d', DateTime(2030, 2)),
      ]);
      repository.letters.add(
        LetterRow(
          id: id,
          body: 'For you',
          openWhen: 'Note $id',
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
        ),
      );
      await pump(
        tester,
        extra: [letterFileRepositoryProvider.overrideWithValue(files)],
      );
      await tester.pumpAndSettle();
      final card = tester.getRect(cards.at(2));
      expect(card.right, greaterThan(393));

      await tester.tapAt(card.centerLeft + const Offset(20, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Alessio');
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();
      expect(
        files.shareOrigin,
        Rect.fromLTRB(card.left, card.top, 393, card.bottom),
      );
    });

    for (final locale in AppLocalizations.supportedLocales) {
      for (final theme in [appTheme, appDarkTheme]) {
        for (final wraps in [false, true]) {
          testWidgets('shorten a long note but read all of it, in large text, '
              '$locale, ${theme.brightness.name}, '
              '${wraps ? 'wrapped' : 'in a row'}', (tester) async {
            final semantics = tester.ensureSemantics();
            screen(tester, 320, 1600);
            tester.platformDispatcher.textScaleFactorTestValue = 2;
            addTearDown(tester.platformDispatcher.clearAllTestValues);
            final note = '${'open me ' * 9}when sad';
            final name = 'W' * 40;
            repository.upcoming.addAll([
              chosen('a', note: note),
              chosen('p', note: note, capsule: (id: 'p', name: name)),
              if (!wraps) dated('d', DateTime(2030, 2)),
            ]);
            await pump(tester, locale: locale, theme: theme);
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            final title = lookupAppLocalizations(locale).sealedWhenever;
            expect(find.text(title), findsOneWidget);
            for (final text in tester.renderObjectList<RenderParagraph>(
              find.descendant(of: cards, matching: find.byType(RichText)),
            )) {
              expect(text.didExceedMaxLines, isTrue);
            }
            expect(tester.getSize(cards.first), tester.getSize(cards.last));
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            expect(find.semantics.byLabel(note), findsOne);
            expect(find.semantics.byLabel('$name\n$note'), findsOne);

            tester.semantics.tap(find.semantics.byLabel(note));
            await tester.pumpAndSettle();
            expect(inSheet(note), findsOneWidget);
            semantics.dispose();
          });
        }
      }
    }
  });

  testWidgets('list entries show no time zone', (tester) async {
    repository.upcoming.add(
      ScheduledMessage(
        id: 'moved',
        scheduledFor: DateTime(2030, 6, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
      ),
    );
    await pump(
      tester,
      extra: [
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('America/New_York'),
        ),
      ],
    );
    await tester.pumpAndSettle();

    await openSheet(tester);
    expect(find.text('at 9:00 AM'), findsOneWidget);
    expect(find.textContaining('America/New_York'), findsNothing);
    expect(find.textContaining('Europe/Rome'), findsNothing);
  });

  testWidgets('an error offers retry', (tester) async {
    repository.error = const UnexpectedError();
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tap the page below'), findsOneWidget);
  });

  group('delete', () {
    ScheduledMessage message(String id, DateTime at) => ScheduledMessage(
      id: id,
      scheduledFor: at,
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, 24),
    );

    testWidgets('is offered only before a message starts opening', (
      tester,
    ) async {
      repository.upcoming.addAll([
        message('future', DateTime(2030, 6, 1, 9)),
        message('overdue', now.subtract(const Duration(minutes: 1))),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Delete'), findsNothing);
      await openSheet(tester, 1);
      expect(find.text('Give'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await closeSheet(tester);
      await openSheet(tester);
      expect(find.text('Sealed on'), findsOneWidget);
      expect(find.text('Give'), findsNothing);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('cancel keeps the message', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await openSheet(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this sealed message?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(inSheet('Jun 1, 2030'), findsOneWidget);
    });

    testWidgets('confirming removes it from the list', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await openSheet(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['m1']);
      expect(sheet, findsNothing);
      expect(find.text('Message deleted.'), findsOneWidget);
      expect(find.textContaining('Tap the page below'), findsOneWidget);
    });

    testWidgets('a failed delete is explained', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      repository.deleteGate = Completer<void>();
      await tester.tap(inDialog('Delete'));
      await tester.pump();
      repository.error = const UnexpectedError();
      repository.deleteGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text(AppLocalizationsEn().errorUnexpected), findsWidgets);
    });
  });

  group('giving', () {
    late FakeLetterFileRepository files;
    final opens = DateTime(2030, 6, 1, 9);

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      files = FakeLetterFileRepository();
      repository.upcoming.add(
        ScheduledMessage(
          id: 'mine',
          scheduledFor: opens,
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
        ),
      );
      repository.letters.add(
        LetterRow(
          id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
          body: 'For you',
          scheduledFor: opens,
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
        ),
      );
    });

    /// [openWhen] gives a letter that opens when chosen instead.
    Future<void> pumpGiving(WidgetTester tester, {String? openWhen}) async {
      // The fake finds the letter to give by the row's ID.
      repository.upcoming[0] = ScheduledMessage(
        id: repository.letters.single.id,
        scheduledFor: openWhen == null ? opens : null,
        openWhen: openWhen,
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
      );
      await pump(
        tester,
        extra: [
          letterFileRepositoryProvider.overrideWithValue(files),
          giverNameRepositoryProvider.overrideWithValue(
            GiverNameRepository(const FlutterSecureStorage()),
          ),
        ],
      );
      await tester.pumpAndSettle();
    }

    Future<void> shareAs(WidgetTester tester, String name) async {
      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), name);
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks who it is from and shares a letter file', (
      tester,
    ) async {
      await pumpGiving(tester);
      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();

      expect(find.text('Give this letter to someone'), findsOneWidget);
      expect(find.textContaining('Neither is encrypted'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '  ');
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();

      expect(find.text('Write who the letter is from.'), findsOneWidget);
      expect(files.shared, isEmpty);

      await tester.enterText(find.byType(TextFormField), 'Alessio');
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();

      final file = files.shared.single;
      expect(files.shareOrigin, tester.getRect(find.byType(HungLetter)));
      expect(file.type, LetterFileType.letter);
      expect(file.name, 'Letter from Alessio.laternote');
      expect(
        file.text,
        contains('A letter from Alessio, sealed until Jun 1, 2030.'),
      );
      expect(file.text, contains('play.google.com'));
      expect(file.text, contains('apps.apple.com/app/id6842670114'));
      expect(
        file.text,
        endsWith(
          '\nWith the app installed, tap the file, then Share › Laternote.',
        ),
      );
      expect(file.text, isNot(contains('For you')));
      expect(decodeGift(file.bytes).sender, 'Alessio');
      expect(find.text('Keep your copy?'), findsOneWidget);
    });

    testWidgets('a letter that opens when chosen is shared without a date '
        'or its note', (tester) async {
      repository.letters[0] = repository.letters[0].copyWith(
        scheduledFor: const Value(null),
        openWhen: const Value('Open when you feel sad'),
      );
      await pumpGiving(tester, openWhen: 'Open when you feel sad');
      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();

      expect(find.textContaining('until they choose to open it'), findsOne);

      await tester.enterText(find.byType(TextFormField), 'Alessio');
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();

      final file = files.shared.single;
      expect(
        file.text,
        contains('A letter from Alessio, to open when you choose.'),
      );
      expect(
        file.text,
        endsWith(
          '\nWith the app installed, tap the file, then Share › Laternote.',
        ),
      );
      expect(file.text, isNot(contains('feel sad')));
      expect(decodeGift(file.bytes).openWhen, 'Open when you feel sad');
    });

    testWidgets('keeping the copy leaves it sealed', (tester) async {
      await pumpGiving(tester);
      await shareAs(tester, 'Alessio');

      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.text('Jun 1, 2030'), findsOneWidget);
    });

    testWidgets('removing the copy deletes it', (tester) async {
      await pumpGiving(tester);
      await shareAs(tester, 'Alessio');

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(repository.deleted, [repository.letters.single.id]);
      expect(find.text('Message deleted.'), findsOneWidget);
    });

    testWidgets('suggests the last name used', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'giver_name': 'Ale'});
      await pumpGiving(tester);

      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Ale'), findsOneWidget);
    });

    Future<void> showCodeAs(WidgetTester tester, String name) async {
      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), name);
      await tester.tap(find.text('Show QR code'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows a QR code, then asks about the copy', (tester) async {
      await pumpGiving(tester);
      await showCodeAs(tester, 'Alessio');

      expect(find.byType(LetterCodesScreen), findsOneWidget);
      expect(files.shared, isEmpty);
      expect(find.text('Keep your copy?'), findsNothing);

      await tester.ensureVisible(find.text('They have it'));
      await tester.tap(find.text('They have it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(repository.deleted, [repository.letters.single.id]);
    });

    testWidgets('leaving the QR code keeps the copy without asking', (
      tester,
    ) async {
      await pumpGiving(tester);
      await showCodeAs(tester, 'Alessio');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Keep your copy?'), findsNothing);
      expect(repository.deleted, isEmpty);
    });

    testWidgets('a letter with an image says why it has no QR code on a tap', (
      tester,
    ) async {
      repository.letters[0] = repository.letters.single.copyWith(
        image: Value(Uint8List(3)),
      );
      await pumpGiving(tester);
      final reason = AppLocalizationsEn().validationAttachmentInCode;

      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Alessio');

      expect(find.text(reason), findsNothing);
      final button = find.widgetWithText(TextButton, 'Show QR code');
      expect(tester.widget<TextButton>(button).enabled, isTrue);
      expect(tester.getSemantics(button), isSemantics(hint: reason));

      await tester.tap(button);
      await tester.pumpAndSettle();

      // In the dialog's own scaffold, above its barrier.
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.byType(AlertDialog),
            matching: find.byType(Scaffold),
          ),
          matching: find.text(reason),
        ),
        findsOneWidget,
      );
      expect(find.text(reason).hitTestable(), findsOneWidget);
      expect(find.byType(LetterCodesScreen), findsNothing);
      expect(find.text('Give this letter to someone'), findsOneWidget);

      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();
      expect(files.shared, hasLength(1));
    });

    testWidgets('tapping outside the dialog still cancels', (tester) async {
      await pumpGiving(tester);
      await openSheet(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.text('Give this letter to someone'), findsNothing);
      expect(files.shared, isEmpty);
    });

    testWidgets('a failed share says why and asks nothing more', (
      tester,
    ) async {
      files.error = const UnexpectedError();
      await pumpGiving(tester);
      await shareAs(tester, 'Alessio');

      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
      expect(find.text('Keep your copy?'), findsNothing);
    });
  });

  group('a letter that opens when chosen', () {
    setUp(
      () => repository.upcoming.add(
        ScheduledMessage(
          id: 'chosen',
          scheduledFor: null,
          openWhen: 'Open when you feel sad',
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 24),
        ),
      ),
    );

    /// The list at home, with a letter screen that names the letter.
    Future<void> pumpRouted(WidgetTester tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: UpcomingMessagesList()),
          ),
          GoRoute(
            path: '/messages/:id',
            builder: (_, state) => Text('Letter ${state.pathParameters['id']}'),
          ),
          GoRoute(
            path: '/capsules/:id',
            builder: (_, state) =>
                Text('Capsule ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            messagesRepositoryProvider.overrideWithValue(repository),
            clockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows its note and no date or countdown', (tester) async {
      await pumpRouted(tester);

      expect(find.text('Open when you feel sad'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^in ')), findsNothing);

      await openSheet(tester);
      expect(inSheet('Open when you feel sad'), findsOneWidget);
      expect(inSheet('Open now'), findsOneWidget);
      expect(find.textContaining("can't be undone"), findsOneWidget);
      expect(details(tester), [
        ('Opens', 'when you choose'),
        ('Sealed on', 'Dec 24, 2029'),
      ]);
      expect(find.text('Give'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    for (final (way, close) in <(String, Future<void> Function(WidgetTester))>[
      ('a tap outside', (tester) => tester.tapAt(const Offset(5, 5))),
      ('back', (tester) => tester.binding.handlePopRoute()),
      (
        'a swipe',
        (tester) => tester.fling(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Open when you feel sad'),
          ),
          const Offset(0, 300),
          1500,
        ),
      ),
    ]) {
      testWidgets('closing its sheet with $way opens nothing', (tester) async {
        await pumpRouted(tester);
        await openSheet(tester);
        await close(tester);
        await tester.pumpAndSettle();

        expect(sheet, findsNothing);
        expect(repository.openedNow, isEmpty);
        expect(find.text('Open when you feel sad'), findsOneWidget);
      });
    }

    testWidgets('Open now opens it once and shows the letter', (tester) async {
      await pumpRouted(tester);
      await openSheet(tester);
      final button = tester.getCenter(find.text('Open now'));
      await tester.tapAt(button);
      await tester.tapAt(button);
      await tester.pumpAndSettle();

      expect(repository.openedNow, ['chosen']);
      expect(repository.upcoming, isEmpty);
      expect(find.text('Letter chosen'), findsOneWidget);
    });

    testWidgets('a failed open says so and stays', (tester) async {
      await pumpRouted(tester);
      repository.error = const UnexpectedError();
      await openSheet(tester);
      await tester.tap(find.text('Open now'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Letter chosen'), findsNothing);
    });

    testWidgets('a capsule opens whole, only with Open now', (tester) async {
      const capsule = (id: 'party', name: 'Party');
      repository.upcoming
        ..clear()
        ..addAll([
          for (final guest in ['Bob', 'Eve'])
            ScheduledMessage(
              id: guest,
              scheduledFor: null,
              openWhen: 'Open when we meet',
              timezone: 'Europe/Rome',
              createdAt: DateTime(2029, 12, 24),
              sender: guest,
              capsule: capsule,
            ),
        ]);
      await pumpRouted(tester);
      await openSheet(tester);
      expect(inSheet('2 letters\nOpen when we meet'), findsOneWidget);
      expect(find.textContaining('All its letters'), findsOneWidget);
      expect(find.text('Give'), findsNothing);
      expect(find.textContaining('Bob'), findsNothing);
      await closeSheet(tester);
      expect(repository.openedNow, isEmpty);

      await openSheet(tester);
      await tester.tap(find.text('Open now'));
      await tester.pumpAndSettle();
      expect(repository.openedNow, ['Bob', 'Eve']);
      expect(find.text('Capsule party'), findsOneWidget);
    });

    testWidgets('a dated letter has no Open now', (tester) async {
      repository.upcoming
        ..clear()
        ..add(
          ScheduledMessage(
            id: 'dated',
            scheduledFor: DateTime(2030, 6, 1, 9),
            timezone: 'Europe/Rome',
            createdAt: DateTime(2029, 12, 24),
          ),
        );
      await pumpRouted(tester);
      await openSheet(tester);

      expect(find.text('Open now'), findsNothing);
    });
  });

  testWidgets('a received letter shows its sender and cannot be given', (
    tester,
  ) async {
    repository.upcoming.add(
      ScheduledMessage(
        id: 'gift',
        scheduledFor: DateTime(2030, 6, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 12, 24),
        sender: 'Alessio',
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Alessio'), findsNothing);
    await openSheet(tester);
    expect(details(tester), [
      ('Opens', 'at 9:00 AM'),
      ('Sealed on', 'Dec 24, 2029'),
      ('Written by', 'Alessio'),
    ]);
    expect(find.text('Give'), findsNothing);
    expect(find.text('Delete'), findsOneWidget);
  });

  group('a capsule', () {
    const capsule = (id: 'wedding', name: 'Wedding');
    ScheduledMessage guest(String sender, DateTime written, {DateTime? at}) =>
        ScheduledMessage(
          id: sender,
          scheduledFor: at ?? DateTime(2030, 6, 1, 9),
          timezone: 'Europe/Rome',
          createdAt: written,
          sender: sender,
          capsule: capsule,
        );

    testWidgets('shows its name, count and date, never who wrote in it', (
      tester,
    ) async {
      repository.upcoming.addAll([
        guest('Eve', DateTime(2029, 12, 25, 1)),
        guest('Bob', DateTime(2029, 12, 24, 22)),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Wedding'), findsOneWidget);
      expect(find.text('2 letters\nJun 1, 2030'), findsOneWidget);
      expect(find.text('in 4 months, 30 days'), findsOneWidget);

      await openSheet(tester);
      expect(details(tester), [
        ('Opens', 'at 9:00 AM'),
        ('Written on', 'Dec 24, 2029 – Dec 25, 2029'),
      ]);
      expect(find.text('Give'), findsNothing);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.textContaining('Bob'), findsNothing);
      expect(find.textContaining('Eve'), findsNothing);
    });

    testWidgets('written in one day shows that day', (tester) async {
      repository.upcoming.addAll([
        guest('Bob', DateTime(2029, 12, 24, 20)),
        guest('Eve', DateTime(2029, 12, 24, 22)),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);

      expect(details(tester).last, ('Written on', 'Dec 24, 2029'));
    });

    testWidgets('opening soon has no actions', (tester) async {
      repository.upcoming.add(
        guest('Bob', DateTime(2029, 12, 24), at: now),
      );
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('1 letter\nOpening soon'), findsOneWidget);
      await openSheet(tester);
      expect(find.text('Written on'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
    });
  });

  group('the scarf', () {
    const capsule = (id: 'wedding', name: 'Wedding');
    ScheduledMessage letter(
      String id,
      DateTime? opens,
      DateTime written, {
      Capsule? capsule,
    }) => ScheduledMessage(
      id: id,
      scheduledFor: opens,
      openWhen: opens == null ? 'Open when sad' : null,
      timezone: 'Europe/Rome',
      createdAt: written,
      capsule: capsule,
    );
    GrowingScarf scarf(WidgetTester tester) =>
        tester.widget(find.byType(GrowingScarf));

    testWidgets('is on the sheet, with the time left still written', (
      tester,
    ) async {
      repository.upcoming.add(
        letter('a', DateTime(2030, 1, 3, 12), DateTime(2029, 12, 30, 12)),
      );
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.byType(GrowingScarf), findsNothing);

      await openSheet(tester);
      expect(scarf(tester).wait.knitted, 0.5);
      expect(inSheet('in 2 days'), findsOneWidget);
    });

    testWidgets('is finished when opening soon', (tester) async {
      repository.upcoming.add(letter('a', now, DateTime(2029, 12, 30)));
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);

      expect(scarf(tester).wait.knitted, 1);
    });

    testWidgets('of a capsule starts at its last letter', (tester) async {
      final opens = DateTime(2030, 1, 3, 12);
      final last = DateTime(2029, 12, 30, 12);
      repository.upcoming.addAll([
        letter('b', opens, last, capsule: capsule),
        letter('a', opens, DateTime(2029, 12, 1), capsule: capsule),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);

      expect(scarf(tester).wait.sealed, last);
      expect(scarf(tester).yarn, ScarfYarn.of(capsule.id));
    });

    testWidgets('is not there without a date', (tester) async {
      repository.upcoming.addAll([
        letter('a', null, DateTime(2029, 12, 30)),
        letter('b', null, DateTime(2029, 12, 30), capsule: capsule),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      for (final row in [0, 1]) {
        await openSheet(tester, row);
        expect(find.text('Opens'), findsOneWidget);
        expect(find.byType(GrowingScarf), findsNothing);
        await closeSheet(tester);
      }
    });
  });

  group('the sheet', () {
    ScheduledMessage message(String id, int day) => ScheduledMessage(
      id: id,
      scheduledFor: DateTime(2030, 6, day, 9),
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, day),
    );

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(
          tester.element(find.byType(UpcomingMessagesList)),
        );

    testWidgets('closes when its letter is gone, also while asking', (
      tester,
    ) async {
      repository.upcoming.addAll([message('a', 1), message('b', 2)]);
      await pump(tester);
      await tester.pumpAndSettle();
      for (final asking in [false, true]) {
        final gone = repository.upcoming.first;
        await openSheet(tester);
        if (asking) {
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
        }
        repository.upcoming.remove(gone);
        container(tester).invalidate(upcomingMessagesProvider);
        await tester.pumpAndSettle();

        expect(sheet, findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(UpcomingMessagesList), findsOneWidget);
      }
      expect(repository.deleted, isEmpty);
    });

    for (final asking in [false, true]) {
      testWidgets('closes with the list, under a letter opened over it, '
          '${asking ? 'while asking' : 'just open'}', (tester) async {
        repository.upcoming.add(message('a', 1));
        // Like the app's: home is rebuilt on the Inbox.
        final router = GoRouter(
          initialLocation: '/?tab=sealed',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, state) => Scaffold(
                body: state.uri.hasQuery
                    ? const UpcomingMessagesList()
                    : const Text('Inbox'),
              ),
              routes: [
                GoRoute(
                  path: 'messages/:id',
                  builder: (_, _) => Scaffold(
                    appBar: AppBar(),
                    body: const Text('Another letter'),
                  ),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: [
              messagesRepositoryProvider.overrideWithValue(repository),
              clockProvider.overrideWithValue(() => now),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await openSheet(tester);
        if (asking) {
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
        }

        router.go('/messages/b');
        await tester.pumpAndSettle();
        expect(find.text('Another letter'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Inbox'), findsOneWidget);
        expect(sheet, findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(repository.deleted, isEmpty);
      });
    }

    testWidgets('stays when the device is turned, and can still give', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({});
      final files = FakeLetterFileRepository();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(400, 1400);
      addTearDown(tester.view.reset);
      const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';
      repository.upcoming.addAll([
        for (var day = 1; day <= 6; day++) message('$day', day),
        message(id, 7),
      ]);
      repository.letters.add(
        LetterRow(
          id: id,
          body: 'For you',
          scheduledFor: DateTime(2030, 6, 7, 9),
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 12, 7),
        ),
      );
      await pump(
        tester,
        extra: [letterFileRepositoryProvider.overrideWithValue(files)],
      );
      await tester.pumpAndSettle();
      await openSheet(tester, 6);

      tester.view.physicalSize = const Size(1400, 400);
      await tester.pumpAndSettle();
      // The row itself is far below the screen.
      expect(find.text('Jun 7, 2030'), findsOneWidget);
      expect(inSheet('Jun 7, 2030'), findsOneWidget);

      await tester.ensureVisible(find.text('Give'));
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Alessio');
      await tester.ensureVisible(find.text('Share file'));
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();
      expect(files.shared, hasLength(1));
      expect(files.shareOrigin, const Rect.fromLTWH(0, 0, 1400, 400));
    });

    testWidgets('stays when its letter becomes the last, or stops being it', (
      tester,
    ) async {
      final later = message('b', 2);
      repository.upcoming.addAll([message('a', 1), later]);
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);

      repository.upcoming.remove(later);
      container(tester).invalidate(upcomingMessagesProvider);
      await tester.pumpAndSettle();
      expect(find.byType(HungOnThread), findsOneWidget);
      expect(inSheet('Jun 1, 2030'), findsOneWidget);

      repository.upcoming.add(later);
      container(tester).invalidate(upcomingMessagesProvider);
      await tester.pumpAndSettle();
      expect(find.byType(HungOnThread), findsNWidgets(2));
      expect(inSheet('Jun 1, 2030'), findsOneWidget);
    });

    testWidgets('stays, and still works, when another letter is gone', (
      tester,
    ) async {
      repository.upcoming.addAll([message('a', 1), message('b', 2)]);
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester, 1);
      repository.upcoming.removeAt(0);
      container(tester).invalidate(upcomingMessagesProvider);
      await tester.pumpAndSettle();

      expect(inSheet('Jun 2, 2030'), findsOneWidget);
      FlutterSecureStorage.setMockInitialValues({});
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();
      expect(find.text('Give this letter to someone'), findsOneWidget);
    });

    testWidgets('drops its actions when the letter becomes ready', (
      tester,
    ) async {
      now = DateTime(2030, 6, 1, 8, 59);
      repository.upcoming.add(message('a', 1));
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);
      expect(inSheet('Delete'), findsOneWidget);

      now = DateTime(2030, 6, 1, 9);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(inSheet('Opening soon'), findsOneWidget);
      expect(inSheet('Give'), findsNothing);
      expect(inSheet('Delete'), findsNothing);
    });

    testWidgets('looks at the time again when the app comes back', (
      tester,
    ) async {
      now = DateTime(2030, 5);
      repository.upcoming.add(message('a', 1));
      await pump(tester);
      await tester.pumpAndSettle();
      await openSheet(tester);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      now = DateTime(2030, 6, 2);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(inSheet('Opening soon'), findsOneWidget);
      expect(inSheet('Delete'), findsNothing);
    });

    testWidgets('comes up at once with animations off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      repository.upcoming.add(message('a', 1));
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(HungLetter));
      await tester.pump();
      await tester.pump();
      final top = tester.getTopLeft(sheet).dy;
      expect(top, lessThan(600));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(sheet).dy, top);
    });

    for (final locale in AppLocalizations.supportedLocales) {
      testWidgets('with long names fits large text, $locale', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        // 40 characters, the most a name can have, with nowhere to break.
        final longName = 'W' * 40;
        ScheduledMessage from(String id, int day, {bool inCapsule = false}) =>
            ScheduledMessage(
              id: id,
              scheduledFor: DateTime(2030, 6, 1, 9),
              timezone: 'Europe/Rome',
              createdAt: DateTime(2029, 12, day),
              sender: longName,
              capsule: inCapsule ? (id: 'capsule', name: longName) : null,
            );

        for (final (letters, last) in [
          ([from('received', 24)], l10n.sealedWrittenBy),
          (
            [
              from('a', 24, inCapsule: true),
              from('b', 25, inCapsule: true),
            ],
            l10n.sealedWrittenOn,
          ),
        ]) {
          await tester.pumpWidget(const SizedBox());
          repository.upcoming
            ..clear()
            ..addAll(letters);
          await pump(tester, locale: locale, theme: appTheme);
          await tester.pumpAndSettle();
          await openSheet(tester);

          expect(tester.takeException(), isNull);
          expect(find.text(last), findsOneWidget);
          final (_, value) = details(tester).last;
          final width = tester.getRect(find.text(value).last);
          expect(width.left, greaterThanOrEqualTo(0));
          expect(width.right, lessThanOrEqualTo(320));
        }
      });

      for (final theme in [appTheme, appDarkTheme]) {
        testWidgets('works with a screen reader and fits large text, $locale, '
            '${theme.brightness.name}', (tester) async {
          final semantics = tester.ensureSemantics();
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = const Size(320, 640);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final l10n = lookupAppLocalizations(locale);
          repository.upcoming.add(message('a', 1));
          await pump(tester, locale: locale, theme: theme);
          await tester.pumpAndSettle();
          final opens = MaterialLocalizations.of(
            tester.element(find.byType(UpcomingMessagesList)),
          ).formatShortDate(DateTime(2030, 6, 1));

          tester.semantics.tap(
            find.semantics.byLabel(RegExp(RegExp.escape(opens))),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.semantics.byLabel(RegExp('^${l10n.sealedOn}\n')),
            findsOne,
          );
          // The scarf fits and is silent.
          final scarf = find.byType(GrowingScarf);
          expect(tester.getSize(scarf).width, greaterThan(150));
          expect(tester.getRect(scarf).right, lessThan(320));
          expect(
            find.descendant(of: scarf, matching: find.byType(ExcludeSemantics)),
            findsOneWidget,
          );
          // It scrolls down to its last action.
          await tester.ensureVisible(find.text(l10n.commonDelete));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          tester.semantics.tap(find.semantics.byLabel(l10n.commonDelete));
          await tester.pumpAndSettle();
          expect(find.text(l10n.sealedDeleteTitle), findsOneWidget);
          tester.semantics.tap(find.semantics.byLabel(l10n.commonDelete));
          await tester.pumpAndSettle();
          expect(repository.deleted, ['a']);
          semantics.dispose();
        });
      }

      testWidgets('Open now fits large text with the longest note, $locale', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        final note = 'open me ' * 9 + 'when sad';
        repository.upcoming.add(
          ScheduledMessage(
            id: 'chosen',
            scheduledFor: null,
            openWhen: note,
            timezone: 'Europe/Rome',
            createdAt: DateTime(2029, 12, 24),
          ),
        );
        await pump(tester, locale: locale, theme: appTheme);
        await tester.pumpAndSettle();
        await openSheet(tester);

        expect(tester.takeException(), isNull);
        expect(inSheet(note), findsOneWidget);
        expect(find.text(l10n.sealedOpenContent), findsOneWidget);
        final button = find.semantics.byLabel(l10n.sealedOpenNow);
        expect(button, isSemantics(isButton: true, hasTapAction: true));
        await tester.ensureVisible(find.text(l10n.sealedOpenNow));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });
}
