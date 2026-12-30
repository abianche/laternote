// The app on each screenshot screen, with fixed sample letters, draft, date and
// time kept in memory: nothing is read from or written to the device's storage.
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/app.dart';
import 'package:laternote/app/router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/core/ui/date_patch.dart';
import 'package:laternote/core/ui/sew_to_seal.dart';
import 'package:laternote/core/ui/thread_of_time.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/application/voice_controllers.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/opened_files_repository.dart';
import 'package:laternote/features/messages/presentation/envelope_tile.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/settings/data/appearance_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/core/ui/sew.dart';
import '../../test/features/app_lock/fake_app_lock_repository.dart';
import '../../test/features/messages/fake_draft_repository.dart';
import '../../test/features/messages/fake_inbox_grouping_repository.dart';
import '../../test/features/messages/fake_opened_files_repository.dart';
import '../../test/features/notifications/fake_local_notifications_repository.dart';
import '../../test/features/settings/fake_appearance_repository.dart';
import '../../test/features/tutorial/fake_tutorial_repository.dart';

/// What the device's status bar shows too.
final sampleNow = DateTime(2026, 11, 28, 9, 41);

/// A screenshot's route, whether the device is in dark mode, and what to do on
/// the screen before it is taken.
typedef SampleScreen = ({
  String route,
  bool dark,
  FutureOr<void> Function(WidgetTester tester)? arrange,
});

/// The screenshots, in store order, by file name. The first three are what the
/// App Store shows in search.
final Map<String, SampleScreen> sampleScreens = {
  '1-reply': (route: Routes.message('replied'), dark: false, arrange: null),
  '2-sealed': (
    route: Routes.sealed,
    dark: false,
    arrange: (tester) => _scrollTo(tester, find.byType(ThreadStart)),
  ),
  '3-inbox': (
    route: Routes.home,
    dark: false,
    arrange: (tester) => _scrollTo(tester, find.byType(EnvelopeGroupHeader)),
  ),
  '4-compose': (
    route: Routes.compose,
    dark: false,
    arrange: (tester) => tester.tap(find.byIcon(Icons.mic_none)),
  ),
  '5-date': (
    route: Routes.composeReview,
    dark: false,
    arrange: (tester) => tester.tap(find.byType(DatePatch)),
  ),
  '6-seal': (
    route: Routes.composeReview,
    dark: false,
    arrange: (tester) => _sew(tester, 0.6),
  ),
  '7-capsule': (
    route: Routes.openedCapsule(_wedding),
    dark: false,
    arrange: null,
  ),
  '8-dark': (
    route: Routes.sealed,
    dark: true,
    arrange: (tester) => tester.tap(find.byType(HungLetter).first),
  ),
};

/// On a phone, which has no room for what is above it too, scrolls [target] to
/// the top of its list.
void _scrollTo(WidgetTester tester, Finder target) {
  final element = tester.element(target);
  if (MediaQuery.sizeOf(element).shortestSide >= 600) return;
  unawaited(
    Scrollable.of(
      element,
      axis: Axis.vertical,
    ).position.ensureVisible(element.renderObject!),
  );
}

/// Leaves the needle [share] of the way across. Calls the strip itself, because
/// on a device the test draws a cross under a finger it holds down.
void _sew(WidgetTester tester, double share) {
  final travel = SewToSeal.travel(tester.getSize(sewingStrip).width);
  tester.widget<GestureDetector>(sewingStrip)
    ..onHorizontalDragStart!(DragStartDetails())
    ..onHorizontalDragUpdate!(
      DragUpdateDetails(
        globalPosition: Offset.zero,
        delta: Offset(travel * share, 0),
      ),
    );
}

// Short, so the reply fits below it on the shortest screenshot.
const _repliedMessage = {
  'en': '''
Dear future me,

I just planted a lemon tree. I have no idea what I am doing. Did it survive?''',
  'it': '''
Caro me del futuro,

ho appena piantato un limone. Non so proprio cosa sto facendo. È sopravvissuto?''',
};

const _replyText = {
  'en': '''
Dear past me,

it did! Three lemons this summer. You worried for nothing.''',
  'it': '''
Ciao, passato me,

sì! Tre limoni quest’estate. Ti preoccupavi per niente.''',
};

const _wedding = 'wedding';

const _capsuleName = {
  'en': 'Anna and Luca’s wedding',
  'it': 'Matrimonio di Anna e Luca',
};

const _guests = {
  'en': ['Grandma', 'Marco', 'Sofia', 'Uncle Pete', 'Giulia', 'Tom'],
  'it': ['Nonna', 'Marco', 'Sofia', 'Zio Piero', 'Giulia', 'Tommaso'],
};

