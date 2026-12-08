import 'dart:typed_data';

import 'package:laternote/features/messages/data/letter_pdf.dart';
import 'package:laternote/features/messages/data/letter_print_repository.dart';

/// Records what was sent to the print dialog; [error] makes it throw.
class FakeLetterPrintRepository implements LetterPrintRepository {
  final printed = <({Uint8List pdf, String name, PaperSize paper})>[];
  Object? error;

  @override
  Future<void> print(Uint8List pdf, String name, PaperSize paper) async {
    if (error case final error?) throw error;
    printed.add((pdf: pdf, name: name, paper: paper));
  }
}
