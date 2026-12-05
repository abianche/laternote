import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/install/application/install_ready.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await container.read(installReadyProvider.future);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LaternoteApp(),
    ),
  );
}
