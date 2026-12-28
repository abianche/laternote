import 'dart:async';

import 'package:drift/drift.dart' show Value;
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
import 'package:laternote/core/ui/sewn_label.dart';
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
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_letter_file_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  final now = DateTime(2030, 1, 1, 12);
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

  /// Taps the tab of the label of row [index].
  Future<void> pullLabel(WidgetTester tester, [int index = 0]) async {
    final tab = find.byTooltip(RegExp('^Details, ')).at(index);
    // A label that is out may have pushed it off the screen.
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
  }

  /// What the label that is out says.
  List<(String, String)> onLabel(WidgetTester tester) => tester
      .widgetList<SewnLabel>(find.byType(SewnLabel))
      .singleWhere((label) => label.open)
      .details;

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

  setUp(() => repository = FakeMessagesRepository());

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

    expect(find.textContaining('Tap the button below'), findsOneWidget);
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
    // The rest is on the label.
    expect(find.text('Opens'), findsNothing);
    expect(find.text('Sealed on'), findsNothing);

    await pullLabel(tester, 1);
    expect(onLabel(tester), [
      ('Opens', 'at 9:00 AM'),
      ('Sealed on', 'Dec 24, 2029'),
    ]);

    await pullLabel(tester);
    expect(onLabel(tester), [
      ('Opens', 'Jan 1, 2030 at 11:59 AM'),
      ('Sealed on', 'Nov 2, 2029'),
    ]);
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

    testWidgets('is large, once, and keeps its label', (tester) async {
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

      await pullLabel(tester);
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
      expect(letters.map((l) => l.days), [0, 5, 90, 1001, 0]);
      expect(letters.map((l) => l.above), [
        null,
        ThreadSpot.middle,
        ThreadSpot.right,
        ThreadSpot.left,
        ThreadSpot.right,
      ]);
      expect(letters.map((l) => l.last), [false, false, false, false, true]);

      // Each lower than the one before, and the undated one last.
      final tops = [
        for (final text in [
          'today',
          'Opening soon',
          'Jan 6, 2030',
          'Apr 6, 2030',
          'Party',
          'Jan 1, 2033',
          'Note chosen',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(find.byType(SafetyPin), findsOneWidget);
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
      expect(find.byType(SafetyPin), findsNWidgets(2));
      await tester.tap(find.text('Note b'));
      await tester.pumpAndSettle();
      expect(find.text('Open this letter now?'), findsOneWidget);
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
              startNode: find.semantics.byLabel(l10n.sealedToday),
            ))
              node.label.isEmpty ? node.tooltip : node.label,
          ],
          [
            l10n.sealedToday,
            allOf(contains(l10n.sealedNext), contains(first)),
            l10n.sealedDetails(first),
            contains(second),
            l10n.sealedDetails(second),
            allOf(contains('Party'), contains(l10n.inboxGroupCount(2))),
            l10n.sealedDetails('Party'),
            contains('Note chosen'),
            l10n.sealedDetails('Note chosen'),
          ],
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        tester.semantics.tap(find.semantics.byLabel(RegExp('Note chosen')));
        await tester.pumpAndSettle();
        expect(find.text(l10n.sealedOpenTitle), findsOneWidget);
        semantics.dispose();
      });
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

    await pullLabel(tester);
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

    expect(find.textContaining('Tap the button below'), findsOneWidget);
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
      await pullLabel(tester, 1);
      expect(find.text('Give'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await pullLabel(tester);
      expect(find.text('Sealed on'), findsOneWidget);
      expect(find.text('Give'), findsNothing);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('cancel keeps the message', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await pullLabel(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this sealed message?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.text('Jun 1, 2030'), findsOneWidget);
    });

    testWidgets('confirming removes it from the list', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await pullLabel(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['m1']);
      expect(find.text('Message deleted.'), findsOneWidget);
      expect(find.textContaining('Tap the button below'), findsOneWidget);
    });

    testWidgets('a failed delete is explained', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();
      await pullLabel(tester);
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
      await pullLabel(tester);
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
      await pullLabel(tester);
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
      await pullLabel(tester);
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

      await pullLabel(tester);
      await tester.tap(find.text('Give'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Ale'), findsOneWidget);
    });

    Future<void> showCodeAs(WidgetTester tester, String name) async {
      await pullLabel(tester);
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

      await pullLabel(tester);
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
      await pullLabel(tester);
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
      expect(find.text('tap to open'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^in ')), findsNothing);

      // The label doesn't open the letter.
      await pullLabel(tester);
      expect(find.text('Open this letter now?'), findsNothing);
      expect(onLabel(tester), [
        ('Opens', 'when you choose'),
        ('Sealed on', 'Dec 24, 2029'),
      ]);
      expect(find.text('Give'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('cancelling the confirmation keeps it sealed', (
      tester,
    ) async {
      await pumpRouted(tester);
      await tester.tap(find.text('Open when you feel sad'));
      await tester.pumpAndSettle();

      expect(find.text('Open this letter now?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.openedNow, isEmpty);
      expect(find.text('Open when you feel sad'), findsOneWidget);
    });

    testWidgets('confirming opens it and shows the letter', (tester) async {
      await pumpRouted(tester);
      await tester.tap(find.text('Open when you feel sad'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Open'));
      await tester.pumpAndSettle();

      expect(repository.openedNow, ['chosen']);
      expect(repository.upcoming, isEmpty);
      expect(find.text('Letter chosen'), findsOneWidget);
    });

    testWidgets('a failed open says so and stays', (tester) async {
      await pumpRouted(tester);
      repository.error = const UnexpectedError();
      await tester.tap(find.text('Open when you feel sad'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Open'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Letter chosen'), findsNothing);
    });

    testWidgets('a dated letter does not open on a tap', (tester) async {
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
      await tester.tap(find.text('Jun 1, 2030'));
      await tester.pumpAndSettle();

      expect(find.text('Open this letter now?'), findsNothing);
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
    await pullLabel(tester);
    expect(onLabel(tester), [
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

      await pullLabel(tester);
      expect(onLabel(tester), [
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
      await pullLabel(tester);

      expect(onLabel(tester).last, ('Written on', 'Dec 24, 2029'));
    });

    testWidgets('opening soon has no actions', (tester) async {
      repository.upcoming.add(
        guest('Bob', DateTime(2029, 12, 24), at: now),
      );
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('1 letter\nOpening soon'), findsOneWidget);
      await pullLabel(tester);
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

    testWidgets('is on the label, with the time left still on the row', (
      tester,
    ) async {
      repository.upcoming.add(
        letter('a', DateTime(2030, 1, 3, 12), DateTime(2029, 12, 30, 12)),
      );
      await pump(tester);
      await tester.pumpAndSettle();
      expect(find.byType(GrowingScarf), findsNothing);

      await pullLabel(tester);
      expect(scarf(tester).wait.knitted, 0.5);
      expect(find.text('in 2 days'), findsOneWidget);
    });

    testWidgets('is finished when opening soon', (tester) async {
      repository.upcoming.add(letter('a', now, DateTime(2029, 12, 30)));
      await pump(tester);
      await tester.pumpAndSettle();
      await pullLabel(tester);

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
      await pullLabel(tester);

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
        await pullLabel(tester, row);
        expect(find.text('Opens'), findsOneWidget);
        expect(find.byType(GrowingScarf), findsNothing);
      }
    });
  });

  group('the label', () {
    ScheduledMessage message(String id, int day) => ScheduledMessage(
      id: id,
      scheduledFor: DateTime(2030, 6, day, 9),
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, day),
    );

    testWidgets('of a second letter closes the first', (tester) async {
      repository.upcoming.addAll([message('a', 1), message('b', 2)]);
      await pump(tester);
      await tester.pumpAndSettle();

      await pullLabel(tester);
      expect(find.text('Dec 1, 2029'), findsOneWidget);

      await pullLabel(tester, 1);
      expect(find.text('Dec 1, 2029'), findsNothing);
      expect(find.text('Dec 2, 2029'), findsOneWidget);

      await pullLabel(tester, 1);
      expect(find.text('Dec 2, 2029'), findsNothing);
    });

    testWidgets('can be pulled out again, or go, while it closes', (
      tester,
    ) async {
      repository.upcoming.add(message('a', 1));
      await pump(tester);
      await tester.pumpAndSettle();
      await pullLabel(tester);

      Future<void> startClosing() async {
        await tester.tap(find.byTooltip(RegExp('^Details, ')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }

      await startClosing();
      await pullLabel(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Dec 1, 2029'), findsOneWidget);

      await startClosing();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('comes out at once with animations off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      repository.upcoming.add(message('a', 1));
      await pump(tester);
      await tester.pumpAndSettle();
      final closed = tester.getSize(find.byType(SewnLabel)).height;

      await tester.tap(find.byTooltip(RegExp('^Details, ')));
      await tester.pump();
      final open = tester.getSize(find.byType(SewnLabel)).height;
      expect(open, greaterThan(closed));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SewnLabel)).height, open);
    });

    testWidgets('of the last row scrolls into view', (
      tester,
    ) async {
      repository.upcoming.addAll([
        for (var day = 1; day <= 12; day++) message('$day', day),
      ]);
      await pump(tester);
      await tester.pumpAndSettle();
      final last = find.byKey(const ValueKey('12'));
      await tester.scrollUntilVisible(last, 200);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: last,
          matching: find.byTooltip(RegExp('^Details, ')),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('Delete')).dy,
        lessThanOrEqualTo(600),
      );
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
          final tab = find.byTooltip(
            RegExp('^${RegExp.escape(l10n.sealedDetails(''))}'),
          );
          await tester.ensureVisible(tab);
          await tester.pumpAndSettle();
          await tester.tap(tab);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text(last), findsOneWidget);
          final (_, value) = onLabel(tester).last;
          final width = tester.getRect(find.text(value).last);
          expect(width.left, greaterThanOrEqualTo(0));
          expect(width.right, lessThanOrEqualTo(320));
        }
      });

      testWidgets('works with a screen reader and fits large text, $locale', (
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
        repository.upcoming.add(message('a', 1));
        await pump(tester, locale: locale, theme: appTheme);
        await tester.pumpAndSettle();
        final opens = MaterialLocalizations.of(
          tester.element(find.byType(UpcomingMessagesList)),
        ).formatShortDate(DateTime(2030, 6, 1));

        final tab = find.semantics.byPredicate(
          (node) => node.tooltip == l10n.sealedDetails(opens),
        );
        expect(
          tab,
          isSemantics(
            isButton: true,
            hasTapAction: true,
            hasExpandedState: true,
            isExpanded: false,
          ),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        tester.semantics.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tab,
          isSemantics(hasExpandedState: true, isExpanded: true),
        );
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
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        tester.semantics.tap(find.semantics.byLabel(l10n.commonDelete));
        await tester.pumpAndSettle();
        expect(find.text(l10n.sealedDeleteTitle), findsOneWidget);
        tester.semantics.tap(find.semantics.byLabel(l10n.commonDelete));
        await tester.pumpAndSettle();
        expect(repository.deleted, ['a']);
        semantics.dispose();
      });
    }
  });
}
