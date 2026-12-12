import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_error.dart';
import '../core/error_message.dart';
import '../features/backup/application/automatic_backup.dart';
import '../features/messages/application/receive_letter.dart';
import '../features/messages/presentation/received_letter_text.dart';
import '../features/notifications/application/ready_notifications.dart';
import '../features/settings/application/appearance.dart';
import '../l10n/app_localizations.dart';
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
  /// Received letters can arrive, and backups fail, on any screen, so their
  /// notices go to the app's messenger, which sits below the localizations.
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app may be killed in the background, so nothing is left waiting.
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(automaticBackupProvider.notifier).flush(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _show(ScaffoldMessengerState messenger, String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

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
        _show(messenger, text);
      })
      // Kept alive here, so changes left from the last run are backed up.
      ..listen(automaticBackupProvider, (_, _) {})
      ..listen(backupFailureNoticeProvider, (previous, next) {
        final messenger = _messenger.currentState;
        if (next == null || messenger == null) return;
        final l10n = AppLocalizations.of(messenger.context);
        _show(
          messenger,
          l10n.backupFailedNotice(
            appErrorText(l10n, BackupError(next.problem)),
          ),
        );
      });
    return MaterialApp.router(
      title: 'Laternote',
      scaffoldMessengerKey: _messenger,
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: ref.watch(appearanceProvider).value ?? ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: appSupportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