const _draft = {
  'en': '''
Hi, future me,

did you finally learn to make fresh pasta? Tell me you kept Sunday mornings slow.''',
  'it': '''
Ciao, futuro me,

hai imparato finalmente a fare la pasta fresca? Dimmi che le domeniche mattina sono ancora lente.''',
};

const _repliedPlace = {
  'en': 'On the balcony, Bologna',
  'it': 'Sul balcone, Bologna',
};

const _draftPlace = {'en': 'Grandma’s kitchen', 'it': 'La cucina della nonna'};

const _sender = {'en': 'Grandma', 'it': 'Nonna'};

const _openWhen = {
  'en': [
    'Open when you miss home',
    'Open after a bad day',
    'Open on a rainy Sunday',
    'Open when you need a hug',
  ],
  'it': [
    'Quando ti manca casa',
    'Dopo una brutta giornata',
    'Una domenica di pioggia',
    'Quando vuoi un abbraccio',
  ],
};

const _birthday = {
  'en': 'Sofia’s 18th birthday',
  'it': 'I 18 anni di Sofia',
};

/// Read letters for the quilt, newest first: the days they were written and
/// opened, and whether they have a photo or a voice message.
final _read = <(DateTime, DateTime, {bool photo, bool voice})>[
  for (final (written, opened, marks) in [
    ('2026-10-04', '2026-11-15', ''),
    ('2026-08-30', '2026-11-20', ''),
    ('2026-07-19', '2026-10-19', 'photo'),
    ('2026-06-02', '2026-11-02', ''),
    ('2026-04-25', '2026-09-01', ''),
    ('2026-03-14', '2026-08-20', 'voice'),
    ('2026-02-08', '2026-08-08', ''),
    ('2026-01-01', '2026-07-01', ''),
    ('2025-12-24', '2026-06-24', 'photo'),
    ('2025-10-11', '2026-04-11', ''),
    ('2025-08-15', '2026-08-15', ''),
    ('2025-07-03', '2026-01-03', 'voice'),
    ('2025-05-18', '2025-11-18', ''),
    ('2025-04-06', '2026-04-06', ''),
    ('2025-02-14', '2026-02-14', 'photo'),
    ('2025-01-01', '2026-01-01', ''),
    ('2024-12-08', '2025-12-08', ''),
    ('2024-10-20', '2025-04-20', 'photo'),
    ('2024-09-01', '2025-09-01', ''),
    ('2024-07-27', '2026-07-27', ''),
    ('2024-06-09', '2025-06-09', 'voice'),
    ('2024-05-01', '2025-05-01', ''),
    ('2024-04-13', '2025-04-13', ''),
    ('2024-03-03', '2025-03-03', ''),
    ('2024-01-01', '2025-01-01', ''),
    ('2023-12-25', '2024-12-25', 'photo'),
    ('2023-11-05', '2025-11-05', ''),
    ('2023-09-16', '2024-09-16', ''),
    ('2023-08-08', '2025-08-08', ''),
    ('2023-06-24', '2024-06-24', 'voice'),
    ('2023-05-07', '2024-05-07', ''),
    ('2023-02-19', '2026-02-19', ''),
  ])
    (
      DateTime.parse(written),
      DateTime.parse(opened),
      photo: marks == 'photo',
      voice: marks == 'voice',
    ),
];

