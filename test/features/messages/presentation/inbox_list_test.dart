import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/inbox_list.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;

  Future<void> pump(
    WidgetTester tester, {
    List<Override> extra = const [],
  }) => tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        messagesRepositoryProvider.overrideWithValue(repository),
        localNotificationsRepositoryProvider.overrideWithValue(
          FakeLocalNotificationsRepository(),
        ),
        readyNotificationTextProvider.overrideWithValue(
          (title: 'Ready', body: 'Tap', channelName: 'Ready'),
        ),
        ...extra,
      ],
      child: MaterialApp.router(
        localizationsDelegates: appLocalizationsDelegates,
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: InboxList()),
            ),
            GoRoute(
              path: '/messages/:id',
              builder: (_, state) =>
                  Text('Opened ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ),
    ),
  );

  setUp(() => repository = FakeMessagesRepository());

  testWidgets('shows progress while loading', (tester) async {
    await pump(
      tester,
      extra: [
        availableMessagesProvider.overrideWith(
          (_) => Completer<List<InboxItem>>().future,
        ),
      ],
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading your inbox…'), findsOneWidget);
  });

  testWidgets('an empty inbox explains when messages arrive', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  testWidgets('lists new messages before read ones, dates only', (
    tester,
  ) async {
    repository.available.addAll([
      released('read', openedAt: DateTime(2030, 1, 5)),
      AvailableMessage(
        id: 'new',
        body: 'secret text',
        scheduledFor: DateTime(2030, 3, 1, 9),
        timezone: 'Europe/Rome',
        createdAt: DateTime(2029, 7, 4),
        openedAt: null,
      ),
    ]);
    await pump(tester);
    await tester.pumpAndSettle();

    final newHeader = tester.getTopLeft(find.text('New')).dy;
    final readHeader = tester.getTopLeft(find.text('Read')).dy;
    final newItem = tester.getTopLeft(find.text('Arrived Mar 1, 2030')).dy;
    final readItem = tester.getTopLeft(find.text('Arrived Jan 1, 2030')).dy;
    expect(newHeader, lessThan(newItem));
    expect(newItem, lessThan(readHeader));
    expect(readHeader, lessThan(readItem));
    expect(find.text('Written on Jul 4, 2029'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
  });

  testWidgets('only read messages show no New section', (tester) async {
    repository.available.add(released('read', openedAt: DateTime(2030, 1, 5)));
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('New'), findsNothing);
    expect(find.text('Read'), findsOneWidget);
  });

  testWidgets('tapping a message opens it', (tester) async {
    repository.available.add(released('m1'));
    await pump(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arrived Jan 1, 2030'));
    await tester.pumpAndSettle();

    expect(find.text('Opened m1'), findsOneWidget);
  });

  testWidgets('an error offers retry', (tester) async {
    repository.error = const UnexpectedError();
    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsEn().errorUnexpected), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing has opened yet'), findsOneWidget);
  });

  group('delete', () {
    setUp(
      () => repository.available.addAll([
        released('read', openedAt: DateTime(2030, 1, 5)),
        AvailableMessage(
          id: 'new',
          body: 'Unread',
          scheduledFor: DateTime(2030, 3, 1, 9),
          timezone: 'Europe/Rome',
          createdAt: DateTime(2029, 7, 4),
          openedAt: null,
        ),
      ]),
    );

    Future<void> tapDelete(WidgetTester tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
    }

    testWidgets('only read messages offer it', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Delete'), findsOneWidget);
      final button = tester.getTopLeft(find.byTooltip('Delete')).dy;
      expect(
        button,
        greaterThan(tester.getTopLeft(find.text('Read')).dy),
      );
    });

    testWidgets('deletes a read message once confirmed', (tester) async {
      await tapDelete(tester);
      expect(find.text('Delete this message?'), findsOneWidget);
      expect(find.textContaining("can't be undone"), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['read']);
      expect(find.text('Message deleted.'), findsOneWidget);
      expect(find.text('Read'), findsNothing);
      expect(find.text('Arrived Mar 1, 2030'), findsOneWidget);
    });

    testWidgets('cancel keeps the message', (tester) async {
      await tapDelete(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deleted, isEmpty);
      expect(find.text('Arrived Jan 1, 2030'), findsOneWidget);
    });

    testWidgets('a failure keeps the message and says why', (tester) async {
      await tapDelete(tester);
      repository.deleteOpenedError = const ValidationError(
        ValidationProblem.notOpenedYet,
      );

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(
        find.text(AppLocalizationsEn().validationNotOpenedYet),
        findsOneWidget,
      );
      expect(find.text('Arrived Jan 1, 2030'), findsOneWidget);
    });
  });
}
