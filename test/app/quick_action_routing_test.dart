import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/quick_action_routing.dart';
import 'package:laternote/app/router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/app_lock/application/app_lock.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:laternote/features/home/data/quick_actions_repository.dart';
import 'package:laternote/features/tutorial/application/tutorial_seen.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../features/app_lock/fake_app_lock_repository.dart';
import '../features/home/fake_quick_actions_repository.dart';
import '../features/tutorial/fake_tutorial_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeQuickActionsRepository actions;
  late FakeTutorialRepository tutorial;
  late FakeAppLockRepository appLock;
  late GoRouter router;
  late ProviderContainer container;

  String location() => router.routeInformationProvider.value.uri.toString();

  Future<void> start() async {
    container = ProviderContainer.test(
      overrides: [
        appLockRepositoryProvider.overrideWithValue(appLock),
        quickActionsRepositoryProvider.overrideWithValue(actions),
        tutorialRepositoryProvider.overrideWithValue(tutorial),
        routerProvider.overrideWithValue(router),
      ],
    );
    container.listen(quickActionRoutingProvider, (_, _) {});
    await pumpEventQueue();
  }

  Future<void> use(QuickAction action) async {
    actions.use(action);
    await pumpEventQueue();
  }

  setUp(() {
    actions = FakeQuickActionsRepository();
    tutorial = FakeTutorialRepository(seen: true);
    appLock = FakeAppLockRepository();
    router = GoRouter(
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, _) => const SizedBox(),
          routes: [
            GoRoute(
              path: 'compose',
              builder: (_, _) => const SizedBox(),
              routes: [
                GoRoute(path: 'review', builder: (_, _) => const SizedBox()),
              ],
            ),
            GoRoute(path: 'settings', builder: (_, _) => const SizedBox()),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
  });

  test('offers the actions with their titles', () async {
    await start();

    expect(actions.titles!(QuickAction.sealLetter), 'Seal a letter');
    expect(actions.titles!(QuickAction.sealedLetters), 'Sealed letters');
  });

  test('the action that launched the app opens its screen', () async {
    actions.launchAction = QuickAction.sealLetter;
    await start();

    expect(location(), Routes.compose);
  });

  test('an action waits for the unlock', () async {
    appLock.enabled = true;
    actions.launchAction = QuickAction.sealLetter;
    await start();
    expect(location(), Routes.home);

    await container.read(appLockProvider.notifier).unlock((
      title: '',
      reason: '',
    ));
    await pumpEventQueue();

    expect(location(), Routes.compose);
  });

  test('actions used while it runs open their screens', () async {
    await start();
    router.go('/settings');

    await use(QuickAction.sealedLetters);
    expect(location(), Routes.sealed);

    await use(QuickAction.sealLetter);
    expect(location(), Routes.compose);
  });

  testWidgets('back from compose goes home', (tester) async {
    await tester.runAsync(start);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.runAsync(() => use(QuickAction.sealLetter));
    await tester.pumpAndSettle();

    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(location(), Routes.home);
  });

  test('Seal a letter leaves the review screen alone', () async {
    await start();
    router.go(Routes.composeReview);
    await pumpEventQueue();

    await use(QuickAction.sealLetter);

    expect(location(), Routes.composeReview);
  });

  test('before the tutorial, home shows it and the screen opens once it is '
      'done', () async {
    tutorial = FakeTutorialRepository();
    actions.launchAction = QuickAction.sealLetter;
    await start();

    expect(location(), Routes.home);

    await container.read(tutorialSeenProvider.notifier).markSeen();
    await pumpEventQueue();

    expect(location(), Routes.compose);
  });

  test('a failing plugin leaves the app as it is', () async {
    actions.error = const UnexpectedError();
    await start();

    expect(location(), Routes.home);
  });
}
