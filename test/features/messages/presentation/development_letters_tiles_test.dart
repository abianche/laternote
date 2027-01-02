import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/data/device_timezone.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/sample_attachments_repository.dart';
import 'package:laternote/features/messages/presentation/development_letters_tiles.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';
import '../sample_attachments.dart';

void main() {
  late FakeMessagesRepository messages;

  Future<void> pump(WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    messages = FakeMessagesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          messagesRepositoryProvider.overrideWithValue(messages),
          sampleAttachmentsRepositoryProvider.overrideWithValue(
            FakeSampleAttachmentsRepository(),
          ),
          localNotificationsRepositoryProvider.overrideWithValue(
            FakeLocalNotificationsRepository(),
          ),
          deviceTimezoneProvider.overrideWithValue(
            const AsyncData('Europe/Rome'),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: DevelopmentLettersTiles()),
        ),
      ),
    );
  }

  LetterRow letter(String id) => LetterRow(
    id: id,
    body: 'Body',
    scheduledFor: DateTime(2031),
    timezone: 'Europe/Rome',
    createdAt: DateTime(2029),
  );

  Future<void> deleteAll(WidgetTester tester, String answer) async {
    await tester.tap(find.text('Delete all letters'));
    await tester.pumpAndSettle();
    expect(find.textContaining("This can't be undone"), findsOneWidget);
    await tester.tap(find.text(answer));
    await tester.pumpAndSettle();
  }

  const unexpected = 'Something went wrong';

  testWidgets('adds the samples and says how many', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Add sample letters'));
    await tester.pumpAndSettle();

    expect(messages.letters, isNotEmpty);
    expect(find.text('${messages.letters.length} letters added'), findsOne);
  });

  testWidgets('says when the samples cannot be added', (tester) async {
    await pump(tester);
    messages.error = const UnexpectedError();

    await tester.tap(find.text('Add sample letters'));
    await tester.pumpAndSettle();

    expect(messages.letters, isEmpty);
    expect(find.textContaining(unexpected), findsOne);
  });

  testWidgets('deletes all letters once confirmed', (tester) async {
    await pump(tester);
    messages.letters.addAll([letter('a'), letter('b')]);

    await deleteAll(tester, 'Delete');

    expect(messages.letters, isEmpty);
    expect(find.text('2 letters deleted'), findsOne);

    await deleteAll(tester, 'Delete');
    expect(find.text('No letters to delete'), findsOne);
  });

  testWidgets('cancelling deletes nothing', (tester) async {
    await pump(tester);
    messages.letters.add(letter('a'));

    await deleteAll(tester, 'Cancel');

    expect(messages.letters, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says when the letters cannot be deleted', (tester) async {
    await pump(tester);
    messages.letters.add(letter('a'));
    messages.error = const UnexpectedError();

    await deleteAll(tester, 'Delete');

    expect(messages.letters, hasLength(1));
    expect(find.textContaining(unexpected), findsOne);
  });
}
