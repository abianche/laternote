import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/notifications/application/notification_permission.dart';
import 'package:laternote/features/notifications/application/ready_notifications.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';

import '../../messages/fake_messages_repository.dart';
import '../fake_local_notifications_repository.dart';

final now = DateTime(2030, 1, 1, 12);
const text = (title: 'A message is ready', body: 'Tap', channelName: 'Ready');

/// Letter `l<n>`, ready [n] hours from [now].
ScheduledMessage letter(int n) => ScheduledMessage(
  id: 'l$n',
  scheduledFor: now.add(Duration(hours: n)),
  timezone: 'Europe/Rome',
  createdAt: DateTime(2029),
);

/// A letter of the capsule "Wedding", ready an hour from [now].
ScheduledMessage inCapsule(String id) => ScheduledMessage(
  id: id,
  scheduledFor: now.add(const Duration(hours: 1)),
  timezone: 'Europe/Rome',
  createdAt: DateTime(2029),
  sender: 'Guest',
  capsule: (id: 'wedding', name: 'Wedding'),
);

class CountingReadyNotifications extends ReadyNotifications {
  int syncs = 0;

  @override
  Future<void> sync() {
    syncs++;
    return super.sync();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lettersToNotify', () {
    test('keeps every future letter when under the cap, soonest first', () {
      final picked = lettersToNotify([letter(3), letter(1), letter(2)], now);

      expect(picked.map((m) => m.id), ['l1', 'l2', 'l3']);
    });

    test('keeps only the nearest 64 when over the cap', () {
      final picked = lettersToNotify(
        [for (var n = 100; n >= 1; n--) letter(n)],
        now,
      );

      expect(picked, hasLength(maxPendingNotifications));
      expect(picked.first.id, 'l1');
      expect(picked.last.id, 'l64');
    });

    test('skips letters that open when the user chooses', () {
      final whenChosen = ScheduledMessage(
        id: 'chosen',
        scheduledFor: null,
        openWhen: 'Open when you feel sad',
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029),
      );
      final picked = lettersToNotify([whenChosen, letter(1)], now);

      expect(picked.map((m) => m.id), ['l1']);
    });

    test('picks one letter for a whole capsule, not using up the cap', () {
      final picked = lettersToNotify([
        for (var n = 0; n < 70; n++) inCapsule('c$n'),
        letter(2),
      ], now);

      expect(picked.map((m) => m.id), ['c0', 'l2']);
    });

