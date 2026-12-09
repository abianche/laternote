import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/delete_opened_message_controller.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;
  late FakeLocalNotificationsRepository notifications;
  late ProviderContainer container;

  setUp(() {
    repository = FakeMessagesRepository()
      ..available.add(released('m1', openedAt: DateTime(2030, 2)));
    notifications = FakeLocalNotificationsRepository();
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
      ],
    );
    container.listen(deleteOpenedMessageControllerProvider, (_, _) {});
    container.listen(availableMessagesProvider, (_, _) {});
  });

  DeleteOpenedMessageController controller() =>
      container.read(deleteOpenedMessageControllerProvider.notifier);

  test('deletes the letter and refreshes the inbox', () async {
    expect(
      await container.read(availableMessagesProvider.future),
      hasLength(1),
    );

    final result = await controller().delete('m1');

    expect(result.hasError, isFalse);
    expect(repository.deleted, ['m1']);
    expect(await container.read(availableMessagesProvider.future), isEmpty);
  });

  test('clears the deleted letter\'s notification', () async {
    await controller().delete('m1');
    await pumpEventQueue();

    expect(notifications.calls, contains('cancel:m1'));
  });

  test('reports a failure and still refreshes the inbox', () async {
    await container.read(availableMessagesProvider.future);
    final listsBefore = repository.listCalls;
    repository.error = const ValidationError(ValidationProblem.notOpenedYet);

    final result = await controller().delete('m1');

    expect(result.error, isA<ValidationError>());
    expect(
      container.read(deleteOpenedMessageControllerProvider).error,
      isA<ValidationError>(),
    );
    repository.error = null;
    await container.read(availableMessagesProvider.future);
    expect(repository.listCalls, listsBefore + 1);
    expect(notifications.calls, isNot(contains('cancel:m1')));
  });

  test('ignores a second delete while one is running', () async {
    repository.deleteOpenedGate = Completer<void>();

    final first = controller().delete('m1');
    final second = await controller().delete('m1');
    repository.deleteOpenedGate!.complete();
    await first;

    expect(second.isLoading, isTrue);
    expect(repository.deleted, ['m1']);
  });
}
