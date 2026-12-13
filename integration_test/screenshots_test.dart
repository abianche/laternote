// Shows each screen to be captured, then holds it while
// `tool/screenshots/capture.dart` screenshots the whole device. Run it through
// that script.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../tool/screenshots/sample_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final language in ['en', 'it']) {
    testWidgets('screenshots, $language', (tester) async {
      WidgetsApp.debugAllowBannerOverride = false;
      tester.platformDispatcher
        ..localesTestValue = [Locale(language)]
        ..alwaysUse24HourFormatTestValue = false;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final sample = await sampleApp(language);

      await tester.pumpWidget(sample.app);
      for (final MapEntry(key: name, value: screen) in sampleScreens.entries) {
        tester.platformDispatcher.platformBrightnessTestValue = screen.dark
            ? Brightness.dark
            : Brightness.light;
        sample.router.go(screen.route);
        await tester.pumpAndSettle();
        debugPrint('SCREENSHOT $language $name');
        await Future<void>.delayed(const Duration(seconds: 8));
      }

      await tester.pumpWidget(const SizedBox());
      await sample.close();
    });
  }
}
