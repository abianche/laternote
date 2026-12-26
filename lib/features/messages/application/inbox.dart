import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../backup/application/automatic_backup.dart';
import '../data/available_message.dart';
import '../data/messages_repository.dart';

part 'inbox.g.dart';

/// Ready letters, newest first. New (unopened) and
/// read ones together; the inbox splits them.
@riverpod
Future<List<InboxItem>> availableMessages(Ref ref) =>
    ref.watch(messagesRepositoryProvider).listAvailable();

/// Ready letter [id] with its content, or null if it isn't available
/// (unknown or still sealed). The first open is recorded
/// before showing it, so the inbox moves it to Read; a failure to record
/// never blocks reading.
@riverpod
Future<AvailableMessage?> openedMessage(Ref ref, String id) async {
  final repository = ref.watch(messagesRepositoryProvider);
  final backup = ref.read(automaticBackupProvider.notifier);
  final message = await repository.getAvailable(id);
  if (message == null || message.openedAt != null) return message;
  try {
    await repository.markOpened(id);
    backup.lettersChanged();
    if (ref.mounted) ref.invalidate(availableMessagesProvider);
  } on AppError {
    // Stays new in the inbox; the next open records it.
  }
  return message;
}

/// The ready letters of capsule [id], in the order they were written; empty
/// if it is unknown or still sealed. They all count as opened from now on,
/// recorded before showing them; a failure to record never blocks reading.
@riverpod
Future<List<InboxItem>> openedCapsule(Ref ref, String id) async {
  final repository = ref.watch(messagesRepositoryProvider);
  final backup = ref.read(automaticBackupProvider.notifier);
  try {
    if (await repository.markCapsuleOpened(id) > 0) {
      backup.lettersChanged();
      if (ref.mounted) ref.invalidate(availableMessagesProvider);
    }
  } on AppError {
    // Stays new in the inbox; the next open records it.
  }
  return [
    for (final m in await repository.listAvailable())
      if (m.capsule?.id == id) m,
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}
