import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/messages_repository.dart';
import 'inbox.dart';

part 'delete_opened_message_controller.g.dart';

/// Deletes a letter the user has already opened and refreshes the inbox.
/// Holds the outcome of the last deletion.
@riverpod
class DeleteOpenedMessageController extends _$DeleteOpenedMessageController {
  @override
  FutureOr<void> build() {}

  /// Deletes letter [id] and returns the outcome; a second call while one
  /// runs returns the running state and does nothing.
  Future<AsyncValue<void>> delete(String id) async {
    if (state.isLoading) return state;
    state = const AsyncLoading();
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(
      () => ref.read(messagesRepositoryProvider).deleteOpenedMessage(id),
    );
    if (result.hasValue) backup.lettersChanged();
    if (!ref.mounted) return result;
    // Refresh on failure too, so the inbox shows what is really stored.
    ref.invalidate(availableMessagesProvider);
    if (result.hasValue) {
      // Clears its notification if it is still in the tray.
      unawaited(
        ref.read(readyNotificationsProvider.notifier).letterDeleted(id),
      );
    }
    state = result;
    return result;
  }
}
