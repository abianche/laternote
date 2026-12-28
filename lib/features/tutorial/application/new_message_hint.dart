import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../messages/application/inbox.dart';
import '../../messages/application/upcoming_messages.dart';
import '../data/tutorial_repository.dart';

part 'new_message_hint.g.dart';

/// Whether the arrow pointing at the page for a new message is gone for good.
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

/// Whether home points at the page for a new message: until compose is first
/// opened, and only while both lists are known to be empty. Not before they
/// first load or after one fails; a reload keeps the arrow as it was, so home
/// doesn't jump.
@riverpod
bool showNewMessageHint(Ref ref) {
  bool isEmpty(AsyncValue<List<Object>> letters) =>
      !letters.hasError && (letters.value?.isEmpty ?? false);

  return ref.watch(newMessageHintDismissedProvider).value == false &&
      isEmpty(ref.watch(availableMessagesProvider)) &&
      isEmpty(ref.watch(upcomingMessagesProvider));
}
