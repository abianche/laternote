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
    testWidgets('inbox, $language', (tester) async {
      WidgetsApp.debugAllowBannerOverride = false;
      tester.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(await sampleApp(key: UniqueKey()));
      await tester.pumpAndSettle();

      debugPrint('SCREENSHOT $language 1-inbox');
      await Future<void>.delayed(const Duration(seconds: 5));
    });
  }
}
