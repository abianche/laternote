import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/data/letter_pdf.dart';

void main() {
  test('the country decides the paper', () {
    for (final country in ['US', 'CA', 'MX', 'PH']) {
      expect(PaperSize.forCountry(country), PaperSize.usLetter);
    }
    for (final country in ['IT', 'GB', 'JP', null]) {
      expect(PaperSize.forCountry(country), PaperSize.a4);
    }
  });

  for (final (paper, width, height) in [
    (PaperSize.a4, 595, 841),
    (PaperSize.usLetter, 612, 792),
  ]) {
    test('each page is a ${paper.name} sheet', () async {
      final page = LetterPage(pixels: Uint8List(256), width: 8, height: 8);

      final pdf = latin1.decode(
        await encodeLetterPdf(Stream.fromIterable([page, page]), paper),
      );

      final boxes = RegExp(
        r'/MediaBox\s*\[\s*0 0 (\d+)[\d.]* (\d+)[\d.]*\s*\]',
      ).allMatches(pdf);
      expect(boxes.map((b) => (int.parse(b[1]!), int.parse(b[2]!))), [
        (width, height),
        (width, height),
      ]);
    });
  }
}
