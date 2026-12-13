// The app on each screenshot screen, with fixed sample letters, draft, date and
// time kept in memory: nothing is read from or written to the device's storage.
import 'dart:typed_data';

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

/// The screenshots, in store order: file name, route and whether the device is
/// in dark mode. Review comes after compose, which loads the draft it shows.
final Map<String, ({String route, bool dark})> sampleScreens = {
  '1-message': (route: Routes.message('year'), dark: false),
  '2-compose': (route: Routes.compose, dark: false),
  '3-review': (route: Routes.composeReview, dark: false),
  '4-sealed': (route: Routes.sealed, dark: false),
  '5-inbox': (route: Routes.home, dark: false),
  '6-dark': (route: Routes.sealed, dark: true),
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

const _messagePlace = {
  'en': 'On the balcony, Bologna',
  'it': 'Sul balcone, Bologna',
};

const _draftPlace = {'en': 'Grandma’s kitchen', 'it': 'La cucina della nonna'};

const _sender = {'en': 'Grandma', 'it': 'Nonna'};

const _openWhen = {
  'en': 'Open when you miss home',
  'it': 'Apri quando ti manca casa',
};

List<LetterRow> _letters(String language) {
  LetterRow letter(
    String id,
    DateTime written,
    DateTime? opens, {
    bool read = false,
    String? place,
    Uint8List? audio,
    String? sender,
    String? openWhen,
  }) => LetterRow(
    id: id,
    // Only the 'year' letter's text is ever on screen.
    body: _message[language]!,
    scheduledFor: opens,
    timezone: 'Europe/Rome',
    createdAt: written,
    openedAt: read ? opens : null,
    place: place,
    audio: audio,
    sender: sender,
    openWhen: openWhen,
  );

  return [
    // Inbox.
    letter('new', DateTime(2026, 6, 1), DateTime(2026, 11, 27, 9)),
    letter(
      'year',
      DateTime(2025, 11, 28),
      DateTime(2026, 11, 25, 9),
      read: true,
      place: _messagePlace[language],
      // Never played, so its content doesn't matter.
      audio: Uint8List(1),
    ),
    letter(
      'summer',
      DateTime(2026, 3, 14),
      DateTime(2026, 8, 20, 9),
      read: true,
    ),
    letter(
      'older',
      DateTime(2024, 10, 24),
      DateTime(2026, 10, 24, 9),
      read: true,
    ),
    letter(
      'oldest',
      DateTime(2024, 5, 2),
      DateTime(2025, 5, 2, 9),
      read: true,
    ),
    // Sealed.
    letter('soon', DateTime(2026, 11, 8), DateTime(2026, 12, 10, 9)),
    letter(
      'received',
      DateTime(2026, 9, 29),
      DateTime(2027, 5, 5, 18),
      sender: _sender[language],
    ),
    letter(
      'chosen',
      DateTime(2026, 11, 23),
      null,
      openWhen: _openWhen[language],
    ),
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
      place: _draftPlace[language],
    );
  final notifications = FakeLocalNotificationsRepository();
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      clockProvider.overrideWithValue(() => sampleNow),
      deviceTimezoneProvider.overrideWithValue(const AsyncData('Europe/Rome')),
      draftRepositoryProvider.overrideWithValue(drafts),
      // Only the current year starts open; 2024 stays closed.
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
