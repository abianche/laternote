// The app with fixed sample letters, date and time, kept in memory: nothing is
// read from or written to the device's storage.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laternote/app/app.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/features/notifications/fake_local_notifications_repository.dart';
import '../../test/features/tutorial/fake_tutorial_repository.dart';

final _now = DateTime(2026, 11, 28, 9, 41);

LetterRow _letter(
  String id, {
  required DateTime written,
  required DateTime arrived,
  bool read = true,
}) => LetterRow(
  id: id,
  body: 'Dear future me,',
  scheduledFor: arrived,
  timezone: 'Europe/Rome',
  createdAt: written,
  openedAt: read ? arrived : null,
);

final _letters = [
  _letter(
    'new',
    written: DateTime(2026, 6, 1),
    arrived: DateTime(2026, 11, 27, 9),
    read: false,
  ),
  _letter(
    'year',
    written: DateTime(2025, 11, 28),
    arrived: DateTime(2026, 11, 25, 9),
  ),
  _letter(
    'older',
    written: DateTime(2025, 10, 24),
    arrived: DateTime(2026, 10, 24, 9),
  ),
];

final _database = AppDatabase(NativeDatabase.memory());

/// A fresh app on the inbox. Give it a new [key] to start over.
Future<Widget> sampleApp({Key? key}) async {
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(_database),
      clockProvider.overrideWithValue(() => _now),
      tutorialRepositoryProvider.overrideWithValue(
        FakeTutorialRepository(seen: true),
      ),
      localNotificationsRepositoryProvider.overrideWithValue(
        FakeLocalNotificationsRepository(),
      ),
    ],
  );
  await container.read(messagesRepositoryProvider).importLetters(_letters);
  return UncontrolledProviderScope(
    key: key,
    container: container,
    child: const LaternoteApp(),
  );
}
