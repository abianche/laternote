import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/development_letters.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/application/upcoming_messages.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/sample_attachments_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../sample_attachments.dart';

final now = DateTime(2030, 1, 15, 12);

const id = '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e';

void main() {
  late AppDatabase db;
  late FakeSampleAttachmentsRepository attachments;
  late FakeLocalNotificationsRepository notifications;
  late ProviderContainer container;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.letters)
        .insert(
          LetterRow(
            id: id,
            body: 'Mine',
            scheduledFor: now.add(const Duration(days: 1)),
            timezone: 'Europe/Rome',
            createdAt: DateTime(2029, 6, 1),
          ),
        );
    attachments = FakeSampleAttachmentsRepository();
    notifications = FakeLocalNotificationsRepository();
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sampleAttachmentsRepositoryProvider.overrideWithValue(attachments),
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        clockProvider.overrideWithValue(() => now),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
      ],
    );
    container
      ..listen(developmentLettersProvider, (_, _) {})
      ..listen(upcomingMessagesProvider, (_, _) {})
      ..listen(availableMessagesProvider, (_, _) {});
  });

  DevelopmentLetters notifier() =>
      container.read(developmentLettersProvider.notifier);
  AsyncValue<DevelopmentLettersOutcome?> state() =>
      container.read(developmentLettersProvider);
  Future<List<LetterRow>> stored() => db.select(db.letters).get();

  test('adds a set, refreshes the lists and schedules notifications', () async {
    expect(await container.read(upcomingMessagesProvider.future), hasLength(1));
    expect(await container.read(availableMessagesProvider.future), isEmpty);

    await notifier().addSamples();
    await pumpEventQueue();

    final added = (await stored()).length - 1;
    expect(added, greaterThan(30));
    expect(
      state().value,
      isA<SamplesAdded>().having((o) => o.count, 'count', added),
    );
    expect(
      (await container.read(upcomingMessagesProvider.future)).length,
      greaterThan(1),
    );
    expect(
      await container.read(availableMessagesProvider.future),
      isNotEmpty,
    );
    expect(
      notifications.pending.values,
      contains(now.add(const Duration(minutes: 2))),
    );
  });

  test('adding twice gives two sets and changes no letter', () async {
    final mine = (await stored()).single;
    await notifier().addSamples();
    final first = await stored();

    await notifier().addSamples();

    final second = await stored();
    expect(second.length - 1, (first.length - 1) * 2);
    // Rows compare attachments by identity, so compare the rest.
    String text(LetterRow l) => '${l.id} ${l.body} ${l.scheduledFor}';
    expect(second.map(text), containsAll(first.map(text)));
    expect(second.singleWhere((l) => l.id == id), mine);
  });

  test('adds nothing when the attachments cannot be read', () async {
    attachments.failing = true;

    await notifier().addSamples();

    expect(state().error, isA<UnexpectedError>());
    expect(await stored(), hasLength(1));
  });

  test('deletes every letter with its notification', () async {
    await notifier().addSamples();
    await pumpEventQueue();
    final count = (await stored()).length;
    expect(notifications.pending, isNotEmpty);

    await notifier().deleteAll();
    await pumpEventQueue();

    expect(await stored(), isEmpty);
    expect(
      state().value,
      isA<AllLettersDeleted>().having((o) => o.count, 'count', count),
    );
    expect(await container.read(upcomingMessagesProvider.future), isEmpty);
    expect(await container.read(availableMessagesProvider.future), isEmpty);
    expect(notifications.pending, isEmpty);
    // Also of letters already open, whose notification may still be showing.
    expect(
      notifications.calls.where((c) => c.startsWith('cancel:')),
      hasLength(count),
    );
  });
}
