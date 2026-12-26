import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/app_lock/application/app_lock.dart';
import '../features/messages/application/guest_mode.dart';
import '../features/messages/data/available_message.dart';
import '../features/messages/data/messages_repository.dart';
import '../features/notifications/data/local_notifications_repository.dart';
import 'router.dart';
import 'routes.dart';

part 'notification_routing.g.dart';

/// Opens the letter whose notification the user tapped, both the one that
/// launched the app and any tapped while it runs, or the inbox if the
/// letter is gone. While the app is locked the letter waits for the unlock,
/// since showing it counts as opening it, and
/// while guests have the phone until they are done. A capsule's letter opens
/// the whole capsule.
@Riverpod(keepAlive: true)
void notificationRouting(Ref ref) {
  final notifications = ref.watch(localNotificationsRepositoryProvider);

  Future<void> open(String id) async {
    await ref.read(appLockProvider.notifier).whenOpen();
    if (!ref.mounted) return;
    await ref.read(guestModeProvider.notifier).whenOver();
    if (!ref.mounted) return;
    String location;
    try {
      location = switch (await ref
          .read(messagesRepositoryProvider)
          .getAvailable(id)) {
        null => Routes.home,
        AvailableMessage(:final capsule?) => Routes.openedCapsule(capsule.id),
        _ => Routes.message(id),
      };
    } on Object {
      // The letter screen explains a letter it can't read.
      location = Routes.message(id);
    }
    if (!ref.mounted) return;
    ref.read(routerProvider).go(location);
  }

  final taps = notifications.tappedLetterIds.listen(open);
  ref.onDispose(taps.cancel);
  unawaited(
    notifications.launchLetterId().then(
      (id) => id == null ? null : open(id),
      onError: (Object _) {},
    ),
  );
}
