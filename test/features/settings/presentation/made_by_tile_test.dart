import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/settings/data/external_link_repository.dart';
import 'package:laternote/features/settings/presentation/made_by_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class _FakeLinks extends ExternalLinkRepository {
  _FakeLinks({this.fail = false})
    : super((url, {mode = LaunchMode.platformDefault}) async => true);

  final bool fail;
  final opened = <Uri>[];

  @override
  Future<void> open(Uri url) async {
    opened.add(url);
    if (fail) throw const LinkOpenError();
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    ExternalLinkRepository links, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [externalLinkRepositoryProvider.overrideWithValue(links)],
        child: MaterialApp(
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('it')],
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: MadeByTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tapping opens althenos.com', (tester) async {
    final links = _FakeLinks();
    await pump(tester, links);

    await tester.tap(find.text('Made by Althenos'));
    await tester.pumpAndSettle();

    expect(links.opened, [Uri.parse('https://althenos.com')]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says when the link cannot be opened', (tester) async {
    await pump(tester, _FakeLinks(fail: true));

    await tester.tap(find.text('Made by Althenos'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't open the link."), findsOneWidget);
  });

  testWidgets('is a link for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, _FakeLinks());

    expect(
      tester.getSemantics(find.byType(MadeByTile)),
      matchesSemantics(
        label: 'Made by Althenos',
        hint: 'Opens althenos.com in the browser',
        isLink: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('is localized in Italian', (tester) async {
    await pump(tester, _FakeLinks(), locale: const Locale('it'));

    expect(find.text('Fatto da Althenos'), findsOneWidget);
  });
}
