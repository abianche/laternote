import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../calendar.dart';
import 'id_hash.dart';
import 'knit.dart';
import 'stitches.dart';

/// How far the wait from [sealed] to [opens] has got at [now].
class ScarfWait {
  const ScarfWait({
    required this.sealed,
    required this.opens,
    required this.now,
  });

  final DateTime sealed;
  final DateTime opens;
  final DateTime now;

  /// The share of the wait that has passed, from 0 to 1. None has while the
  /// device clock is before [sealed].
  double get knitted {
    if (!now.isBefore(opens)) return 1;
    if (!now.isAfter(sealed)) return 0;
    return _shareAt(now);
  }

  /// Where each stripe ends, as a share of the wait: one per calendar month
  /// from [sealed], or per year when the wait is over two years. The last one
  /// may be a shorter month or year.
  List<double> get stripes {
    final months = opens.isAfter(addMonths(sealed, 24)) ? 12 : 1;
    final ends = <double>[];
    for (var i = 1; ; i++) {
      final end = addMonths(sealed, i * months);
      if (!end.isBefore(opens)) return ends..add(1);
      ends.add(_shareAt(end));
    }
  }

  double _shareAt(DateTime time) =>
      time.difference(sealed).inMicroseconds /
      opens.difference(sealed).inMicroseconds;
}

/// The wools a scarf is knitted with.
enum ScarfYarn {
  tomato,
  sage,
  mustard;

  /// The yarn for [id]: always the same one, so the order must not change.
  factory ScarfYarn.of(String id) => values[idHash(id) % values.length];

  /// The yarn itself, and the color its stripes alternate with.
  (Color, Color) _colors(Knit k) => switch (this) {
    tomato => (k.button, k.envelope),
    sage => (k.stitchCalm, k.envelopeCalm),
    mustard => (k.glow, k.stitchCalm),
  };
}

/// A wait as a scarf on a needle: what is knitted is the time passed, the
/// dashed outline and the ball of yarn are the time left. Once the wait is
/// over the scarf is finished, with no needle or ball.
///
/// Decorative: say the time left in text.
class GrowingScarf extends StatelessWidget {
  const GrowingScarf({super.key, required this.yarn, required this.wait});

  final ScarfYarn yarn;
  final ScarfWait wait;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: CustomPaint(
          size: const Size(double.infinity, 68),
          painter: _ScarfPainter(
            yarn,
            Knit.of(context),
            seam: Theme.of(context).colorScheme.onSurfaceVariant,
            knitted: wait.knitted,
            stripes: wait.stripes,
          ),
        ),
      ),
    ),
  );
}

class _ScarfPainter extends CustomPainter {
  const _ScarfPainter(
    this.yarn,
    this.knit, {
    required this.seam,
    required this.knitted,
    required this.stripes,
  });

  final ScarfYarn yarn;
  final Knit knit;

  /// The outline of what is still to knit.
  final Color seam;
  final double knitted;
  final List<double> stripes;

  static const _fringe = 12.0;
  static const _top = 14.0;
  static const _bottom = 52.0;

  /// The ball of a wait that has just started.
  static const _ball = 17.0;

  @override
  void paint(Canvas canvas, Size size) {
    final (main, other) = yarn._colors(knit);
    final finished = knitted >= 1;
    final whole = Rect.fromLTRB(
      _fringe,
      _top,
      // A finished scarf has a fringe where the ball was.
      size.width - (finished ? _fringe : 2 * _ball + 10),
      _bottom,
    );
    final edge = whole.left + whole.width * knitted;

    if (!finished) {
      drawStitches(
        canvas,
        Path()..addRRect(
          RRect.fromRectAndRadius(whole, const Radius.circular(4)),
        ),
        stitchPaint(seam, width: 1.4),
      );
    }
    if (knitted > 0) {
      _paintFringe(canvas, whole.left, -1, main);
      if (finished) _paintFringe(canvas, whole.right, 1, main);
      _paintKnitted(canvas, whole, edge, main, other);
    }
    if (!finished) {
      _paintBall(canvas, size, edge, main);
      _paintNeedle(canvas, edge);
    }
  }

