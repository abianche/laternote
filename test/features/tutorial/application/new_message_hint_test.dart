import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/application/upcoming_messages.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';
import 'package:laternote/features/tutorial/application/new_message_hint.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';

import '../../messages/fake_messages_repository.dart';
import '../fake_tutorial_repository.dart';

void main() {
  // The Sealed list follows the app's lifecycle.
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMessagesRepository messages;

  setUp(() => messages = FakeMessagesRepository());

  ProviderContainer container(FakeTutorialRepository tutorial) =>
      ProviderContainer.test(
        overrides: [
          tutorialRepositoryProvider.overrideWithValue(tutorial),
          messagesRepositoryProvider.overrideWithValue(messages),
        ],
      );

  /// Listens, as home does, so the lists stay alive while loading.
  Future<bool> shows(ProviderContainer c) async {
    c.listen(showNewMessageHintProvider, (_, _) {});
    await pumpEventQueue();
    return c.read(showNewMessageHintProvider);
  }

  test('shows on a fresh install with no letters', () async {
    final c = container(FakeTutorialRepository());

    expect(await shows(c), isTrue);
  });

  test('stays gone once dismissed', () async {
    final c = container(FakeTutorialRepository(hintDismissed: true));

    expect(await shows(c), isFalse);
  });

  test('does not show with a sealed letter', () async {
    messages.upcoming.add(
      ScheduledMessage(
        id: 'sealed',
        scheduledFor: DateTime(2030),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029),
      ),
    );
    final c = container(FakeTutorialRepository());

    expect(await shows(c), isFalse);
  });

  test('does not show with a letter in the inbox', () async {
    messages.available.add(
      AvailableMessage(
        id: 'ready',
        body: 'hi',
        scheduledFor: DateTime(2020),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2019),
        openedAt: null,
      ),
    );
    final c = container(FakeTutorialRepository());

    expect(await shows(c), isFalse);
  });

  test('does not show when the flag or the letters cannot be read', () async {
    expect(
      await shows(container(FakeTutorialRepository(failRead: true))),
      isFalse,
    );

    messages.error = const UnexpectedError();
    expect(
      await shows(container(FakeTutorialRepository())),
      isFalse,
    );
  });

  test('a reload keeps it, and a failed one hides it', () async {
    final c = container(FakeTutorialRepository());
    expect(await shows(c), isTrue);

    c.invalidate(availableMessagesProvider);
    expect(c.read(availableMessagesProvider).isLoading, isTrue);
    expect(c.read(showNewMessageHintProvider), isTrue);
    await pumpEventQueue();
    expect(c.read(showNewMessageHintProvider), isTrue);

    messages.error = const UnexpectedError();
    c.invalidate(availableMessagesProvider);
    await pumpEventQueue();
    expect(c.read(showNewMessageHintProvider), isFalse);
  });

  test('shows once all letters are deleted, if compose never opened', () async {
    messages.upcoming.add(
      ScheduledMessage(
        id: 'restored',
        scheduledFor: DateTime(2030),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029),
      ),
    );
    final c = container(FakeTutorialRepository());
    expect(await shows(c), isFalse);

    messages.upcoming.clear();
    c.invalidate(upcomingMessagesProvider);
    await pumpEventQueue();

    expect(c.read(showNewMessageHintProvider), isTrue);
  });

  test('dismissing hides it at once and saves', () async {
    final tutorial = FakeTutorialRepository();
    final c = container(tutorial);
    await shows(c);

    await c.read(newMessageHintDismissedProvider.notifier).dismiss();

    expect(await shows(c), isFalse);
    expect(tutorial.hintDismissed, isTrue);
  });

  test('dismissing hides it even if saving fails', () async {
    final c = container(FakeTutorialRepository(failSave: true));
    await shows(c);

    await c.read(newMessageHintDismissedProvider.notifier).dismiss();

    expect(await shows(c), isFalse);
  });
}
