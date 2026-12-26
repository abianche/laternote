import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/limits.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/application/reply_controller.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';

import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeMessagesRepository()
      ..available.add(released('m1', openedAt: DateTime(2030, 2)));
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [messagesRepositoryProvider.overrideWithValue(repository)],
    );
    container.listen(replyControllerProvider('m1'), (_, _) {});
    container.listen(openedMessageProvider('m1'), (_, _) {});
  });

  ReplyController controller() =>
      container.read(replyControllerProvider('m1').notifier);
  Future<String?> shown() async =>
      (await container.read(openedMessageProvider('m1').future))?.reply?.text;

  test('saves the trimmed reply and refreshes the letter', () async {
    expect(await shown(), isNull);

    final result = await controller().save(' We made it\n');

    expect(result.hasError, isFalse);
    expect(await shown(), 'We made it');
  });

  for (final (name, text, problem) in [
    ('a blank reply', ' \n ', ValidationProblem.replyEmpty),
    (
      'a reply over the limit',
      'x' * (maxReplyLength + 1),
      ValidationProblem.replyTooLong,
    ),
  ]) {
    test('$name is not saved', () async {
      final result = await controller().save(text);

      expect((result.error! as ValidationError).problem, problem);
      expect(repository.replies, isEmpty);
    });
  }

  test('counts code points, trimmed', () {
    expect(validateReply(' ${'🧶' * maxReplyLength} '), isNull);
  });

  test('deletes the reply and refreshes the letter', () async {
    await controller().save('We made it');
    expect(await shown(), 'We made it');

    await controller().delete();

    expect(await shown(), isNull);
  });

  test('a failure is reported and leaves the shown letter alone', () async {
    await shown();
    final reads = repository.getCalls;
    repository.error = const UnexpectedError();

    final result = await controller().save('We made it');
    await pumpEventQueue();

    expect(result.error, isA<UnexpectedError>());
    expect(repository.getCalls, reads);
  });

  test('ignores a second save while one is running', () async {
    repository.saveReplyGate = Completer<void>();

    final first = controller().save('First');
    final second = await controller().save('Second');
    repository.saveReplyGate!.complete();
    await first;

    expect(second.isLoading, isTrue);
    expect(repository.replies, ['First']);
  });
}
