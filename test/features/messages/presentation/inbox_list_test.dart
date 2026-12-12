import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/envelope_tile.dart';
import 'package:laternote/features/messages/presentation/inbox_list.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_inbox_grouping_repository.dart';
import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;
  late FakeInboxGroupingRepository grouping;

  Future<void> pump(
    WidgetTester tester, {
    List<Override> extra = const [],
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        inboxGroupingRepositoryProvider.overrideWithValue(grouping),
        localNotificationsRepositoryProvider.overrideWithValue(
          FakeLocalNotificationsRepository(),
        ),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
        ...extra,
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: InboxList()),
            ),
            GoRoute(
              path: '/messages/:id',
              builder: (_, state) =>
                  Text('Opened ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ),
    ),
  );

  setUp(() {
    repository = FakeMessagesRepository();
    grouping = FakeInboxGroupingRepository();
  });

  testWidgets('shows progress while loading', (tester) async {
    await pump(
      tester,
      extra: [
        availableMessagesProvider.overrideWith(
          (_) => Completer<List<InboxItem>>().future,
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading your inbox…'), findsOneWidget);
  });

  testWidgets('an empty inbox explains when messages arrive', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  testWidgets('lists new messages before read ones, dates only', (
    tester,
  ) async {
    repository.available.addAll([
      released('read', openedAt: DateTime(2030, 1, 5)),
      AvailableMessage(
        id: 'new',
        body: 'secret text',
        scheduledFor: DateTime(2030, 3, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 7, 4),
        openedAt: null,
      ),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    final newHeader = tester.getTopLeft(find.text('New')).dy;
    final readHeader = tester.getTopLeft(find.text('Read')).dy;
    final newItem = tester.getTopLeft(find.text('Arrived Mar 1, 2030')).dy;
    final readItem = tester.getTopLeft(find.text('Arrived Jan 1, 2030')).dy;
    expect(newHeader, lessThan(newItem));
    expect(newItem, lessThan(readHeader));
    expect(readHeader, lessThan(readItem));
    expect(find.text('Written on Jul 4, 2029'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
  });

  testWidgets('only read messages show no New section', (tester) async {
    repository.available.add(released('read', openedAt: DateTime(2030, 1, 5)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('New'), findsNothing);
    expect(find.text('Read'), findsOneWidget);
  });

  testWidgets('a letter opened when chosen says Opened, not Arrived', (
    tester,
  ) async {
    repository.available.add(
      AvailableMessage(
        id: 'chosen',
        body: 'secret text',
        scheduledFor: DateTime(2030, 3, 1, 9),
        openWhen: 'Open when you feel sad',
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 7, 4),
        openedAt: null,
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Opened Mar 1, 2030'), findsOneWidget);
    expect(find.textContaining('Arrived'), findsNothing);
    expect(find.textContaining('feel sad'), findsNothing);
  });

  testWidgets('tapping a message opens it', (tester) async {
    repository.available.add(released('m1'));
    await pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arrived Jan 1, 2030'));
    await tester.pumpAndSettle();

    expect(find.text('Opened m1'), findsOneWidget);
  });

  testWidgets('an error offers retry', (tester) async {
    repository.error = const UnexpectedError();
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  group('groups', () {
    /// Pins "now" to mid-2030.
    final in2030 = clockProvider.overrideWithValue(() => DateTime(2030, 6, 1));

    AvailableMessage read(
      String id, {
      required DateTime written,
      DateTime? opened,
      String? place,
    }) => AvailableMessage(
      id: id,
      body: 'Body of $id',
      scheduledFor: opened ?? DateTime(2030, 1, 1, 9),
      timezone: 'Europe/Rome',
      createdAt: written,
      openedAt: opened ?? DateTime(2030, 1, 1, 9),
      place: place,
    );

    setUp(
      () => repository.available.addAll([
        read('this', written: DateTime(2030, 1, 2), place: 'Rome'),
        read('last', written: DateTime(2029, 4, 3)),
        read('last2', written: DateTime(2029, 5, 3), place: 'rome'),
      ]),
    );

    testWidgets('by year written, this year open and older ones closed', (
      tester,
    ) async {
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      expect(find.text('2030'), findsOneWidget);
      expect(find.text('1 letter'), findsOneWidget);
      expect(find.text('2029'), findsOneWidget);
      expect(find.text('2 letters'), findsOneWidget);
      expect(find.text('Written on Jan 2, 2030'), findsOneWidget);
      expect(find.text('Written on Apr 3, 2029'), findsNothing);
    });

    testWidgets('a header opens and closes its group, and remembers it', (
      tester,
    ) async {
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      await tester.tap(find.text('2029'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2030'));
      await tester.pumpAndSettle();

      expect(find.text('Written on Apr 3, 2029'), findsOneWidget);
      expect(find.text('Written on Jan 2, 2030'), findsNothing);
      expect(grouping.expanded, {'written:2029': true, 'written:2030': false});

      // A restart on the same device.
      await tester.pumpWidget(const SizedBox());
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      expect(find.text('Written on Apr 3, 2029'), findsOneWidget);
      expect(find.text('Written on Jan 2, 2030'), findsNothing);
    });

    testWidgets('a header that cannot be saved still toggles, and says so', (
      tester,
    ) async {
      grouping.failSave = true;
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      await tester.tap(find.text('2029'));
      await tester.pumpAndSettle();

      expect(find.text('Written on Apr 3, 2029'), findsOneWidget);
      expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);
    });

    testWidgets('headers are headings with their count and state', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('2030')),
        isSemantics(
          label: '2030\n1 letter',
          isHeader: true,
          isButton: true,
          hasExpandedState: true,
          isExpanded: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('2029')),
        isSemantics(
          label: '2029\n2 letters',
          isHeader: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('switches to places, with one group for no place', (
      tester,
    ) async {
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Group letters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('By place'));
      await tester.pumpAndSettle();

      expect(grouping.grouping, InboxGrouping.place);
      expect(find.text('2030'), findsNothing);
      // Both written in Rome; the newest names it.
      expect(find.text('Rome'), findsOneWidget);
      expect(find.text('2 letters'), findsOneWidget);
      expect(find.text('No place'), findsOneWidget);
    });

    testWidgets('switches to year opened', (tester) async {
      repository.available.add(
        read('early', written: DateTime(2020), opened: DateTime(2028, 3, 3)),
      );
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Group letters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('By year opened'));
      await tester.pumpAndSettle();

      expect(find.text('2030'), findsOneWidget);
      expect(find.text('3 letters'), findsOneWidget);
      expect(find.text('2028'), findsOneWidget);
      expect(find.text('2020'), findsNothing);
    });

    testWidgets('a long year is split into months', (tester) async {
      repository.available.addAll([
        for (var i = 0; i < 21; i++)
          read('m$i', written: DateTime(2030, 1 + i % 2, 1 + i)),
      ]);
      await pump(tester, extra: [in2030]);
      await tester.pumpAndSettle();

      expect(find.text('February 2030'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('February 2030')).dy,
        lessThan(tester.getTopLeft(find.text('Written on Feb 20, 2030')).dy),
      );
    });

    testWidgets('500 letters build lazily, without their text or images', (
      tester,
    ) async {
      repository.available
        ..clear()
        ..addAll([
          for (var i = 0; i < 500; i++)
            released(
              'r$i',
              openedAt: DateTime(2030, 1, 5),
              image: Uint8List(1),
            ),
        ]);
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('500 letters'), findsOneWidget);
      final built = find
          .byType(EnvelopeTile, skipOffstage: false)
          .evaluate()
          .length;
      expect(built, inExclusiveRange(1, 50));
      expect(repository.getCalls, 0);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('delete', () {
    setUp(
      () => repository.available.addAll([
        released('read', openedAt: DateTime(2030, 1, 5)),
        AvailableMessage(
          id: 'new',
          body: 'Unread',
          scheduledFor: DateTime(2030, 3, 1, 9),
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 7, 4),
          openedAt: null,
        ),
      ]),
    );

    Future<void> tapDelete(WidgetTester tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
    }

    testWidgets('only read messages offer it', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete'), findsOneWidget);
      final button = tester.getTopLeft(find.byTooltip('Delete')).dy;
      expect(
        button,
        greaterThan(tester.getTopLeft(find.text('Read')).dy),
      );
    });

    testWidgets('deletes a read message once confirmed', (tester) async {
      await tapDelete(tester);
      expect(find.text('Delete this letter?'), findsOneWidget);
      expect(find.textContaining("can't be undone"), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['read']);
      expect(find.text('Letter deleted.'), findsOneWidget);
      expect(find.text('Read'), findsNothing);
      expect(find.text('Arrived Mar 1, 2030'), findsOneWidget);
    });

    testWidgets('cancel keeps the message', (tester) async {
      await tapDelete(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.text('Arrived Jan 1, 2030'), findsOneWidget);
    });

    testWidgets('a failure keeps the message and says why', (tester) async {
      await tapDelete(tester);
      repository.deleteOpenedError = const ValidationError(
        ValidationProblem.notOpenedYet,
      );

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(
        find.text(AppLocalizationsEn().validationNotOpenedYet),
        findsOneWidget,
      );
      expect(find.text('Arrived Jan 1, 2030'), findsOneWidget);
    });
  });

  testWidgets('a received letter shows its sender, never its place', (
    tester,
  ) async {
    repository.available.addAll([
      released('gift', sender: 'Alessio', place: 'Turin'),
      released('mine'),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('From Alessio, written on Jun 1, 2029'), findsOneWidget);
    expect(find.text('Written on Jun 1, 2029'), findsOneWidget);
    expect(find.textContaining('Turin'), findsNothing);
  });
}
