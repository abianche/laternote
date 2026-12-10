import 'dart:math';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/writing_prompts_repository.dart';

part 'writing_prompts.g.dart';

/// How many writing prompts the app has; presentation holds their text.
const writingPromptCount = 30;

/// Whether compose offers writing prompts. A setting that can't be read
/// counts as on.
@Riverpod(keepAlive: true)
class WritingPromptsEnabled extends _$WritingPromptsEnabled {
  @override
  Future<bool> build() async {
    try {
      return await ref.watch(writingPromptsRepositoryProvider).load();
    } on AppError {
      return true;
    }
  }

  /// Applies [enabled] at once, then saves it. If saving fails, it stays
  /// until the app closes and the [AppError] is thrown.
  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    await ref.read(writingPromptsRepositoryProvider).save(enabled: enabled);
  }
}

/// Picks prompts. Overridden in tests to make the pick predictable.
@riverpod
Random writingPromptRandom(Ref ref) => Random();

/// The index of the prompt compose shows, picked at random, or null once
/// dismissed. A new one is picked each time compose opens.
@riverpod
class WritingPrompt extends _$WritingPrompt {
  @override
  int? build() =>
      ref.watch(writingPromptRandomProvider).nextInt(writingPromptCount);

  /// Shows a different prompt, picked at random.
  void next() {
    final current = state;
    if (current == null) return;
    final step =
        1 +
        ref.read(writingPromptRandomProvider).nextInt(writingPromptCount - 1);
    state = (current + step) % writingPromptCount;
  }

  void dismiss() => state = null;
}
