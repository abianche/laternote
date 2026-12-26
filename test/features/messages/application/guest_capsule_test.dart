import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/letter_id.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/application/guest_capsule.dart';
import 'package:laternote/features/messages/data/capsule_draft_repository.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';

/// Fails to save letters, or to clear, when told to.
class _FlakyRepository extends CapsuleDraftRepository {
  _FlakyRepository() : super(const FlutterSecureStorage());

  bool failLetters = false;
  bool failClear = false;

  @override
  Future<void> saveLetters(List<GuestLetter> letters) => failLetters
      ? Future.error(const UnexpectedError())
      : super.saveLetters(letters);

  @override
  Future<void> clear() =>
      failClear ? Future.error(const UnexpectedError()) : super.clear();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final at = DateTime(2030, 6, 1, 9);
  final onDate = (deliverAt: at, opensWhenChosen: false, openWhen: '');
  late DateTime now;
  late _FlakyRepository drafts;
  late FakeMessagesRepository messages;
  late FakeLocalNotificationsRepository notifications;
  late ProviderContainer container;

  /// A launch of the app on the same device.
  Future<void> launch() async {
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        clockProvider.overrideWithValue(() => now),
        capsuleDraftRepositoryProvider.overrideWithValue(drafts),
        messagesRepositoryProvider.overrideWithValue(messages),
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
      ],
    );
    container.listen(sealCapsuleControllerProvider, (_, _) {});
    await container.read(guestCapsuleProvider.future);
  }

  GuestCapsule capsule() => container.read(guestCapsuleProvider.notifier);
  CapsuleDraft? draft() => container.read(guestCapsuleProvider).requireValue;
  Future<void> seal() =>
      container.read(sealCapsuleControllerProvider.notifier).seal();
  Matcher refused(ValidationProblem problem) => throwsA(
    isA<ValidationError>().having((e) => e.problem, 'problem', problem),
  );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    now = DateTime(2030, 1, 1, 20);
    drafts = _FlakyRepository();
    messages = FakeMessagesRepository();
    notifications = FakeLocalNotificationsRepository();
    addTearDown(notifications.close);
    await launch();
  });

  test('starting needs a name and a valid opening', () async {
    await expectLater(
      capsule().start(' ', onDate),
      refused(ValidationProblem.capsuleNameEmpty),
    );
    await expectLater(
      capsule().start('x' * (maxCapsuleNameLength + 1), onDate),
      refused(ValidationProblem.capsuleNameTooLong),
    );
    await expectLater(
      capsule().start('Wedding', (
        deliverAt: now,
        opensWhenChosen: false,
        openWhen: '',
      )),
      refused(ValidationProblem.deliveryInPast),
    );
    expect(draft(), isNull);
  });

  test('collects letters, also over a restart', () async {
    await capsule().start(' Wedding ', onDate);
    await capsule().addLetter('Be happy', ' Bob ');
    await launch();
    await capsule().addLetter('Congratulations', 'Eve');

    expect(draft()!.capsule.name, 'Wedding');
    expect(isLetterId(draft()!.capsule.id), isTrue);
    expect(draft()!.letters.map((l) => (l.body, l.sender)), [
      ('Be happy', 'Bob'),
      ('Congratulations', 'Eve'),
    ]);
  });

  test('a letter needs text and a name', () async {
    await capsule().start('Wedding', onDate);

    await expectLater(
      capsule().addLetter(' ', 'Bob'),
      refused(ValidationProblem.bodyEmpty),
    );
    await expectLater(
      capsule().addLetter('Hi', ' '),
      refused(ValidationProblem.senderEmpty),
    );
    expect(draft()!.letters, isEmpty);
  });

  test('a letter that cannot be saved is not added', () async {
    await capsule().start('Wedding', onDate);
    drafts.failLetters = true;

    await expectLater(
      capsule().addLetter('Hi', 'Bob'),
      throwsA(isA<UnexpectedError>()),
    );
    expect(draft()!.letters, isEmpty);
  });

  test('an unfinished letter comes back only until it is done', () async {
    await capsule().start('Wedding', onDate);
    await capsule().keepUnfinished('Dear', 'Bob');
    await launch();
    expect(draft()!.unfinished, (body: 'Dear', sender: 'Bob'));

    await capsule().addLetter('Dear both', 'Bob');
    expect(draft()!.unfinished, isNull);
    await launch();
    expect(draft()!.unfinished, isNull);
  });

  test('seals every letter, with one notification, and is gone', () async {
    await capsule().start('Wedding', onDate);
    await capsule().addLetter('Be happy', 'Bob');
    await capsule().addLetter('Congratulations', 'Eve');
    await seal();
    await pumpEventQueue();

    expect(messages.upcoming.map((m) => (m.sender, m.scheduledFor)), [
      ('Bob', at),
      ('Eve', at),
    ]);
    expect(messages.upcoming.map((m) => m.capsule!.name).toSet(), {'Wedding'});
    expect(notifications.texts.values.map((t) => t.title), [
      'The capsule “Wedding” is ready',
    ]);
    await launch();
    expect(draft(), isNull);
  });

  test('the opening can change until it is sealed', () async {
    await capsule().start('Wedding', onDate);
    await capsule().addLetter('Be happy', 'Bob');
    now = at.add(const Duration(minutes: 1));
    await seal();
    expect(
      container.read(sealCapsuleControllerProvider).error,
      isA<ValidationError>(),
    );
    expect(messages.upcoming, isEmpty);
    expect(draft()!.letters, hasLength(1));

    await capsule().setOpening(opensWhenChosen: true);
    await capsule().setOpening(openWhen: ' On our anniversary ');
    await seal();
    expect(messages.upcoming.single.scheduledFor, isNull);
    expect(messages.upcoming.single.openWhen, 'On our anniversary');
  });

  test('an empty capsule is not sealed', () async {
    await capsule().start('Wedding', onDate);
    await seal();

    expect(container.read(sealCapsuleControllerProvider).hasError, isTrue);
    expect(draft(), isNotNull);
  });

  test('a failed seal keeps every letter', () async {
    await capsule().start('Wedding', onDate);
    await capsule().addLetter('Be happy', 'Bob');
    messages.error = const UnexpectedError();
    await seal();

    expect(container.read(sealCapsuleControllerProvider).hasError, isTrue);
    await launch();
    expect(draft()!.letters, hasLength(1));
  });

  test('counts as sealed even if it cannot be forgotten', () async {
    await capsule().start('Wedding', onDate);
    await capsule().addLetter('Be happy', 'Bob');
    drafts.failClear = true;
    await seal();

    expect(container.read(sealCapsuleControllerProvider).value, onDate);
    expect(draft(), isNull);
  });

  test('discarding deletes it, or says it could not', () async {
    await capsule().start('Wedding', onDate);
    drafts.failClear = true;
    await expectLater(
      capsule().discard(),
      throwsA(isA<UnexpectedError>()),
    );
    expect(draft(), isNotNull);

    drafts.failClear = false;
    await capsule().discard();
    expect(draft(), isNull);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });
}