/// The letters on the device, the same on every screen.
List<LetterRow> _letters(String language) {
  LetterRow letter(
    String id,
    DateTime written,
    DateTime? opens, {
    bool read = false,
    // The text of most letters is never on screen.
    String body = 'Dear future me,',
    String? place,
    Uint8List? image,
    Uint8List? audio,
    String? sender,
    String? openWhen,
    String? capsuleId,
    String? capsuleName,
    String? reply,
    DateTime? repliedAt,
  }) => LetterRow(
    id: id,
    body: body,
    scheduledFor: opens,
    timezone: 'Europe/Rome',
    createdAt: written,
    openedAt: read ? opens : null,
    place: place,
    image: image,
    audio: audio,
    sender: sender,
    openWhen: openWhen,
    capsuleId: capsuleId,
    capsuleName: capsuleName,
    reply: reply,
    repliedAt: repliedAt,
  );

  // Only marked on the quilt, so its content doesn't matter.
  final attached = Uint8List(1);
  return [
    // Inbox.
    letter('new', DateTime(2026, 6, 1), DateTime(2026, 11, 27, 9)),
    letter(
      'replied',
      DateTime(2025, 11, 28),
      DateTime(2026, 11, 28, 9),
      read: true,
      body: _repliedMessage[language]!,
      place: _repliedPlace[language],
      reply: _replyText[language],
      repliedAt: DateTime(2026, 11, 28, 9, 30),
    ),
    for (final (i, (written, opened, :photo, :voice)) in _read.indexed)
      letter(
        // A patch's fabric comes from its ID; these vary along the quilt.
        'old-$i',
        written,
        opened,
        read: true,
        image: photo ? attached : null,
        audio: voice ? attached : null,
      ),
    for (final (i, guest) in _guests[language]!.indexed)
      letter(
        'guest-$i',
        DateTime(2025, 9, 20, 18, i),
        DateTime(2026, 9, 20, 18),
        read: true,
        sender: guest,
        capsuleId: _wedding,
        capsuleName: _capsuleName[language],
      ),
    // Sealed, with different waits between them.
    for (final (i, openWhen) in _openWhen[language]!.indexed)
      letter('chosen-$i', DateTime(2026, 11, 20 + i), null, openWhen: openWhen),
    letter('next', DateTime(2026, 8, 24), DateTime(2026, 12, 10, 9)),
    letter(
      'received',
      DateTime(2026, 9, 29),
      DateTime(2027, 5, 5, 18),
      sender: _sender[language],
    ),
    for (final (i, guest) in _guests[language]!.indexed)
      letter(
        'party-$i',
        DateTime(2026, 10, 3, 20, i),
        DateTime(2028, 10, 3, 18),
        sender: guest,
        capsuleId: 'birthday',
        capsuleName: _birthday[language],
      ),
    letter('far', DateTime(2026, 1, 1), DateTime(2029, 1, 1, 9)),
  ];
}

/// Once started, is 47 seconds into a recording and stays there: the real one
/// counts on while the screenshot is taken.
class _SampleRecorder extends VoiceRecorder {
  @override
  VoiceRecorderState build() =>
      (phase: RecorderPhase.idle, elapsed: Duration.zero, error: null);

  @override
  Future<void> start({required Future<bool> Function() explain}) async =>
      state = (
        phase: RecorderPhase.recording,
        elapsed: const Duration(seconds: 47),
        error: null,
      );
}

/// How loud the voice was, rising and falling as in short sentences.
final _voiceLevels = [
  for (var i = 0; i < 160; i++)
    (0.45 + 0.35 * sin(i / 5)) * (0.7 + 0.3 * sin(i * 2.3)),
];

/// A fresh app in [language] ('en' or 'it'), which the device locale must
/// match. Pump [app], go to each of [sampleScreens] with [show], then [close] it.
Future<
  ({
    Widget app,
    Future<void> Function(WidgetTester tester, String screen) show,
    Future<void> Function() close,
  })
>
sampleApp(String language) async {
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
      openedFilesRepositoryProvider.overrideWithValue(
        FakeOpenedFilesRepository(),
      ),
      inboxGroupingRepositoryProvider.overrideWithValue(
        FakeInboxGroupingRepository(),
      ),
      tutorialRepositoryProvider.overrideWithValue(
        FakeTutorialRepository(seen: true),
      ),
      appLockRepositoryProvider.overrideWithValue(FakeAppLockRepository()),
      appearanceRepositoryProvider.overrideWithValue(
        FakeAppearanceRepository(),
      ),
      localNotificationsRepositoryProvider.overrideWithValue(notifications),
      voiceRecorderProvider.overrideWith(_SampleRecorder.new),
      voiceLevelsProvider.overrideWith((_) => Stream.value(_voiceLevels)),
    ],
  );
  await container
      .read(messagesRepositoryProvider)
      .importLetters(_letters(language));
  // Review shows the draft only once it is loaded; listening keeps it.
  container.listen(composeDraftProvider, (_, _) {});
  await container.read(composeDraftProvider.future);
  return (
    app: UncontrolledProviderScope(
      key: UniqueKey(),
      container: container,
      child: const LaternoteApp(),
    ),
    show: (tester, screen) async {
      final (:route, :dark, :arrange) = sampleScreens[screen]!;
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      // From home, so nothing the last screen opened is left above it.
      final router = container.read(routerProvider)..go(Routes.home);
      await tester.pumpAndSettle();
      router.go(route);
      await tester.pumpAndSettle();
      await arrange?.call(tester);
      await tester.pumpAndSettle();
    },
    close: () async {
      container.dispose();
      await notifications.close();
      await database.close();
    },
  );
}
