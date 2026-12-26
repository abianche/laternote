import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/ui/letter_paper.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/message_screen.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_messages_repository.dart';

void main() {
  late FakeMessagesRepository repository;
  final openedAt = DateTime(2030, 1, 5);
  final action = find.text('Reply to your past self');

  Future<void> pump(WidgetTester tester, {Locale? locale}) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [messagesRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: '/messages/m1',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: Text('Home')),
                routes: [
                  GoRoute(
                    path: 'messages/:id',
                    builder: (_, state) =>
                        MessageScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tap(tester, action);
    await tester.enterText(find.byType(TextFormField), text);
    await tester.pumpAndSettle();
  }

  setUp(() => repository = FakeMessagesRepository());

  testWidgets('a reply is saved and shown on paper with how much later it '
      'came', (tester) async {
    // On the first open too, right after the envelope.
    repository.available.add(released('m1'));
    await pump(tester);
    await write(tester, 'We made it');
    await tap(tester, find.text('Save reply'));

    expect(repository.replies, ['We made it']);
    expect(
      find.descendant(
        of: find.byType(LetterPaper),
        matching: find.text('We made it'),
      ),
      findsOneWidget,
    );
    expect(find.text('Replied 2 years later'), findsOneWidget);
    expect(find.text('Written on Sunday, June 1, 2031'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(action, findsNothing);
  });

  testWidgets('a blank reply is not saved and says why', (tester) async {
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester);
    await write(tester, '  ');
    await tap(tester, find.text('Save reply'));

    expect(find.text('Write something to your past self.'), findsOneWidget);
    expect(repository.replies, isEmpty);
  });

  testWidgets('a failed save says why and keeps the text', (tester) async {
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester);
    await write(tester, 'We made it');
    repository.error = const UnexpectedError();
    await tap(tester, find.text('Save reply'));

    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('We made it'), findsOneWidget);

    repository.error = null;
    await tap(tester, find.text('Save reply'));
    expect(find.text('Replied 2 years later'), findsOneWidget);
  });

  testWidgets('leaving with unsaved text asks first', (tester) async {
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester);
    await write(tester, 'We made it');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard your reply?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(find.text('We made it'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(repository.replies, isEmpty);
  });

  testWidgets('cancel closes the form, asking only if there is text', (
    tester,
  ) async {
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester);
    await tap(tester, action);
    await tap(tester, find.text('Cancel'));
    expect(action, findsOneWidget);

    await write(tester, 'We made it');
    await tap(tester, find.text('Cancel'));
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(action, findsOneWidget);
    expect(find.text('We made it'), findsNothing);
  });

  testWidgets('leaving after saving asks nothing', (tester) async {
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester);
    await write(tester, 'We made it');
    await tap(tester, find.text('Save reply'));

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a reply is deleted once confirmed, and can be written again', (
    tester,
  ) async {
    repository.available.add(
      released(
        'm1',
        openedAt: openedAt,
        reply: (text: 'We made it', at: DateTime(2031, 6)),
      ),
    );
    await pump(tester);

    await tap(tester, find.byTooltip('Delete reply'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('We made it'), findsOneWidget);

    await tap(tester, find.byTooltip('Delete reply'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Reply deleted.'), findsOneWidget);
    expect(find.text('We made it'), findsNothing);
    expect(find.text('Body of m1'), findsOneWidget);
    expect(action, findsOneWidget);
  });

  testWidgets('a received letter offers no reply', (tester) async {
    repository.available.add(
      released('m1', openedAt: openedAt, sender: 'Ada'),
    );
    await pump(tester);

    expect(find.text('Body of m1'), findsOneWidget);
    expect(action, findsNothing);
  });

  testWidgets('a letter that is not ready offers no reply', (tester) async {
    await pump(tester);

    expect(action, findsNothing);
  });

  testWidgets('is in Italian too, on a narrow screen', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository.available.add(released('m1', openedAt: openedAt));
    await pump(tester, locale: const Locale('it'));
    await tap(tester, find.text('Rispondi al te del passato'));
    await tester.enterText(find.byType(TextFormField), 'Ce la faremo');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Salva risposta'));

    expect(find.text('Risposta scritta 2 anni dopo'), findsOneWidget);
    expect(find.textContaining('Scritta il '), findsOneWidget);
  });
}
