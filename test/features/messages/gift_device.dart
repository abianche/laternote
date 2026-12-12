import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/give_letter.dart';
import 'package:laternote/features/messages/application/receive_letter.dart';
import 'package:laternote/features/messages/data/giver_name_repository.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/opened_files_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../notifications/fake_local_notifications_repository.dart';
import 'fake_letter_file_repository.dart';
import 'fake_opened_files_repository.dart';

final giftNow = DateTime.utc(2030, 1, 1, 12);

/// A device with a real in-memory database, to give and receive letters.
class GiftDevice {
  GiftDevice()
    : db = AppDatabase(NativeDatabase.memory()),
      files = FakeLetterFileRepository(),
      opened = FakeOpenedFilesRepository(),
      notifications = FakeLocalNotificationsRepository() {
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        letterFileRepositoryProvider.overrideWithValue(files),
        openedFilesRepositoryProvider.overrideWithValue(opened),
        localNotificationsRepositoryProvider.overrideWithValue(notifications),
        giverNameRepositoryProvider.overrideWithValue(
          GiverNameRepository(const FlutterSecureStorage()),
        ),
        clockProvider.overrideWithValue(() => now),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
        readyFromNotificationTitleProvider.overrideWithValue(
          (sender) => 'From $sender',
        ),
      ],
    );
    container
      ..listen(giveLetterProvider, (_, _) {})
      ..listen(receiveLetterProvider, (_, _) {});
    addTearDown(db.close);
  }

  final AppDatabase db;
  final FakeLetterFileRepository files;
  final FakeOpenedFilesRepository opened;
  final FakeLocalNotificationsRepository notifications;
  late final ProviderContainer container;
  DateTime now = giftNow;

  GiveLetter get give => container.read(giveLetterProvider.notifier);
  ReceiveLetter get receive => container.read(receiveLetterProvider.notifier);
  AsyncValue<LetterGiven?> get giveState => container.read(giveLetterProvider);
  AsyncValue<LetterReceived?> get receiveState =>
      container.read(receiveLetterProvider);

  Future<List<LetterRow>> letters() => db.select(db.letters).get();

  /// Stores a letter of the user's own opening [after] from now, or, with
  /// [openWhen], when the user chooses.
  Future<void> seal(
    String id, {
    Duration after = const Duration(days: 1),
    String? openWhen,
    Uint8List? image,
    Uint8List? audio,
  }) => db
      .into(db.letters)
      .insert(
        LetterRow(
          id: id,
          body: 'Body of $id',
          scheduledFor: openWhen == null ? now.add(after) : null,
          openWhen: openWhen,
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2029, 6, 1),
          place: 'Turin',
          image: image,
          audio: audio,
        ),
      );

  /// Gives letter [id] as [sender], with simple labels.
  Future<bool> giveAs(String id, String sender) => give.give(
    id,
    sender,
    fileLabel: (from) => 'Letter from $from',
    text: (from) => 'A letter from $from',
  );
}