    test('skips letters already past due', () {
      final picked = lettersToNotify([letter(-1), letter(0), letter(1)], now);

      expect(picked.map((m) => m.id), ['l1']);
    });
  });

  group('ReadyNotifications', () {
    late FakeMessagesRepository messages;
    late FakeLocalNotificationsRepository notifications;
    late CountingReadyNotifications ready;
    late ProviderContainer container;

    setUp(() {
      ready = CountingReadyNotifications();
      messages = FakeMessagesRepository();
      notifications = FakeLocalNotificationsRepository();
      container = ProviderContainer.test(
        overrides: [
          messagesRepositoryProvider.overrideWithValue(messages),
          localNotificationsRepositoryProvider.overrideWithValue(
            notifications,
          ),
          clockProvider.overrideWithValue(() => now),
          readyNotificationTextProvider.overrideWithValue(text),
          readyFromNotificationTitleProvider.overrideWithValue(
            (sender) => 'From $sender',
          ),
          readyNotificationsProvider.overrideWith(() => ready),
        ],
      );
    });

    ReadyNotifications notifier() =>
        container.read(readyNotificationsProvider.notifier);

    test('schedules the nearest letters when the app starts', () async {
      messages.upcoming.addAll([for (var n = 1; n <= 70; n++) letter(n)]);
      container.listen(readyNotificationsProvider, (_, _) {});
      await pumpEventQueue();

      expect(notifications.pending, hasLength(maxPendingNotifications));
      expect(notifications.pending['l1'], now.add(const Duration(hours: 1)));
      expect(notifications.pending, isNot(contains('l65')));
      expect(notifications.texts['l1'], text);
    });

    test('names the sender of a received letter, never more', () async {
      messages.upcoming.add(
        ScheduledMessage(
          id: 'gift',
          scheduledFor: now.add(const Duration(hours: 1)),
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029),
          sender: 'Alessio',
        ),
      );

      await notifier().sync();

      expect(notifications.texts['gift'], (
        title: 'From Alessio',
        body: text.body,
        channelName: text.channelName,
      ));
    });

    test('cancels notifications for letters no longer among them', () async {
      messages.upcoming.add(letter(1));
      notifications.pending.addAll({'gone': now, 'l1': now});

      await notifier().sync();

      expect(notifications.calls, ['cancel:gone']);
      expect(notifications.pending.keys, ['l1']);
    });

    test('a deleted letter is cancelled and the next takes its slot', () async {
      messages.upcoming.addAll([for (var n = 1; n <= 65; n++) letter(n)]);
      await notifier().sync();
      expect(notifications.pending, isNot(contains('l65')));

      messages.upcoming.removeWhere((m) => m.id == 'l1');
      await notifier().letterDeleted('l1');

      expect(notifications.calls, contains('cancel:l1'));
      expect(notifications.pending, isNot(contains('l1')));
      expect(notifications.pending, contains('l65'));
    });

    test('several deleted letters are all cancelled', () async {
      messages.upcoming.add(letter(3));

      await notifier().lettersDeleted({'l1', 'l2'});

      expect(notifications.calls, containsAll(['cancel:l1', 'cancel:l2']));
      expect(notifications.pending.keys, ['l3']);
    });

    test('one that cannot be cancelled does not keep the others', () async {
      notifications.failingCancels.add('l1');

      await expectLater(notifier().lettersDeleted({'l1', 'l2'}), completes);

      expect(notifications.calls, containsAll(['cancel:l1', 'cancel:l2']));
    });

    test('swallows failures', () async {
      messages.upcoming.add(letter(1));
      notifications.error = const UnexpectedError();

      await expectLater(notifier().sync(), completes);
      expect(notifications.pending, isEmpty);
    });

    /// Starts the app with permission [before], then resumes it with [after].
    Future<void> resume(
      NotificationAccess before,
      NotificationAccess after,
    ) async {
      notifications.status = before;
      container.listen(readyNotificationsProvider, (_, _) {});
      await pumpEventQueue();
      expect(ready.syncs, 1, reason: 'only the sync on start');

      notifications.pending.clear();
      notifications.status = after;
      TestWidgetsFlutterBinding.instance
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
    }

    for (final before in [
      NotificationAccess.denied,
      NotificationAccess.notDetermined,
    ]) {
      test('syncs once when ${before.name} was turned on in the device '
          'settings', () async {
        messages.upcoming.add(letter(1));
        await resume(before, NotificationAccess.granted);

        expect(ready.syncs, 2);
        expect(notifications.pending.keys, ['l1']);
      });
    }

    for (final (before, after) in [
      (NotificationAccess.granted, NotificationAccess.granted),
      (NotificationAccess.denied, NotificationAccess.denied),
      (NotificationAccess.granted, NotificationAccess.denied),
    ]) {
      test('resuming from ${before.name} to ${after.name} '
          "doesn't sync", () async {
        await resume(before, after);

        expect(ready.syncs, 1);
      });
    }

    for (final (answer, syncs) in [
      (NotificationAccess.granted, 2),
      (NotificationAccess.denied, 1),
    ]) {
      test('a prompt answered ${answer.name} leaves $syncs syncs', () async {
        notifications
          ..status = NotificationAccess.notDetermined
          ..afterRequest = answer;
        container.listen(readyNotificationsProvider, (_, _) {});
        await pumpEventQueue();

        await container.read(notificationPermissionProvider.notifier).request();
        await pumpEventQueue();

        expect(ready.syncs, syncs);
      });
    }
  });
}
