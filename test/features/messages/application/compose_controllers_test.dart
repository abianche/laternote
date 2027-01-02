import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/messages/application/compose_controllers.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/application/message_draft.dart';
import 'package:laternote/features/messages/application/upcoming_messages.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_image_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_draft_repository.dart';
import '../fake_letter_image_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  // The Sealed list follows the app's lifecycle.
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2030, 1, 1, 12);
  late FakeMessagesRepository repository;
  late FakeDraftRepository drafts;
  late FakeLetterImageRepository images;
  late FakeLocalNotificationsRepository notifications;
  late ProviderContainer container;

  setUp(() {
    repository = FakeMessagesRepository();
    drafts = FakeDraftRepository();
    images = FakeLetterImageRepository();
    notifications = FakeLocalNotificationsRepository();
    container = ProviderContainer.test(
      overrides: [
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
        messagesRepositoryProvider.overrideWithValue(repository),
        draftRepositoryProvider.overrideWithValue(drafts),
        letterImageRepositoryProvider.overrideWithValue(images),
        clockProvider.overrideWithValue(() => now),
        deviceTimezoneProvider.overrideWithValue(
          const AsyncData('Europe/Rome'),
        ),
      ],
    );
    container.listen(sealMessageControllerProvider, (_, _) {});
  });

  Future<ComposeDraft> loadDraft() async {
    container.listen(composeDraftProvider, (_, _) {});
    await container.read(composeDraftProvider.future);
    return container.read(composeDraftProvider.notifier);
  }

  Future<AsyncValue<MessageDraft?>> seal(MessageDraft draft) async {
    await container.read(sealMessageControllerProvider.notifier).seal(draft);
    return container.read(sealMessageControllerProvider);
  }

  test('ComposeDraft starts empty without a saved draft', () async {
    await loadDraft();

    final draft = container.read(composeDraftProvider).requireValue;
    expect(draft.body, '');
    expect(draft.deliverAt, isNull);
  });

  test('ComposeDraft restores the saved draft', () async {
    final at = now.add(const Duration(days: 1));
    drafts.stored = (
      body: 'Saved',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await loadDraft();

    final draft = container.read(composeDraftProvider).requireValue;
    expect(draft.body, 'Saved');
    expect(draft.deliverAt, at);
  });

  test('ComposeDraft autosaves edits locally', () async {
    final at = now.add(const Duration(days: 1));
    final notifier = await loadDraft();

    notifier.setDeliverAt(at);
    await Future<void>.delayed(Duration.zero);
    expect(drafts.stored, (
      body: '',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));

    notifier
      ..setBody('H')
      ..setBody('Hi');
    expect(drafts.stored?.body, '');
    await Future<void>.delayed(draftSaveDelay * 2);
    expect(drafts.stored, (
      body: 'Hi',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));
    expect(drafts.saves, 2);
    expect(repository.calls, isEmpty);
  });

  test('ComposeDraft restores the saved place', () async {
    drafts.stored = (
      body: '',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: 'Turin',
    );
    await loadDraft();

    expect(container.read(composeDraftProvider).requireValue.place, 'Turin');
  });

  test('ComposeDraft autosaves the place trimmed, and blank as none', () async {
    final notifier = await loadDraft();

    notifier.setPlace('  On the balcony, Turin ');
    expect(
      container.read(composeDraftProvider).requireValue.place,
      '  On the balcony, Turin ',
    );
    await Future<void>.delayed(draftSaveDelay * 2);
    expect(drafts.stored?.place, 'On the balcony, Turin');

    notifier.setPlace('   ');
    await Future<void>.delayed(draftSaveDelay * 2);
    expect(drafts.stored?.place, isNull);
  });

  test('ComposeDraft saves a pending edit when disposed', () async {
    final sub = container.listen(composeDraftProvider, (_, _) {});
    await container.read(composeDraftProvider.future);
    container.read(composeDraftProvider.notifier).setBody('Hi');

    sub.close();
    await Future<void>.delayed(Duration.zero);

    expect(drafts.stored?.body, 'Hi');
  });

  test('ComposeDraft.clear discards the draft and any pending save', () async {
    drafts.stored = (
      body: 'Saved',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    final notifier = await loadDraft();
    notifier.setBody('Edited');

    await notifier.clear();
    await Future<void>.delayed(draftSaveDelay * 2);

    expect(drafts.stored, isNull);
    expect(container.read(composeDraftProvider).requireValue.body, '');
  });

  test('seals a valid draft with the device zone', () async {
    final at = now.add(const Duration(hours: 1));
    await loadDraft();
    final draft = MessageDraft(body: 'Hi', deliverAt: at);
    final state = await seal(draft);

    expect(state, AsyncData<MessageDraft?>(draft));
    expect(repository.calls.single, (
      body: 'Hi',
      scheduledFor: at,
      timezone: 'Europe/Rome',
    ));
  });

  test('seals the place trimmed', () async {
    final at = now.add(const Duration(hours: 1));
    await loadDraft();
    await seal(
      MessageDraft(
        body: 'Hi',
        deliverAt: at,
        opensWhenChosen: false,
        openWhen: '',
        place: ' Turin ',
      ),
    );

    expect(repository.places.single, 'Turin');
  });

  test('seals a blank place as none', () async {
    final at = now.add(const Duration(hours: 1));
    await loadDraft();
    await seal(
      MessageDraft(
        body: 'Hi',
        deliverAt: at,
        opensWhenChosen: false,
        openWhen: '',
        place: '  ',
      ),
    );

    expect(repository.places.single, isNull);
  });

  test('sealing schedules its notification', () async {
    final at = now.add(const Duration(hours: 1));
    await loadDraft();
    await seal(MessageDraft(body: 'Hi', deliverAt: at));
    await pumpEventQueue();

    expect(notifications.pending, {'sealed-1': at});
  });

  test('a seal whose notification fails still succeeds', () async {
    final at = now.add(const Duration(hours: 1));
    notifications.error = const UnexpectedError();
    await loadDraft();
    final state = await seal(MessageDraft(body: 'Hi', deliverAt: at));
    await pumpEventQueue();

    expect(state.value?.deliverAt, at);
    expect(notifications.pending, isEmpty);
  });

  test('sealing deletes the local draft', () async {
    final at = now.add(const Duration(hours: 1));
    drafts.stored = (
      body: 'Hi',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await loadDraft();

    await seal(MessageDraft(body: 'Hi', deliverAt: at));

    expect(drafts.stored, isNull);
  });

  test('sealing deletes the place with the draft', () async {
    final at = now.add(const Duration(hours: 1));
    drafts.stored = (
      body: 'Hi',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: 'Turin',
    );
    await loadDraft();

    await seal(
      MessageDraft(
        body: 'Hi',
        deliverAt: at,
        opensWhenChosen: false,
        openWhen: '',
        place: 'Turin',
      ),
    );

    expect(drafts.stored, isNull);
    expect(container.read(composeDraftProvider).requireValue.place, '');
  });

  test('sealing refreshes the upcoming list', () async {
    await loadDraft();
    container.listen(upcomingMessagesProvider, (_, _) {});
    expect(await container.read(upcomingMessagesProvider.future), isEmpty);

    await seal(
      MessageDraft(body: 'Hi', deliverAt: now.add(const Duration(hours: 1))),
    );

    final upcoming = await container.read(upcomingMessagesProvider.future);
    expect(upcoming.single.scheduledFor, now.add(const Duration(hours: 1)));
  });

  test('rejects empty content without saving', () async {
    final state = await seal(
      MessageDraft(body: ' ', deliverAt: now.add(const Duration(hours: 1))),
    );

    expect(state.error, isA<ValidationError>());
    expect(repository.calls, isEmpty);
  });

  test('rejects a time that passed during review', () async {
    final state = await seal(MessageDraft(body: 'Hi', deliverAt: now));

    expect(state.error, isA<ValidationError>());
    expect(repository.calls, isEmpty);
  });

  test('surfaces save failures and keeps the draft', () async {
    drafts.stored = (
      body: 'Hi',
      deliverAt: now.add(const Duration(hours: 1)),
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    await loadDraft();
    repository.error = const UnexpectedError();
    final state = await seal(
      MessageDraft(body: 'Hi', deliverAt: now.add(const Duration(hours: 1))),
    );

    expect(state.error, isA<UnexpectedError>());
    expect(drafts.stored, isNotNull);
  });

  test('ComposeDraft reports a failed save until one succeeds', () async {
    container.listen(draftSaveFailedProvider, (_, _) {});
    final notifier = await loadDraft();
    drafts.saveError = Exception('disk full');

    notifier.setDeliverAt(now.add(const Duration(days: 1)));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(draftSaveFailedProvider), isTrue);

    drafts.saveError = null;
    notifier.setBody('Hi');
    await Future<void>.delayed(draftSaveDelay * 2);
    expect(container.read(draftSaveFailedProvider), isFalse);
  });

  test('ComposeDraft.flush saves a pending edit now', () async {
    final notifier = await loadDraft();
    notifier
      ..setBody('Hi')
      ..flush();
    await Future<void>.delayed(Duration.zero);

    expect(drafts.stored?.body, 'Hi');
    expect(drafts.saves, 1);
  });

  test('a seal whose local clear fails still succeeds, once', () async {
    final at = now.add(const Duration(hours: 1));
    drafts.stored = (
      body: 'Hi',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    );
    drafts.clearError = Exception('keychain locked');
    await loadDraft();

    expect(
      (await seal(MessageDraft(body: 'Hi', deliverAt: at))).value,
      isNotNull,
    );
    await seal(MessageDraft(body: 'Hi', deliverAt: at));

    expect(repository.calls, hasLength(1));
  });

  group('image', () {
    final image = Uint8List.fromList([1, 2, 3]);

    Future<AsyncValue<void>> pick() async {
      container.listen(attachImageControllerProvider, (_, _) {});
      await container.read(attachImageControllerProvider.notifier).pick();
      return container.read(attachImageControllerProvider);
    }

    test('ComposeDraft restores the saved image', () async {
      drafts.image = image;
      await loadDraft();

      expect(container.read(composeDraftProvider).requireValue.image, image);
    });

    test('a picked image is attached to the draft and saved', () async {
      drafts.stored = (
        body: 'Hi',
        deliverAt: null,
        opensWhenChosen: false,
        openWhen: '',
        place: null,
      );
      await loadDraft();
      images.picked = image;

      expect(await pick(), isA<AsyncData<void>>());
      final draft = container.read(composeDraftProvider).requireValue;
      expect(draft.image, image);
      expect(draft.body, 'Hi');
      expect(drafts.image, image);
    });

    test('a cancelled pick changes nothing', () async {
      drafts.image = image;
      await loadDraft();

      expect(await pick(), isA<AsyncData<void>>());
      expect(container.read(composeDraftProvider).requireValue.image, image);
      expect(drafts.image, image);
    });

    test('a failed pick is reported and attaches nothing', () async {
      await loadDraft();
      images.error = const ImageError();

      expect((await pick()).error, isA<ImageError>());
      expect(container.read(composeDraftProvider).requireValue.image, isNull);
    });

    test('a pick in progress is not started again', () async {
      await loadDraft();
      images.gate = Completer();
      final notifier = container.read(attachImageControllerProvider.notifier);
      container.listen(attachImageControllerProvider, (_, _) {});

      final first = notifier.pick();
      unawaited(notifier.pick());
      images.gate!.complete();
      await first;

      expect(images.picks, 1);
    });

    test('setImage(null) removes it from the draft and the device', () async {
      drafts.image = image;
      final notifier = await loadDraft();

      await notifier.setImage(null);

      expect(container.read(composeDraftProvider).requireValue.image, isNull);
      expect(drafts.image, isNull);
    });

    test('a failed image save is reported', () async {
      container.listen(draftSaveFailedProvider, (_, _) {});
      final notifier = await loadDraft();
      drafts.imageError = Exception('disk full');

      await notifier.setImage(image);

      expect(container.read(draftSaveFailedProvider), isTrue);
      expect(container.read(composeDraftProvider).requireValue.image, image);
    });

    for (final (name, before, after) in [
      ('save', null, image),
      ('removal', image, null),
    ]) {
      test('a failed image $name is retried by the next edits until it '
          'succeeds', () async {
        container.listen(draftSaveFailedProvider, (_, _) {});
        drafts.image = before;
        final notifier = await loadDraft();
        drafts.imageError = Exception('disk full');
        await notifier.setImage(after);

        notifier.setDeliverAt(now.add(const Duration(days: 1)));
        await pumpEventQueue();
        expect(drafts.stored, isNotNull);
        expect(drafts.imageSaves, 2);
        expect(container.read(draftSaveFailedProvider), isTrue);

        drafts.imageError = null;
        notifier.setDeliverAt(now.add(const Duration(days: 2)));
        await pumpEventQueue();
        expect(drafts.image, after);
        expect(container.read(draftSaveFailedProvider), isFalse);

        notifier.setDeliverAt(now.add(const Duration(days: 3)));
        await pumpEventQueue();
        expect(drafts.imageSaves, 3, reason: 'a saved image is not rewritten');
      });
    }

    test('an image save retries text that failed to save', () async {
      container.listen(draftSaveFailedProvider, (_, _) {});
      final notifier = await loadDraft();
      final at = now.add(const Duration(days: 1));
      drafts.saveError = Exception('disk full');
      notifier.setDeliverAt(at);
      await pumpEventQueue();

      await notifier.setImage(image);
      expect(drafts.image, image);
      expect(container.read(draftSaveFailedProvider), isTrue);

      drafts.saveError = null;
      await notifier.setImage(null);
      expect(drafts.stored?.deliverAt, at);
      expect(container.read(draftSaveFailedProvider), isFalse);
    });

    test('clearing the draft drops a pending image retry', () async {
      final notifier = await loadDraft();
      drafts.imageError = Exception('disk full');
      await notifier.setImage(image);

      await notifier.clear();
      notifier.setDeliverAt(now.add(const Duration(days: 1)));
      await pumpEventQueue();

      expect(drafts.imageSaves, 1);
      expect(drafts.image, isNull);
    });

    test('body edits keep the image', () async {
      drafts.image = image;
      final notifier = await loadDraft();

      notifier
        ..setBody('Hi')
        ..setDeliverAt(now.add(const Duration(days: 1)));

      expect(container.read(composeDraftProvider).requireValue.image, image);
    });

    test('sealing saves the image with the letter and clears it', () async {
      final at = now.add(const Duration(hours: 1));
      drafts.image = image;
      await loadDraft();

      await seal(MessageDraft(body: 'Hi', deliverAt: at, image: image));

      expect(repository.images.single, image);
      expect(drafts.image, isNull);
    });

    test('ComposeDraft.clear deletes the image', () async {
      drafts.image = image;
      final notifier = await loadDraft();

      await notifier.clear();

      expect(container.read(composeDraftProvider).requireValue.image, isNull);
      expect(drafts.image, isNull);
    });
  });

  group('audio', () {
    final audio = Uint8List.fromList([1, 2, 3]);

    test('is restored, and kept by other edits', () async {
      drafts.audio = audio;
      final notifier = await loadDraft();

      notifier
        ..setBody('Hi')
        ..setDeliverAt(now.add(const Duration(days: 1)));
      await notifier.setImage(Uint8List.fromList([9]));

      expect(container.read(composeDraftProvider).requireValue.audio, audio);
    });

    test('a failed save is reported and retried by the next edit', () async {
      container.listen(draftSaveFailedProvider, (_, _) {});
      final notifier = await loadDraft();
      drafts.audioError = Exception('disk full');
      await notifier.setAudio(audio);
      expect(container.read(draftSaveFailedProvider), isTrue);

      drafts.audioError = null;
      notifier.setDeliverAt(now.add(const Duration(days: 1)));
      await pumpEventQueue();

      expect(drafts.audio, audio);
      expect(container.read(draftSaveFailedProvider), isFalse);
    });

    test('is sealed with the letter and cleared', () async {
      drafts.audio = audio;
      await loadDraft();

      await seal(
        MessageDraft(
          body: 'Hi',
          deliverAt: now.add(const Duration(hours: 1)),
          audio: audio,
        ),
      );

      expect(repository.audios.single, audio);
      expect(drafts.audio, isNull);
    });

    test('does not replace the text', () async {
      final state = await seal(
        MessageDraft(
          deliverAt: now.add(const Duration(hours: 1)),
          audio: audio,
        ),
      );

      expect(state.error, isA<ValidationError>());
      expect(repository.calls, isEmpty);
    });
  });
}
