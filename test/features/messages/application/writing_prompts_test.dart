import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/writing_prompts.dart';
import 'package:laternote/features/messages/data/writing_prompts_repository.dart';

import '../fake_writing_prompts_repository.dart';

void main() {
  ProviderContainer container(
    WritingPromptsRepository repository, {
    int seed = 1,
  }) => ProviderContainer.test(
    overrides: [
      writingPromptsRepositoryProvider.overrideWithValue(repository),
      writingPromptRandomProvider.overrideWithValue(Random(seed)),
    ],
  );

  group('enabled', () {
    test('reads the saved setting', () async {
      final c = container(FakeWritingPromptsRepository(enabled: false));

      expect(await c.read(writingPromptsEnabledProvider.future), isFalse);
    });

    test('a failed read counts as on', () async {
      final c = container(
        FakeWritingPromptsRepository(enabled: false, failRead: true),
      );

      expect(await c.read(writingPromptsEnabledProvider.future), isTrue);
    });

    test('turning them off updates the state and saves', () async {
      final repository = FakeWritingPromptsRepository();
      final c = container(repository);
      await c.read(writingPromptsEnabledProvider.future);

      await c.read(writingPromptsEnabledProvider.notifier).set(enabled: false);

      expect(c.read(writingPromptsEnabledProvider).value, isFalse);
      expect(repository.enabled, isFalse);
    });

    test('a setting that cannot be saved still applies, and throws', () async {
      final c = container(FakeWritingPromptsRepository(failSave: true));
      await c.read(writingPromptsEnabledProvider.future);

      await expectLater(
        c.read(writingPromptsEnabledProvider.notifier).set(enabled: false),
        throwsA(isA<UnexpectedError>()),
      );

      expect(c.read(writingPromptsEnabledProvider).value, isFalse);
    });
  });

  group('prompt', () {
    test('picks a prompt in range', () {
      for (var seed = 0; seed < 50; seed++) {
        final c = container(FakeWritingPromptsRepository(), seed: seed);
        final index = c.read(writingPromptProvider);

        expect(index, inInclusiveRange(0, writingPromptCount - 1));
      }
    });

    test('another is always a different prompt in range', () {
      final c = container(FakeWritingPromptsRepository());
      c.listen(writingPromptProvider, (_, _) {});

      for (var i = 0; i < 200; i++) {
        final before = c.read(writingPromptProvider);
        c.read(writingPromptProvider.notifier).next();
        final after = c.read(writingPromptProvider);

        expect(after, isNot(before));
        expect(after, inInclusiveRange(0, writingPromptCount - 1));
      }
    });

    test('dismissing hides it, and another does not bring it back', () {
      final c = container(FakeWritingPromptsRepository());
      c.listen(writingPromptProvider, (_, _) {});

      c.read(writingPromptProvider.notifier).dismiss();
      c.read(writingPromptProvider.notifier).next();

      expect(c.read(writingPromptProvider), isNull);
    });
  });
}
