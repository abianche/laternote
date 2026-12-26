import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/app_lock/application/app_lock.dart';
import '../features/home/data/quick_actions_repository.dart';
import '../features/home/presentation/quick_action_titles.dart';
import '../features/messages/application/guest_mode.dart';
import '../features/tutorial/application/tutorial_seen.dart';
import 'router.dart';
import 'routes.dart';

part 'quick_action_routing.g.dart';

/// Offers the app icon's quick actions and opens the screen of each one
/// used, the one that launched the app and any used while it runs. Until
/// the first-launch tutorial is done with, home shows it and the screen
/// opens once it is. While the app is locked it waits for the unlock,
/// and while guests have the phone, until they are done.
@Riverpod(keepAlive: true)
void quickActionRouting(Ref ref) {
  String? pending;

  void go(String location) {
    final router = ref.read(routerProvider);
    // Compose already shows the draft; staying also leaves the review
    // screen, and a seal in progress, alone.
    if (location == Routes.compose &&
        router.routeInformationProvider.value.uri.path.startsWith(
          Routes.compose,
        )) {
      return;
    }
    router.go(location);
  }

  ref.listen(tutorialSeenProvider, (_, next) {
    if (next case AsyncData(value: true) when pending != null) {
      final location = pending!;
      pending = null;
      go(location);
    }
  });

  Future<void> open(QuickAction action) async {
    final location = switch (action) {
      QuickAction.sealLetter => Routes.compose,
      QuickAction.sealedLetters => Routes.sealed,
    };
    await ref.read(appLockProvider.notifier).whenOpen();
    if (!ref.mounted) return;
    await ref.read(guestModeProvider.notifier).whenOver();
    if (!ref.mounted) return;
    final seen = await ref.read(tutorialSeenProvider.future);
    if (!ref.mounted) return;
    if (seen) {
      go(location);
    } else {
      pending = location;
      ref.read(routerProvider).go(Routes.home);
    }
  }

  unawaited(
    ref
        .read(quickActionsRepositoryProvider)
        .start(onAction: open, titles: ref.read(quickActionTitlesProvider))
        // Best effort: without quick actions the app works as before.
        .catchError((Object _) {}),
  );
}
