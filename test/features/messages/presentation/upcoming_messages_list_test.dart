import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/data/giver_name_repository.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/application/upcoming_messages.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/messages/presentation/envelope_tile.dart';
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
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
        ...extra,
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: UpcomingMessagesList()),
      ),
    ),
  );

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

  testWidgets('empty list points to New message', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Tap New message'), findsOneWidget);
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

    expect(
      find.text('Opens Saturday, June 1, 2030 at 9:00 AM'),
      findsOneWidget,
    );
    expect(find.text('Sealed on Dec 24, 2029'), findsOneWidget);
    // Only the one still waiting counts down.
    expect(find.text('in 4 months, 30 days'), findsOneWidget);
    expect(find.textContaining('in '), findsOneWidget);
    expect(find.text('Opening soon'), findsOneWidget);
    expect(find.text('Sealed on Nov 2, 2029'), findsOneWidget);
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

    expect(
      find.text('Opens Saturday, June 1, 2030 at 9:00 AM'),
      findsOneWidget,
    );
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

    expect(find.textContaining('Tap New message'), findsOneWidget);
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

      expect(find.byTooltip('Delete'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(EnvelopeTile, 'Opening soon'),
          matching: find.byTooltip('Delete'),
        ),
        findsNothing,
      );
    });

    testWidgets('cancel keeps the message', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this sealed message?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.textContaining('Opens'), findsOneWidget);
    });

    testWidgets('confirming removes it from the list', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['m1']);
      expect(find.text('Message deleted.'), findsOneWidget);
      expect(find.textContaining('Tap New message'), findsOneWidget);
    });

    testWidgets('a failed delete is explained', (tester) async {
      repository.upcoming.add(message('m1', DateTime(2030, 6, 1, 9)));
      await pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();

      repository.deleteGate = Completer<void>();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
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
      await tester.tap(find.byTooltip('Give to someone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), name);
      await tester.tap(find.text('Share file'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks who it is from and shares a letter file', (
      tester,
    ) async {
      await pumpGiving(tester);
      await tester.tap(find.byTooltip('Give to someone'));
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
      await tester.tap(find.byTooltip('Give to someone'));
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
      expect(find.textContaining('Opens'), findsOneWidget);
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

      await tester.tap(find.byTooltip('Give to someone'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Ale'), findsOneWidget);
    });

    Future<void> showCodeAs(WidgetTester tester, String name) async {
      await tester.tap(find.byTooltip('Give to someone'));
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

      await tester.tap(find.byTooltip('Give to someone'));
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
      await tester.tap(find.byTooltip('Give to someone'));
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
      expect(find.textContaining('Opens'), findsNothing);
      expect(find.textContaining(RegExp(r'^in ')), findsNothing);
      expect(find.byTooltip('Give to someone'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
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
      await tester.tap(find.textContaining('Opens'));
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

    expect(find.text('From Alessio, sealed on Dec 24, 2029'), findsOneWidget);
    expect(find.byTooltip('Give to someone'), findsNothing);
    expect(find.byTooltip('Delete'), findsOneWidget);
  });
}
