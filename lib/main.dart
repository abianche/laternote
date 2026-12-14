import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/app_lock/application/app_lock.dart';
import 'features/install/application/install_ready.dart';
import 'features/settings/application/appearance.dart';
import 'features/settings/data/font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final container = ProviderContainer();
  await container.read(installReadyProvider.future);
  // Read before the first frame, so the app never opens in the wrong theme.
  await container.read(appearanceProvider.future);
  // Likewise, so a locked app never shows anything first.
  await container.read(appLockProvider.future);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LaternoteApp(),
    ),
  );
}
