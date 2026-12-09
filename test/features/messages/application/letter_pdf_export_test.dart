import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/letter_pdf_export.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/letter_file_repository.dart';
import 'package:laternote/features/messages/data/letter_pdf.dart';
import 'package:laternote/features/messages/data/letter_print_repository.dart';

import '../fake_letter_file_repository.dart';
import '../fake_letter_print_repository.dart';

final now = DateTime.utc(2030, 1, 10, 12);
final opened = DateTime.utc(2030, 1, 5, 12);

/// The file is named after the opening date in the device's zone.
String expectedName() {
  final local = opened.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return 'laternote-letter-${local.year}-${two(local.month)}-${two(local.day)}.pdf';
}

final blank = LetterPage(
  pixels: Uint8List(8 * 8 * 4)..fillRange(0, 8 * 8 * 4, 255),
  width: 8,
  height: 8,
);

void main() {
  late AppDatabase db;
  late FakeLetterFileRepository files;
  late FakeLetterPrintRepository printer;
  late ProviderContainer container;
  late ProviderSubscription<AsyncValue<bool>> screen;
  late List<AvailableMessage> drawn;

  Future<void> add(String id, DateTime scheduledFor) => db
      .into(db.letters)
      .insert(
        LetterRow(
          id: id,
          body: 'Body of $id',
          scheduledFor: scheduledFor,
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2029, 6, 1),
        ),
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    files = FakeLetterFileRepository();
    printer = FakeLetterPrintRepository();
    drawn = [];
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        letterFileRepositoryProvider.overrideWithValue(files),
        letterPrintRepositoryProvider.overrideWithValue(printer),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    screen = container.listen(letterPdfExportProvider, (_, _) {});
    await add('opened', opened);
    await add('sealed', DateTime.utc(2030, 2, 1, 12));
  });

  Future<void> export(
    String id,
    PdfTarget target, {
    Stream<LetterPage>? pages,
  }) => container
      .read(letterPdfExportProvider.notifier)
      .export(
        id,
        target,
        paper: PaperSize.a4,
        draw: (letter) {
          drawn.add(letter);
          return pages ?? Stream.fromIterable([blank, blank]);
        },
      );
  AsyncValue<bool> state() => container.read(letterPdfExportProvider);

  for (final target in PdfTarget.values) {
    test('a sealed letter is never drawn: ${target.name}', () async {
      await export('sealed', target);

      expect(state().error, isA<UnexpectedError>());
      expect(drawn, isEmpty);
      expect(files.shared, isEmpty);
      expect(files.saved, isEmpty);
      expect(printer.printed, isEmpty);
    });
  }

  test('prints the letter', () async {
    await export('opened', PdfTarget.print);

    expect(drawn.single.body, 'Body of opened');
    final job = printer.printed.single;
    expect(job.name, expectedName());
    expect(job.paper, PaperSize.a4);
    expect(latin1.decode(job.pdf.sublist(0, 5)), '%PDF-');
    expect(state().value, isFalse);
  });

  test('shares the letter', () async {
    await export('opened', PdfTarget.share);

    expect(files.shared.single.name, expectedName());
    expect(files.shared.single.type, LetterFileType.pdf);
    expect(state().value, isFalse);
  });

  test('saves the letter and reports it', () async {
    await export('opened', PdfTarget.save);

    expect(files.saved.single.type, LetterFileType.pdf);
    expect(state().value, isTrue);
  });

  test('a cancelled save reports nothing', () async {
    files.cancelSave = true;

    await export('opened', PdfTarget.save);

    expect(state().value, isFalse);
  });

  test('a failure is reported', () async {
    files.error = const UnexpectedError();

    await export('opened', PdfTarget.share);

    expect(state().error, isA<UnexpectedError>());
  });

  test('no dialog opens once the letter is closed', () async {
    final pages = StreamController<LetterPage>();
    addTearDown(pages.close);
    final done = export('opened', PdfTarget.print, pages: pages.stream);
    await pumpEventQueue();
    expect(drawn, hasLength(1));

    screen.close();
    await pumpEventQueue();
    pages.add(blank);
    await done;

    expect(printer.printed, isEmpty);
  });
}
