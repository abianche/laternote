import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/messages_repository.dart';
import 'upcoming_messages.dart';

part 'delete_message_controller.g.dart';

enum DeletedItem { letter, capsule }

/// Deletes a sealed message, or a whole capsule, before it opens, cancels its
/// notification and refreshes the upcoming list. Holds what the last deletion
/// deleted.
@riverpod
class DeleteMessageController extends _$DeleteMessageController {
  @override
  FutureOr<DeletedItem?> build() => null;

  Future<void> delete(String id) => _delete(
    DeletedItem.letter,
    (repository) => repository.deleteScheduledMessage(id),
    (notifications) => notifications.letterDeleted(id),
  );

  /// Deletes capsule [id] with all its letters.
  Future<void> deleteCapsule(String id) => _delete(
    DeletedItem.capsule,
    (repository) => repository.deleteScheduledCapsule(id),
    // Cancels the notification of any letter that is gone.
    (notifications) => notifications.sync(),
  );

  Future<void> _delete(
    DeletedItem item,
    Future<void> Function(MessagesRepository repository) delete,
    Future<void> Function(ReadyNotifications notifications) cancel,
  ) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(() async {
      await delete(ref.read(messagesRepositoryProvider));
      return item;
    });
    if (result.hasValue) backup.lettersChanged();
    if (!ref.mounted) return;
    // Refresh on failure too: a message that can't be deleted has usually
    // just started opening, and the list should say so.
    ref.invalidate(upcomingMessagesProvider);
    if (result.hasValue) {
      unawaited(cancel(ref.read(readyNotificationsProvider.notifier)));
    }
    state = result;
  }
}
