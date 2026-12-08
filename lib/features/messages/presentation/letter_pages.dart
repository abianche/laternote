import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/button_seal.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../core/ui/stitches.dart';
import '../data/available_message.dart';
import '../data/letter_pdf.dart';

/// Logical pixels per inch of paper: the letter style's 24 px is 18 pt.
const _unitsPerInch = 96.0;

/// Pixels per inch of the drawn pages.
const _printDpi = 300.0;

const _side = 72.0;
const _top = 72.0;
const _bottom = 64.0;

/// From the sheet's edge to the paper's; its stitching, a bit further in,
/// stays within what printers can reach.
const _paperInset = 28.0;
const _gap = 20.0;
const _buttonRadius = 22.0;
const _framePadding = 14.0;

/// Draws [letter] on sheets of stitched, ruled paper, one image per page:
/// [dates] and a sewn-on button, the place, the text over as many pages as it
/// needs, then the image. Each page has a small wordmark at the foot. Always in the light colors, for printing.
///
/// Flutter draws the pages, rather than the PDF holding text, so emoji and
/// scripts the bundled fonts lack come out as they do in the app.
Stream<LetterPage> drawLetterPages(
  AvailableMessage letter, {
  required List<String> dates,
  required PaperSize paper,
}) async* {
  final k = Knit.light;
  final size = Size(
    paper.widthInches * _unitsPerInch,
    paper.heightInches * _unitsPerInch,
  );
  final width = size.width - _side * 2;
  final bottom = size.height - _bottom;
  // Measured, as the engine rounds it: rules must not drift from the text.
  final line = _handwriting('', width);
  final lineHeight = line.height;
  line.dispose();
  int linesFrom(double y) => max(1, (bottom - y) ~/ lineHeight);

  final header = _text(
    dates.join('\n'),
    k.label,
    width - _buttonRadius * 2 - _gap,
  );
  final place = switch (letter.place) {
    final place? => _handwriting(place, width, align: TextAlign.end),
    null => null,
  };
  final firstTop = _top + max(header.height, _buttonRadius * 2) + _gap;
  final bodyTop = firstTop + (place?.height ?? 0);
  final texts = splitLetter(
    letter.body,
    width,
    firstPageLines: linesFrom(bodyTop),
    pageLines: linesFrom(_top),
  );

  final picture = switch (letter.image) {
    final bytes? => await _Picture.load(
      bytes,
      Size(width, (bottom - _top) * 0.55),
    ),
    null => null,
  };
  try {
    var pictureDrawn = picture == null;
    for (var page = 0; page < texts.length || !pictureDrawn; page++) {
      final first = page == 0;
      final rulesTop = first ? firstTop : _top;
      final text = page < texts.length
          ? _handwriting(texts[page], width)
          : null;
      final textTop = first ? bodyTop : _top;
      final pictureTop = text == null ? _top : textTop + text.height + _gap;
      final drawPicture =
          !pictureDrawn &&
          page >= texts.length - 1 &&
          (text == null || pictureTop + picture!.frame.height <= bottom);

      yield await _drawPage(size, (canvas) {
        _paintPaper(canvas, size, k, rulesTop, lineHeight);
        if (first) {
          header.paint(canvas, const Offset(_side, _top));
          paintButtonSeal(
            canvas,
            Offset(size.width - _side - _buttonRadius, _top + _buttonRadius),
            _buttonRadius,
            k,
          );
          place?.paint(canvas, Offset(_side, firstTop));
        }
        text?.paint(canvas, Offset(_side, textTop));
        if (drawPicture) {
          picture!.paint(
            canvas,
            Offset((size.width - picture.frame.width) / 2, pictureTop),
            k,
          );
        }
      });
      text?.dispose();
      pictureDrawn |= drawPicture;
    }
  } finally {
    header.dispose();
    place?.dispose();
    picture?.dispose();
  }
}

/// Splits [body] where its lines, wrapped at [width] in the letter style,
/// fill a page. Joined, the parts are [body] again.
@visibleForTesting
List<String> splitLetter(
  String body,
  double width, {
  required int firstPageLines,
  required int pageLines,
}) {
  final painter = _handwriting(body, width);
  final lines = painter.computeLineMetrics();
  final starts = [0];
  for (var i = firstPageLines; i < lines.length; i += pageLines) {
    final position = painter.getPositionForOffset(Offset(0, lines[i].baseline));
    starts.add(painter.getLineBoundary(position).start);
  }
  painter.dispose();
  return [
    for (final (i, start) in starts.indexed)
      body.substring(start, i + 1 < starts.length ? starts[i + 1] : null),
  ];
}

