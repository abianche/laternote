import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/tutorial/application/tutorial_seen.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';

import '../fake_tutorial_repository.dart';

void main() {
  ProviderContainer container(FakeTutorialRepository repository) =>
      ProviderContainer.test(
        overrides: [tutorialRepositoryProvider.overrideWithValue(repository)],
      );

  for (final seen in [false, true]) {
    test('reads seen: $seen', () async {
      final c = container(FakeTutorialRepository(seen: seen));

      expect(await c.read(tutorialSeenProvider.future), seen);
    });
  }

  test('a failed read counts as seen', () async {
    final c = container(FakeTutorialRepository(failRead: true));

    expect(await c.read(tutorialSeenProvider.future), isTrue);
  });

  test('marking seen updates the state and saves', () async {
    final repository = FakeTutorialRepository();
    final c = container(repository);
    await c.read(tutorialSeenProvider.future);

    await c.read(tutorialSeenProvider.notifier).markSeen();

    expect(c.read(tutorialSeenProvider).value, isTrue);
    expect(repository.seen, isTrue);
  });

  test('marking seen moves on even if saving fails', () async {
    final c = container(FakeTutorialRepository(failSave: true));
    await c.read(tutorialSeenProvider.future);

    await c.read(tutorialSeenProvider.notifier).markSeen();

    expect(c.read(tutorialSeenProvider).value, isTrue);
  });
}
