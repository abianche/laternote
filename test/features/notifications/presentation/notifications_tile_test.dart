import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/notifications_tile.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_local_notifications_repository.dart';

void main() {
  late FakeLocalNotificationsRepository notifications;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localNotificationsRepositoryProvider.overrideWithValue(notifications),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: NotificationsTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows when they are on', (tester) async {
    notifications = FakeLocalNotificationsRepository();
    await pump(tester);

    expect(find.textContaining('On.'), findsOneWidget);
  });

  testWidgets('does nothing on tap when they are on', (
    tester,
  ) async {
    notifications = FakeLocalNotificationsRepository();
    await pump(tester);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    expect(notifications.calls, isEmpty);
  });

  testWidgets('opens the device settings when denied', (tester) async {
    notifications = FakeLocalNotificationsRepository(
      status: NotificationAccess.denied,
    );
    await pump(tester);
    expect(find.textContaining('device settings'), findsOneWidget);

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    expect(notifications.calls, ['openSettings']);
  });

  testWidgets('turns them on while undecided', (tester) async {
    notifications = FakeLocalNotificationsRepository(
      status: NotificationAccess.notDetermined,
    );
    await pump(tester);
    expect(find.text('Off. Tap to turn on.'), findsOneWidget);

    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    expect(notifications.calls, ['requestPermission']);
    expect(find.textContaining('On.'), findsOneWidget);
  });
}
