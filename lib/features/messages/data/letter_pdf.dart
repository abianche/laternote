import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';

/// Paper a letter's PDF is laid out for.
enum PaperSize {
  a4(PdfPageFormat.a4),
  usLetter(PdfPageFormat.letter);

  const PaperSize(this.format);

  /// The usual paper in [countryCode], per Unicode CLDR.
  factory PaperSize.forCountry(String? countryCode) =>
      _usLetterCountries.contains(countryCode) ? usLetter : a4;

  static const _usLetterCountries = {
    'BZ', 'CA', 'CL', 'CO', 'CR', 'GT', 'MX', //
    'NI', 'PA', 'PH', 'PR', 'SV', 'US', 'VE',
  };

  final PdfPageFormat format;

  double get widthInches => format.width / PdfPageFormat.inch;
  double get heightInches => format.height / PdfPageFormat.inch;
}

/// One drawn page: opaque RGBA [pixels], covering the whole sheet.
class LetterPage {
  const LetterPage({
    required this.pixels,
    required this.width,
    required this.height,
  });

  final Uint8List pixels;
  final int width;
  final int height;
}

/// JPEG quality of a page; high enough that handwriting keeps clean edges.
const _pageQuality = 90;

/// Builds a PDF with each of [pages] filling one [paper] sheet. Pages are
/// compressed as they come, so only one is in memory uncompressed.
Future<Uint8List> encodeLetterPdf(
  Stream<LetterPage> pages,
  PaperSize paper,
) async {
  final pdf = PdfDocument();
  final format = paper.format;
  await for (final page in pages) {
    final jpeg = await _compress(page);
    PdfPage(pdf, pageFormat: format).getGraphics().drawImage(
      PdfImage.jpeg(pdf, image: jpeg),
      0,
      0,
      format.width,
      format.height,
    );
  }
  return pdf.save();
}

Future<Uint8List> _compress(LetterPage page) => Isolate.run(
  () => img.encodeJpg(
    img.Image.fromBytes(
      width: page.width,
      height: page.height,
      bytes: page.pixels.buffer,
      bytesOffset: page.pixels.offsetInBytes,
      numChannels: 4,
    ),
    quality: _pageQuality,
  ),
);
