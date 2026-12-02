import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/tutorial_repository.dart';

part 'tutorial_seen.g.dart';

/// Whether the first-launch tutorial is done with. The tutorial must never
/// keep anyone from home, so storage failures are not surfaced.
@Riverpod(keepAlive: true)
class TutorialSeen extends _$TutorialSeen {
  @override
  Future<bool> build() async {
    try {
      return await ref.watch(tutorialRepositoryProvider).isSeen();
    } on AppError {
      return true;
    }
  }

  /// Moves on at once, then saves. If saving fails, the tutorial shows again
  /// on the next launch.
  Future<void> markSeen() async {
    state = const AsyncData(true);
    try {
      await ref.read(tutorialRepositoryProvider).markSeen();
    } on AppError {
      // Nothing to undo or tell: the user is already home.
    }
  }
}
