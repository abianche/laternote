import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/messages/application/receive_letter.dart';
import '../features/messages/presentation/received_letter_text.dart';
import '../features/notifications/application/ready_notifications.dart';
import '../features/settings/application/appearance.dart';
import 'letter_file_routing.dart';
import 'localization.dart';
import 'notification_routing.dart';
import 'quick_action_routing.dart';
import 'router.dart';
import 'theme.dart';

class LaternoteApp extends ConsumerStatefulWidget {
  const LaternoteApp({super.key});

  @override
  ConsumerState<LaternoteApp> createState() => _LaternoteAppState();
}

class _LaternoteAppState extends ConsumerState<LaternoteApp> {
  /// Received letters can arrive on any screen, so their notice goes to the
  /// app's messenger, which sits below the localizations.
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(readyNotificationsProvider)
      ..watch(notificationRoutingProvider)
      ..watch(letterFileRoutingProvider)
      ..watch(quickActionRoutingProvider)
      ..listen(receiveLetterProvider, (previous, next) {
        final messenger = _messenger.currentState;
        if (!(previous?.isLoading ?? false) || messenger == null) return;
        final text = receivedLetterText(messenger.context, next);
        if (text == null) return;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      });
    return MaterialApp.router(
      title: 'Laternote',
      scaffoldMessengerKey: _messenger,
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: ref.watch(appearanceProvider).value ?? ThemeMode.system,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
