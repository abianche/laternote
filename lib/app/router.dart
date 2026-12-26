import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/home/presentation/home_shell.dart';
import '../features/messages/presentation/capsule_screen.dart';
import '../features/messages/presentation/compose_screen.dart';
import '../features/messages/presentation/message_screen.dart';
import '../features/messages/presentation/opened_capsule_screen.dart';
import '../features/messages/presentation/review_screen.dart';
import '../features/messages/presentation/scan_letter_screen.dart';
import '../features/settings/presentation/privacy_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/tutorial/presentation/dismisses_new_message_hint.dart';
import '../features/tutorial/presentation/first_launch_gate.dart';
import '../features/tutorial/presentation/tutorial_screen.dart';
import 'routes.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (_, state) {
          final tab = state.uri.queryParameters['tab'] == 'sealed'
              ? HomeTab.sealed
              : HomeTab.inbox;
          // Keyed so going to the other tab rebuilds with it selected.
          return FirstLaunchGate(
            child: HomeShell(key: ValueKey(tab), initialTab: tab),
          );
        },
        routes: [
          GoRoute(
            path: 'compose',
            // However compose is reached, home's arrow to it is done.
            builder: (_, _) =>
                const DismissesNewMessageHint(child: ComposeScreen()),
            routes: [
              GoRoute(
                path: 'review',
                builder: (_, _) => const ReviewScreen(),
              ),
            ],
          ),
          GoRoute(
            path: 'capsule',
            builder: (_, _) => const CapsuleScreen(),
          ),
          GoRoute(
            path: 'capsules/:id',
            builder: (_, state) =>
                OpenedCapsuleScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'messages/:id',
            builder: (_, state) =>
                MessageScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'settings',
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'privacy',
                builder: (_, _) => const PrivacyScreen(),
              ),
              GoRoute(
                path: 'scan',
                builder: (_, _) => const ScanLetterScreen(),
              ),
              GoRoute(
                path: 'tutorial',
                builder: (context, _) => TutorialScreen(onDone: context.pop),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
}