/// [text] in the letter style. Every line is as tall as the rules are apart,
/// also with emoji or another font's characters in it.
TextPainter _handwriting(
  String text,
  double width, {
  TextAlign align = TextAlign.start,
}) => _text(
  text,
  Knit.light.letter,
  width,
  align: align,
  strut: StrutStyle.fromTextStyle(Knit.light.letter, forceStrutHeight: true),
);

TextPainter _text(
  String text,
  TextStyle style,
  double width, {
  TextAlign align = TextAlign.start,
  StrutStyle? strut,
}) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  textAlign: align,
  strutStyle: strut,
)..layout(minWidth: width, maxWidth: width);

void _paintPaper(
  Canvas canvas,
  Size size,
  Knit k,
  double rulesTop,
  double lineHeight,
) {
  final sheet = Offset.zero & size;
  canvas.drawRect(sheet, Paint()..color = k.fabric);
  StitchedBorder(
    radius: 22,
    stitch: k.stitchCalm,
    inset: 8,
  ).paint(canvas, sheet.deflate(_paperInset));
  paintLetterRules(
    canvas,
    Rect.fromLTRB(
      _side - 8,
      rulesTop,
      size.width - _side + 8,
      size.height - _bottom,
    ),
    color: k.rule,
    lineHeight: lineHeight,
  );
  // Centered between the last rule and the stitching.
  final wordmark = _text(
    'Laternote',
    k.wordmark.copyWith(fontSize: 12),
    size.width,
    align: TextAlign.center,
  );
  wordmark
    ..paint(canvas, Offset(0, size.height - 50 - wordmark.height / 2))
    ..dispose();
}

Future<LetterPage> _drawPage(Size size, void Function(Canvas) paint) async {
  const scale = _printDpi / _unitsPerInch;
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder)..scale(scale));
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (size.width * scale).round(),
    (size.height * scale).round(),
  );
  picture.dispose();
  try {
    final data = await image.toByteData();
    return LetterPage(
      pixels: Uint8List.sublistView(data!),
      width: image.width,
      height: image.height,
    );
  } finally {
    image.dispose();
  }
}

/// The letter's image in a stitched frame, or a placeholder for one that
/// can't be decoded, as on the letter screen.
class _Picture {
  _Picture(this._image, this.frame);

  static Future<_Picture> load(Uint8List bytes, Size bounds) async {
    final ui.Image image;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      image = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Exception {
      return _Picture(null, Size(bounds.width, 120));
    }
    const padding = Offset(_framePadding * 2, _framePadding * 2);
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(image.width.toDouble(), image.height.toDouble()),
      (bounds - padding) as Size,
    ).destination;
    return _Picture(image, fitted + padding);
  }

  final ui.Image? _image;

  /// Size of the frame around the image.
  final Size frame;

  void paint(Canvas canvas, Offset at, Knit k) {
    final rect = at & frame;
    final border = StitchedBorder(
      side: BorderSide(color: k.outline, width: 2),
      stitch: k.stitch,
    );
    canvas.drawPath(border.getOuterPath(rect), Paint()..color = k.fabric);
    border.paint(canvas, rect);
    final inner = rect.deflate(_framePadding);
    if (_image case final image?) {
      canvas
        ..save()
        ..clipRRect(RRect.fromRectAndRadius(inner, const Radius.circular(8)));
      paintImage(
        canvas: canvas,
        rect: inner,
        image: image,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.high,
      );
      canvas.restore();
    } else {
      const icon = Icons.broken_image_outlined;
      final glyph = _text(
        String.fromCharCode(icon.codePoint),
        TextStyle(
          fontFamily: icon.fontFamily,
          fontSize: 24,
          color: k.label.color,
        ),
        inner.width,
        align: TextAlign.center,
      );
      glyph
        ..paint(canvas, inner.centerLeft - Offset(0, glyph.height / 2))
        ..dispose();
    }
  }

  void dispose() => _image?.dispose();
}
