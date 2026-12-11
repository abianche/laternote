// The app on each screenshot screen, with fixed sample letters, draft, date and
// time kept in memory: nothing is read from or written to the device's storage.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/app.dart';
import 'package:laternote/app/router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/features/messages/fake_draft_repository.dart';
import '../../test/features/messages/fake_inbox_grouping_repository.dart';
import '../../test/features/notifications/fake_local_notifications_repository.dart';
import '../../test/features/settings/fake_appearance_repository.dart';
import '../../test/features/tutorial/fake_tutorial_repository.dart';

/// What the device's status bar shows too.
final sampleNow = DateTime(2026, 11, 28, 9, 41);

/// The screenshots, in store order: file name and route.
final sampleScreens = {
  '1-inbox': Routes.home,
  '2-message': Routes.message('year'),
  '3-compose': Routes.compose,
  '4-sealed': Routes.sealed,
};

const _message = {
  'en': '''
Dear future me,

Right now you are nervous about the new job. I hope you found your people, and that you still take the long way home when the evening is nice.

Be proud of how far you came.

With love,
me, a year ago''',
  'it': '''
Caro me del futuro,

in questo momento il nuovo lavoro ti agita. Spero che tu abbia trovato le persone giuste e che, nelle sere belle, torni ancora a casa dalla strada più lunga.

Guarda quanta strada hai fatto.

Con affetto,
io, un anno fa''',
};

const _draft = {
  'en': '''
Hi, future me,

did you finally learn to make fresh pasta? Tell me you kept Sunday mornings slow.''',
  'it': '''
Ciao, futuro me,

hai imparato finalmente a fare la pasta fresca? Dimmi che le domeniche mattina sono ancora lente.''',
};

List<LetterRow> _letters(String language) {
  LetterRow letter(
    String id,
    DateTime written,
    DateTime opens, {
    bool read = false,
  }) => LetterRow(
    id: id,
    // Only the 'year' letter's text is ever on screen.
    body: _message[language]!,
    scheduledFor: opens,
    timezone: 'Europe/Rome',
    createdAt: written,
    openedAt: read ? opens : null,
  );

  return [
    // Inbox.
    letter('new', DateTime(2026, 6, 1), DateTime(2026, 11, 27, 9)),
    letter(
      'year',
      DateTime(2025, 11, 28),
      DateTime(2026, 11, 25, 9),
      read: true,
    ),
    letter(
      'older',
      DateTime(2025, 10, 24),
      DateTime(2026, 10, 24, 9),
      read: true,
    ),
    // Sealed.
    letter('soon', DateTime(2026, 11, 8), DateTime(2026, 12, 10, 9)),
    letter('spring', DateTime(2026, 9, 29), DateTime(2027, 5, 5, 18)),
    letter('later', DateTime(2026, 11, 23), DateTime(2028, 11, 27, 9)),
  ];
}

/// A fresh app in [language] ('en' or 'it'), which the device locale must
/// match. Show [app], move with [router], then [close] it.
Future<({Widget app, GoRouter router, Future<void> Function() close})>
sampleApp(
  String language,
) async {
  final database = AppDatabase(NativeDatabase.memory());
  final drafts = FakeDraftRepository()
    ..stored = (
      body: _draft[language]!,
      deliverAt: DateTime(2027, 11, 28, 9),
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
  final notifications = FakeLocalNotificationsRepository();
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      clockProvider.overrideWithValue(() => sampleNow),
      deviceTimezoneProvider.overrideWithValue(const AsyncData('Europe/Rome')),
      draftRepositoryProvider.overrideWithValue(drafts),
      // Opened sample letters were written last year, which starts collapsed.
      inboxGroupingRepositoryProvider.overrideWithValue(
        FakeInboxGroupingRepository(expanded: {'written:2025': true}),
      ),
      tutorialRepositoryProvider.overrideWithValue(
        FakeTutorialRepository(seen: true),
      ),
      appearanceRepositoryProvider.overrideWithValue(
        FakeAppearanceRepository(),
      ),
      localNotificationsRepositoryProvider.overrideWithValue(notifications),
    ],
  );
  await container
      .read(messagesRepositoryProvider)
      .importLetters(_letters(language));
  return (
    app: UncontrolledProviderScope(
      key: UniqueKey(),
      container: container,
      child: const LaternoteApp(),
    ),
    router: container.read(routerProvider),
    close: () async {
      container.dispose();
      await notifications.close();
      await database.close();
    },
  );
}
