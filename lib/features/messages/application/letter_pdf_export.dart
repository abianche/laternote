import 'dart:async';
import 'dart:ui';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/available_message.dart';
import '../data/letter_file_repository.dart';
import '../data/letter_pdf.dart';
import '../data/letter_print_repository.dart';
import '../data/messages_repository.dart';

part 'letter_pdf_export.g.dart';

/// Where a letter's PDF goes.
enum PdfTarget {
  /// The system print dialog.
  print,

  /// The share sheet, to another app.
  share,

  /// The system save dialog, to a folder the user picks.
  save,
}

/// Turns one opened letter into a PDF. Holds whether the last run saved a
/// file, for the UI to report; printing, sharing and cancelling report
/// nothing.
@riverpod
class LetterPdfExport extends _$LetterPdfExport {
  @override
  FutureOr<bool> build() => false;

  /// Builds letter [id]'s PDF from the pages [draw] makes of it and hands it
  /// to [target]. Fails for a letter that isn't ready. If the letter is
  /// closed meanwhile, no dialog opens. [origin] anchors the share sheet on
  /// iPad.
  Future<void> export(
    String id,
    PdfTarget target, {
    required PaperSize paper,
    required Stream<LetterPage> Function(AvailableMessage letter) draw,
    Rect? origin,
  }) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final letter = await ref
          .read(messagesRepositoryProvider)
          .getAvailable(id);
      if (letter == null) throw const UnexpectedError();
      final pdf = await encodeLetterPdf(
        draw(letter).takeWhile((_) => ref.mounted),
        paper,
      );
      if (!ref.mounted) return false;
      final name = _fileName(letter.scheduledFor);
      final files = ref.read(letterFileRepositoryProvider);
      switch (target) {
        case PdfTarget.print:
          await ref.read(letterPrintRepositoryProvider).print(pdf, name, paper);
          return false;
        case PdfTarget.share:
          await files.share(pdf, name, LetterFileType.pdf, origin);
          return false;
        case PdfTarget.save:
          return files.save(pdf, name, LetterFileType.pdf);
      }
    });
    if (ref.mounted) state = result;
  }

  /// Named after the day the letter opened.
  static String _fileName(DateTime opened) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'laternote-letter-'
        '${opened.year}-${two(opened.month)}-${two(opened.day)}.pdf';
  }
}
