import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../messages/application/inbox.dart';
import '../../messages/application/upcoming_messages.dart';
import '../data/tutorial_repository.dart';

part 'new_message_hint.g.dart';

/// Whether the arrow pointing at the New message button is gone for good.
/// A flag that can't be read counts as dismissed, so home works as usual.
@Riverpod(keepAlive: true)
class NewMessageHintDismissed extends _$NewMessageHintDismissed {
  @override
  Future<bool> build() async {
    try {
      return await ref
          .watch(tutorialRepositoryProvider)
          .isNewMessageHintDismissed();
    } on AppError {
      return true;
    }
  }

  /// Hides the arrow at once, then saves. If saving fails, it shows again on
  /// the next launch.
  Future<void> dismiss() async {
    if (state.value ?? false) return;
    state = const AsyncData(true);
    try {
      await ref.read(tutorialRepositoryProvider).dismissNewMessageHint();
    } on AppError {
      // Nothing to tell: the arrow is only a hint.
    }
  }
}

/// Whether home points at the New message button: until compose is first
/// opened, and only once both lists have loaded empty. Not while anything
/// is loading or failed to load.
@riverpod
bool showNewMessageHint(Ref ref) =>
    ref.watch(newMessageHintDismissedProvider).value == false &&
    (ref.watch(availableMessagesProvider).value?.isEmpty ?? false) &&
    (ref.watch(upcomingMessagesProvider).value?.isEmpty ?? false);
