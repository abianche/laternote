import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/application/ready_notifications.dart';
import '../features/settings/application/appearance.dart';
import 'localization.dart';
import 'notification_routing.dart';
import 'router.dart';
import 'theme.dart';

class LaternoteApp extends ConsumerWidget {
  const LaternoteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(readyNotificationsProvider)
      ..watch(notificationRoutingProvider);
    return MaterialApp.router(
      title: 'Laternote',
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: ref.watch(appearanceProvider).value ?? ThemeMode.system,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
