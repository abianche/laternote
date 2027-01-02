import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/clock.dart';
import '../../messages/data/messages_repository.dart';
import '../../messages/data/scheduled_message.dart';
import '../data/local_notifications_repository.dart';
import '../presentation/ready_notification_text.dart';
import 'notification_permission.dart';

part 'ready_notifications.g.dart';

/// The letters that should have a pending notification: the
/// [maxPendingNotifications] nearest ones still in the future. Letters that
/// open when the user chooses never have one, and a capsule's letters share
/// one, always of the same letter.
List<ScheduledMessage> lettersToNotify(
  Iterable<ScheduledMessage> upcoming,
  DateTime now,
) {
  final dated =
      upcoming.where((m) => m.scheduledFor?.isAfter(now) ?? false).toList()
        ..sort((a, b) {
          final byTime = a.scheduledFor!.compareTo(b.scheduledFor!);
          // Sorting isn't stable, and a capsule has to keep the same letter.
          return byTime != 0 ? byTime : a.id.compareTo(b.id);
        });
  final capsules = <String>{};
  return dated
      .where((m) => m.capsule == null || capsules.add(m.capsule!.id))
      .take(maxPendingNotifications)
      .toList();
}

/// Keeps one notification pending for each of the nearest letters. Synced
/// when the app starts (OS updates, reinstalls and restores can drop them),
/// after every seal, import and delete, and when permission is granted, in
/// the app or in the device settings. Notifications are best effort: every
/// failure is swallowed so they never get in the way of sealing or deleting.
@Riverpod(keepAlive: true)
class ReadyNotifications extends _$ReadyNotifications {
  /// Runs syncs one after another.
  Future<void> _queue = Future.value();

  @override
  void build() {
    // The OS refuses schedules until permission is granted. The first read
    // has no earlier value: the sync below covers it.
    ref.listen(notificationPermissionProvider, (previous, next) {
      final before = previous?.value;
      if (before != null &&
          before != NotificationAccess.granted &&
          next.value == NotificationAccess.granted) {
        unawaited(sync());
      }
    });
    unawaited(sync());
  }

  /// Schedules the nearest letters and cancels notifications for any other.
  Future<void> sync() => _queue = _queue.then((_) => _sync());

  /// Cancels letter [id]'s notification after it was deleted, then lets the
  /// next letter take its slot.
  Future<void> letterDeleted(String id) => lettersDeleted({id});

  /// Like [letterDeleted], for every letter in [ids] at once.
  Future<void> lettersDeleted(Set<String> ids) =>
      _queue = _queue.then((_) async {
        if (!ref.mounted) return;
        final notifications = ref.read(localNotificationsRepositoryProvider);
        for (final id in ids) {
          try {
            await notifications.cancel(id);
          } on Object {
            // Best effort (see class doc); the sync below retries it if it
            // is still pending.
          }
        }
        await _sync();
      });

  Future<void> _sync() async {
    if (!ref.mounted) return;
    try {
      final notifications = ref.read(localNotificationsRepositoryProvider);
      final wanted = lettersToNotify(
        await ref.read(messagesRepositoryProvider).listUpcoming(),
        ref.read(clockProvider)(),
      );
      final wantedIds = {for (final m in wanted) m.id};
      for (final id in await notifications.pendingLetterIds()) {
        if (!wantedIds.contains(id)) await notifications.cancel(id);
      }
      // Rescheduling a pending one refreshes its text, e.g. after the
      // device language changed.
      final text = ref.read(readyNotificationTextProvider);
      for (final m in wanted) {
        await notifications.schedule(
          m.id,
          m.scheduledFor!,
          (
            title: switch ((m.capsule, m.sender)) {
              (final capsule?, _) => ref.read(
                readyCapsuleNotificationTitleProvider,
              )(capsule.name),
              (null, final sender?) => ref.read(
                readyFromNotificationTitleProvider,
              )(sender),
              (null, null) => text.title,
            },
            body: text.body,
            channelName: text.channelName,
          ),
        );
      }
    } on Object {
      // Best effort (see class doc); the next sync tries again.
    }
  }
}
