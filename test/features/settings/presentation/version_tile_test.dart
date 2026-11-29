import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/features/settings/data/app_version.dart';
import 'package:laternote/features/settings/presentation/version_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    List overrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides],
        child: MaterialApp(
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('it')],
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: VersionTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the platform version name and build number', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Laternote',
      packageName: 'app.laternote',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await pump(tester);

    expect(find.text('Version'), findsOneWidget);
    expect(find.text('1.2.3 (45)'), findsOneWidget);
  });

  testWidgets('is localized in Italian', (tester) async {
    await pump(
      tester,
      locale: const Locale('it'),
      overrides: [
        appVersionProvider.overrideWithValue(
          const AsyncData((version: '1.0.0', build: '2')),
        ),
      ],
    );

    expect(find.text('Versione'), findsOneWidget);
    expect(find.text('1.0.0 (2)'), findsOneWidget);
  });

  testWidgets('says when the version cannot be read', (tester) async {
    await pump(
      tester,
      overrides: [
        appVersionProvider.overrideWithValue(
          AsyncError(Exception('boom'), StackTrace.empty),
        ),
      ],
    );

    expect(find.text('Unavailable'), findsOneWidget);
  });
}