  /// Threads hanging from the end at [x], to the left (-1) or right (1).
  void _paintFringe(Canvas canvas, double x, int side, Color color) {
    final threads = Path();
    for (var i = 0; i < 6; i++) {
      final y = _top + 4 + i * (_bottom - _top - 8) / 5;
      threads
        ..moveTo(x, y)
        ..quadraticBezierTo(
          x + side * _fringe / 2,
          y + (i.isEven ? 3 : -3),
          x + side * (_fringe - 2),
          y,
        );
    }
    canvas.drawPath(threads, stitchPaint(color, width: 3));
  }

  void _paintKnitted(
    Canvas canvas,
    Rect whole,
    double edge,
    Color main,
    Color other,
  ) {
    final done = Rect.fromLTRB(whole.left, _top, edge, _bottom);
    canvas
      ..save()
      ..clipRect(done);
    var start = whole.left;
    for (final (i, end) in stripes.indexed) {
      if (start >= edge) break;
      final to = whole.left + whole.width * end;
      canvas.drawRect(
        Rect.fromLTRB(start, _top, to, _bottom),
        Paint()..color = i.isEven ? main : other,
      );
      start = to;
    }
    final stitches = Path();
    const row = (_bottom - _top) / 5;
    for (var x = whole.left; x < edge; x += 7) {
      for (var y = _top; y < _bottom; y += row) {
        stitches
          ..moveTo(x, y + 1)
          ..lineTo(x + 6, y + row / 2)
          ..lineTo(x, y + row - 1);
      }
    }
    canvas
      ..drawPath(
        stitches,
        stitchPaint(knit.outline.withValues(alpha: 0.22), width: 2),
      )
      ..restore()
      ..drawRect(done, _outline(1.5));
  }

  /// The yarn left, as much as the wait left, and its thread to the needle.
  void _paintBall(Canvas canvas, Size size, double edge, Color color) {
    final radius = max(4.0, _ball * sqrt(1 - knitted));
    final center = Offset(size.width - _ball - 1, _bottom - radius);
    final from = Offset(edge, _bottom - 4);
    final thread = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(
        (from.dx + center.dx) / 2,
        size.height + 6,
        center.dx - radius * 0.7,
        center.dy + radius * 0.7,
      );
    canvas
      ..drawPath(thread, _outline(4.5))
      ..drawPath(thread, stitchPaint(color, width: 2.5))
      ..drawCircle(
        center.translate(0, 2),
        radius,
        Paint()..color = knit.shadow,
      )
      ..drawCircle(center, radius, Paint()..color = color)
      ..save()
      ..clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      );
    final wound = stitchPaint(
      knit.thread.withValues(alpha: 0.7),
      width: radius / _ball,
    );
    for (var i = -1; i <= 1; i++) {
      canvas
        ..drawCircle(
          center.translate(-radius, i * radius * 0.5),
          radius * 1.1,
          wound,
        )
        ..drawCircle(
          center.translate(i * radius * 0.5, radius),
          radius * 1.1,
          wound,
        );
    }
    canvas
      ..restore()
      ..drawCircle(center, radius, _outline(1.5));
  }

  void _paintNeedle(Canvas canvas, double x) {
    final head = Offset(x + 2, 7);
    final tip = Offset(x - 2, 62);
    canvas
      ..drawLine(head, tip, _outline(7))
      ..drawLine(head, tip, stitchPaint(knit.patch, width: 4))
      ..drawCircle(head, 5.5, Paint()..color = knit.button)
      ..drawCircle(head, 5.5, _outline(1.5));
  }

  Paint _outline(double width) => stitchPaint(knit.outline, width: width);

  @override
  bool shouldRepaint(_ScarfPainter old) =>
      old.yarn != yarn ||
      old.knit != knit ||
      old.seam != seam ||
      old.knitted != knitted ||
      !listEquals(old.stripes, stripes);
}
