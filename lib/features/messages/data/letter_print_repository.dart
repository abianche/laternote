import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import 'letter_pdf.dart';

part 'letter_print_repository.g.dart';

/// The only place that opens the system print dialog. Plugin failures are
/// rethrown as [AppError]s.
class LetterPrintRepository {
  const LetterPrintRepository();

  /// Opens the print dialog for [pdf], laid out for [paper], as a job named
  /// [name]. Completes when it is closed, printed or not.
  Future<void> print(Uint8List pdf, String name, PaperSize paper) async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) => pdf,
        name: name,
        format: paper.format,
        // The pages are already laid out; the dialog scales them to fit.
        dynamicLayout: false,
      );
    } on Exception {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
LetterPrintRepository letterPrintRepository(Ref ref) =>
    const LetterPrintRepository();
