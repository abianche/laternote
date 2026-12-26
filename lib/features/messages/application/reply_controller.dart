import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';
import '../../backup/application/automatic_backup.dart';
import '../data/messages_repository.dart';
import 'inbox.dart';

part 'reply_controller.g.dart';

ValidationProblem? validateReply(String? reply) {
  final text = reply?.trim() ?? '';
  if (text.isEmpty) return ValidationProblem.replyEmpty;
  // Code points, as the database check counts them.
  if (text.runes.length > maxReplyLength) return ValidationProblem.replyTooLong;
  return null;
}

/// Saves and deletes the user's reply to letter [id], and refreshes the
/// letter. Holds the outcome of the last of them.
@riverpod
class ReplyController extends _$ReplyController {
  @override
  FutureOr<void> build(String id) {}

  /// Saves [text], trimmed, as the reply and returns the outcome.
  Future<AsyncValue<void>> save(String text) => _run((repository) async {
    if (validateReply(text) case final problem?) throw ValidationError(problem);
    await repository.saveReply(id, text.trim());
  });

  /// Deletes the reply and returns the outcome.
  Future<AsyncValue<void>> delete() =>
      _run((repository) => repository.deleteReply(id));

  /// A second call while one runs returns the running state and does nothing.
  Future<AsyncValue<void>> _run(
    Future<void> Function(MessagesRepository repository) change,
  ) async {
    if (state.isLoading) return state;
    state = const AsyncLoading();
    final backup = ref.read(automaticBackupProvider.notifier);
    final repository = ref.read(messagesRepositoryProvider);
    final result = await AsyncValue.guard(() => change(repository));
    if (result.hasValue) backup.lettersChanged();
    if (!ref.mounted) return result;
    // Not on failure: the letter is as it was, and reading it again could
    // take away the text being written.
    if (result.hasValue) ref.invalidate(openedMessageProvider(id));
    state = result;
    return result;
  }
}
