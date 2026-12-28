import 'package:material_ui/material_ui.dart';

import 'knit.dart';

/// A blunt yarn needle: a round head with an open eye, and a rounded tip.
abstract final class YarnNeedle {
  /// How far the middle of the eye is from the end of the head.
  static const eye = 11.0;

  /// The needle lying along the x axis, from its head at zero to its tip at
  /// [length]. The eye is a hole, so what is behind it shows.
  static Path shape(double length) {
    const head = 5.5;
    const tip = 2.0;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(head, -head)
      ..cubicTo(length * 0.45, -head, length * 0.6, -3.5, length - tip, -tip)
      ..arcToPoint(
        Offset(length - tip, tip),
        radius: const Radius.circular(tip),
      )
      ..cubicTo(length * 0.6, 3.5, length * 0.45, head, head, head)
      ..arcToPoint(
        const Offset(head, -head),
        radius: const Radius.circular(head),
      )
      ..close()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: const Offset(eye, 0),
            width: 14,
            height: 5,
          ),
          const Radius.circular(2.5),
        ),
      );
  }

  /// Draws [shape] where the canvas is.
  static void paint(Canvas canvas, Knit knit, double length) {
    final needle = shape(length);
    canvas
      ..drawPath(needle, Paint()..color = knit.envelopeCalm)
      ..drawPath(
        needle,
        Paint()
          ..color = knit.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );
  }
}
