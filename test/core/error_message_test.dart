import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/error_message.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final en = AppLocalizationsEn();

  testWidgets('errorMessage localizes app errors and hides the rest', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(
      errorMessage(
        context,
        AsyncError<void>(StateError('boom'), StackTrace.empty),
      ),
      en.errorUnexpected,
    );
    expect(
      errorMessage(
        context,
        const AsyncError<void>(ImageError(), StackTrace.empty),
      ),
      en.errorImage,
    );
    expect(errorMessage(context, const AsyncData<void>(null)), isNull);
  });

  test('every app error has its own text', () {
    final errors = <AppError>[
      const ImageError(),
      const MicrophoneDeniedError(),
      const RecordingError(),
      const PlaybackError(),
      const LinkOpenError(),
      const UnexpectedError(),
      const InvalidFileError(),
      const InvalidLetterFileError(),
      const OwnLetterFileError(),
      ...[for (final p in ValidationProblem.values) ValidationError(p)],
    ];
    final texts = errors.map((e) => appErrorText(en, e)).toSet();
    expect(texts, hasLength(errors.length));
  });

  test('length limits use grouped digits', () {
    expect(
      validationText(en, ValidationProblem.bodyTooLong),
      'Keep it under 20,000 characters.',
    );
  });
}
