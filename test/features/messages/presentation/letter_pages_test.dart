import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/knit.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/letter_pdf.dart';
import 'package:laternote/features/messages/presentation/letter_pages.dart';
import 'package:material_ui/material_ui.dart';

const dates = [
  'Written on Monday, December 24, 2029',
  'Set to open Saturday, June 1, 2030 at 9:00 AM',
];

AvailableMessage letter(String body, {Uint8List? image, String? place}) =>
    AvailableMessage(
      id: 'm1',
      body: body,
      scheduledFor: DateTime(2030, 6, 1, 9),
      timezone: 'Europe/Rome',
      createdAt: DateTime(2029, 12, 24),
      openedAt: DateTime(2030, 6, 2),
      image: image,
      place: place,
    );

/// A blue PNG, a color nothing else on the page has.
Future<Uint8List> photo(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawPaint(Paint()..color = const Color(0xFF0000FF));
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return Uint8List.sublistView(data!);
}

bool hasPixel(LetterPage page, bool Function(int r, int g, int b) test) {
  final p = page.pixels;
  for (var i = 0; i < p.length; i += 4) {
    if (test(p[i], p[i + 1], p[i + 2])) return true;
  }
  return false;
}

bool hasPhoto(LetterPage page) =>
    hasPixel(page, (r, g, b) => r < 10 && g < 10 && b > 245);

Future<List<LetterPage>> draw(
  AvailableMessage letter, {
  PaperSize paper = PaperSize.a4,
}) => drawLetterPages(letter, dates: dates, paper: paper).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final family in ['Caveat', 'Fredoka']) {
      final bytes = await File('assets/fonts/$family.ttf').readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  final paragraphs = [
    for (var i = 0; i < 60; i++)
      'Paragraph $i. Dear future me, perché no? I hope the garden grew, '
          'that you still sing in the kitchen 🎉 and call home on Sundays.',
  ].join('\n\n');

  group('splitLetter', () {
    int lineCount(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: Knit.light.letter),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 600);
      return painter.computeLineMetrics().length;
    }

    for (final (name, body) in [
      ('paragraphs', paragraphs),
      ('one long paragraph', 'never stop walking ' * 600),
      ('one endless word', 'a' * 8000),
      ('blank lines', 'a${'\n' * 200}b'),
      ('right-to-left text', 'שלום לך אני מהעתיד ' * 300),
    ]) {
      test('$name fill pages with nothing lost or repeated', () {
        final pages = splitLetter(
          body,
          600,
          firstPageLines: 20,
          pageLines: 30,
        );

        expect(pages.length, greaterThan(2));
        expect(pages.join(), body);
        for (final (i, page) in pages.indexed) {
          // A line break that ends the page starts no line on it.
          final text = page.endsWith('\n') && i < pages.length - 1
              ? page.substring(0, page.length - 1)
              : page;
          final limit = i == 0 ? 20 : 30;
          expect(
            lineCount(text),
            i < pages.length - 1 ? limit : lessThanOrEqualTo(limit),
          );
        }
      });
    }

    test('a short letter is one page', () {
      expect(splitLetter('Hi', 600, firstPageLines: 20, pageLines: 30), ['Hi']);
    });
  });

  test('a long letter with image and place makes a multi-page PDF', () async {
    final long = letter(
      paragraphs,
      image: await photo(400, 300),
      place: 'On the balcony, Turin',
    );

    final pages = await draw(long);
    final pdf = await encodeLetterPdf(Stream.fromIterable(pages), PaperSize.a4);

    expect(pages.length, greaterThan(2));
    expect(pages.where(hasPhoto), [pages.last]);
    expect(latin1.decode(pdf.sublist(0, 5)), '%PDF-');
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)),
      hasLength(pages.length),
    );
  });

  test('a short letter and its image share one page', () async {
    final pages = await draw(letter('Hi', image: await photo(300, 400)));

    expect(pages, hasLength(1));
    expect(hasPhoto(pages.single), isTrue);
  });

  test('an image that does not fit under the text gets its own page', () async {
    final pages = await draw(
      letter(List.filled(25, 'line').join('\n'), image: await photo(300, 400)),
    );

    expect(pages.map(hasPhoto), [false, true]);
  });

  test('an image that cannot be decoded does not stop the letter', () async {
    final pages = await draw(
      letter('Hi', image: Uint8List.fromList([1, 2, 3])),
    );

    expect(pages, hasLength(1));
  });

  test('the place and the dates are drawn', () async {
    final plain = (await draw(letter('Hi'))).single;
    final placed = (await draw(letter('Hi', place: 'Turin'))).single;
    final undated = await drawLetterPages(
      letter('Hi'),
      dates: const [],
      paper: PaperSize.a4,
    ).single;

    expect(placed.pixels, isNot(plain.pixels));
    expect(undated.pixels, isNot(plain.pixels));
  });

  test('pages have the proportions of the paper', () async {
    final a4 = (await draw(letter('Hi'))).single;
    final us = (await draw(letter('Hi'), paper: PaperSize.usLetter)).single;

    expect((a4.width, a4.height), (2480, 3508));
    expect((us.width, us.height), (2550, 3300));
  });

  test('a full page keeps its text above the bottom stitching', () async {
    // Between the last text line and the stitching, in 300 dpi pixels.
    const from = 3508 - 60 * 300 ~/ 96;
    const to = 3508 - 40 * 300 ~/ 96;
    final page = (await draw(letter('gjpq\n' * 200))).first;

    final strip = LetterPage(
      pixels: Uint8List.sublistView(
        page.pixels,
        from * page.width * 4,
        to * page.width * 4,
      ),
      width: page.width,
      height: to - from,
    );
    expect(hasPixel(strip, (r, g, b) => r < 110 && g < 90 && b < 80), isFalse);
    expect(hasPixel(page, (r, g, b) => r < 110 && g < 90 && b < 80), isTrue);
  });

  test('every page has the wordmark at the foot', () async {
    final pages = await draw(letter('line\n' * 60));

    expect(pages.length, greaterThan(1));
    for (final page in pages) {
      // Between the last rule and the stitching, in 300 dpi pixels.
      final foot = LetterPage(
        pixels: Uint8List.sublistView(
          page.pixels,
          (3508 - 60 * 300 ~/ 96) * page.width * 4,
          (3508 - 40 * 300 ~/ 96) * page.width * 4,
        ),
        width: page.width,
        height: 20 * 300 ~/ 96,
      );
      // Tomato thread on cream.
      expect(
        hasPixel(foot, (r, g, b) => r > 165 && r < 190 && g < 75 && b < 65),
        isTrue,
      );
    }
  });
}
