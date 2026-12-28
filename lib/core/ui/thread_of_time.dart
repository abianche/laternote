import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'envelope.dart';
import 'knit.dart';
import 'sewn_label.dart';
import 'stitches.dart';

/// The thread before a letter, by the days since the one above it (or since
/// today): it grows evenly between two limits, and a longer wait is a coil.
abstract final class ThreadLength {
  static const min = 24.0;
  static const max = 160.0;

  /// Up to this many days the thread is [min] long.
  static const shortest = 7;

  /// From this many days it is [max] long: a year, also a leap one.
  static const longest = 366;

  static double of(int days) =>
      min +
      (max - min) * ((days - shortest) / (longest - shortest)).clamp(0.0, 1.0);

  static bool coils(int days) => days > longest;
}

/// Where something hangs on the thread, in a list as wide as the screen.
enum ThreadSpot {
  /// In the middle: the needle, and the large letter below it.
  middle,
  left,
  right;

  static const _side = HungLetter.envelopeWidth / 2;

  double _x(double width) => switch (this) {
    middle => width / 2,
    left => SewnLabel.margin.left + _side,
    right =>
      width -
          SewnLabel.margin.right -
          SewnLabel.tabSize -
          HungLetter.tabGap -
          _side,
  };
}

/// Where the thread starts: a threaded needle, marked with [label].
class ThreadStart extends StatelessWidget {
  const ThreadStart(this.label, {super.key});

  final String label;

  static const _height = 76.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      painter: _NeedlePainter(Knit.of(context)),
      child: LayoutBuilder(
        builder: (context, constraints) => Container(
          constraints: const BoxConstraints(minHeight: _height),
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.only(
            left: constraints.maxWidth / 2 + 32,
            right: 16,
          ),
          child: Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// [child], a [SewnLabel] around a [HungLetter], hung on the thread [days]
/// after what is above it. The thread is drawn behind it and goes on to the
/// next one unless it is the [last].
class HungOnThread extends StatelessWidget {
  const HungOnThread({
    super.key,
    required this.days,
    required this.above,
    required this.spot,
    required this.last,
    required this.child,
  });

  final int days;

  /// Where the letter above hangs; null below the needle.
  final ThreadSpot? above;
  final ThreadSpot spot;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ThreadPainter(
      Knit.of(context),
      days: days,
      above: above,
      spot: spot,
      last: last,
    ),
    child: Padding(
      padding: EdgeInsets.only(top: ThreadLength.of(days)),
      child: child,
    ),
  );
}

/// A letter on the thread: its envelope, then what is known about it, beside
/// it or, for the large one in the middle, below. Read as one by screen
/// readers.
class HungLetter extends StatelessWidget {
  const HungLetter({
    super.key,
    required this.spot,
    required this.envelope,
    required this.title,
    this.heading,
    this.subtitle,
    this.note,
  });

  final ThreadSpot spot;

  /// As wide as [widthAt] its spot.
  final Widget envelope;

  /// A small line above [title].
  final String? heading;
  final String title;
  final String? subtitle;

  /// Handwritten.
  final String? note;

  static const envelopeWidth = 84.0;
  static const largeWidth = 168.0;

  /// Between an envelope on the right and the label's tab.
  static const tabGap = 8.0;

  static double widthAt(ThreadSpot spot) =>
      spot == ThreadSpot.middle ? largeWidth : envelopeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final large = spot == ThreadSpot.middle;
    final align = switch (spot) {
      ThreadSpot.middle => TextAlign.center,
      ThreadSpot.left => TextAlign.start,
      ThreadSpot.right => TextAlign.end,
    };
    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading case final heading?)
          Text(
            heading,
            textAlign: align,
            style: knit.label.copyWith(color: theme.colorScheme.secondary),
          ),
        Text(
          title,
          textAlign: align,
          style: large
              ? theme.textTheme.titleLarge
              : theme.textTheme.titleMedium,
        ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            textAlign: align,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (note case final note?)
          Text(
            note,
            textAlign: align,
            style: knit.letter.copyWith(
              fontSize: large ? null : 20,
              height: 1.1,
              color: large
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.tertiary,
            ),
          ),
      ],
    );
    final tilted = Transform.rotate(
      angle: switch (spot) {
        ThreadSpot.middle => 0,
        ThreadSpot.left => -0.05,
        ThreadSpot.right => 0.05,
      },
      child: ShutEnvelope(width: widthAt(spot), child: envelope),
    );
    if (large) {
      return MergeSemantics(
        child: Padding(
          // Centered on the screen, clear of the thread at its side.
          padding: const EdgeInsets.only(left: 40, right: SewnLabel.tabRoom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: tilted),
              const SizedBox(height: 14),
              text,
            ],
          ),
        ),
      );
    }
    // The envelope stays at the top, where the thread reaches it, also next
    // to tall text.
    final beside = Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: envelopeWidth * Envelope.body,
        ),
        child: text,
      ),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(
          right: SewnLabel.tabRoom + tabGap,
          // Keeps the tilted envelope clear of a label pulled out below.
          bottom: 5,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: spot == ThreadSpot.left
              ? [tilted, beside]
              : [beside, tilted],
        ),
      ),
    );
  }
}

/// A safety pin, lying on its side. Decorative.
class SafetyPin extends StatelessWidget {
  const SafetyPin({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(48, 18),
    painter: _PinPainter(Knit.of(context)),
  );
}

/// The large letter's thread leaves it at the side, clear of the text below.
const _lane = 28.0;

class _ThreadPainter extends CustomPainter {
  const _ThreadPainter(
    this.knit, {
    required this.days,
    required this.above,
    required this.spot,
    required this.last,
  });

  final Knit knit;
  final int days;
  final ThreadSpot? above;
  final ThreadSpot spot;
  final bool last;

  @override
  void paint(Canvas canvas, Size size) {
    final from = switch (above) {
      null => ThreadSpot.middle._x(size.width),
      ThreadSpot.middle => _lane,
      final above => above._x(size.width),
    };
    final to = spot._x(size.width);
    final top = ThreadLength.of(days) + SewnLabel.margin.top;
    final envelope = HungLetter.widthAt(spot) * Envelope.body;
    final middle = top + envelope / 2;

    // From just above, so it joins the thread there without a seam.
    final path = Path()..moveTo(from, -1);
    if (ThreadLength.coils(days)) {
      _coil(path, Offset(from, 0), Offset(to, top));
    } else {
      path.cubicTo(from, top * 0.6, to, top * 0.4, to, top);
    }
    path.lineTo(to, middle);
    if (!last) {
      if (spot == ThreadSpot.middle) {
        path.quadraticBezierTo(_lane, middle, _lane, top + envelope);
        path.lineTo(_lane, size.height);
      } else {
        path.lineTo(to, size.height);
      }
    }
    _drawThread(canvas, path, knit);
  }

  static const _turns = 2;
  static const _radius = Size(34, 15);

  /// How much lower each turn of the coil is.
  static const _drop = 16.0;

  /// Two turns halfway from [from] to [to].
  static void _coil(Path path, Offset from, Offset to) {
    final way = to.dx < from.dx ? -1 : 1;
    final center = Offset.lerp(from, to, 0.5)!;
    Offset at(double turns) => center.translate(
      way * _radius.width * sin(2 * pi * turns),
      -_radius.height * cos(2 * pi * turns) + _drop * (turns - _turns / 2),
    );
    final start = at(0);
    path.cubicTo(
      from.dx,
      start.dy * 0.7,
      start.dx - way * 40,
      start.dy,
      start.dx,
      start.dy,
    );
    const steps = 40;
    for (var i = 1; i <= _turns * steps; i++) {
      final point = at(i / steps);
      path.lineTo(point.dx, point.dy);
    }
    final end = at(_turns.toDouble());
    path.cubicTo(
      end.dx + way * 40,
      end.dy,
      to.dx,
      end.dy + (to.dy - end.dy) * 0.3,
      to.dx,
      to.dy,
    );
  }

  @override
  bool shouldRepaint(_ThreadPainter old) =>
      old.knit != knit ||
      old.days != days ||
      old.above != above ||
      old.spot != spot ||
      old.last != last;
}

/// Draws [path] as a thick, stitched thread, bit by bit so that it passes over
/// itself where it crosses.
void _drawThread(Canvas canvas, Path path, Knit knit) {
  Paint line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
  final edge = line(knit.buttonDeep, 8);
  final wool = line(knit.button, 5.5);
  final stitch = stitchPaint(knit.buttonLight, width: 1.5);
  const bit = 9.0;
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += bit) {
      final end = min(d + bit, metric.length);
      canvas
        ..drawPath(metric.extractPath(d, end), edge)
        // Over the edge of the bit before, to hide where they join.
        ..drawPath(metric.extractPath(max(0, d - 1), end), wool)
        ..drawPath(metric.extractPath(d + 1.5, min(d + 6.5, end)), stitch);
    }
  }
}

class _NeedlePainter extends CustomPainter {
  const _NeedlePainter(this.knit);

  final Knit knit;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final eye = Offset(x + 14, 18);
    _drawThread(
      canvas,
      Path()
        ..moveTo(eye.dx, eye.dy)
        ..cubicTo(x + 18, 40, x, 44, x, size.height),
      knit,
    );
    canvas
      ..save()
      ..translate(eye.dx, eye.dy)
      ..rotate(0.65);
    final needle = Path()
      ..moveTo(-5, -4)
      ..quadraticBezierTo(0, -14, 5, -4)
      ..lineTo(4, 34)
      ..quadraticBezierTo(3, 44, 0, 52)
      ..quadraticBezierTo(-3, 44, -4, 34)
      ..close();
    canvas
      ..drawPath(needle, Paint()..color = knit.envelopeCalm)
      ..drawPath(needle, _outline(knit, 1.8))
      ..drawLine(const Offset(0, -4), const Offset(0, 7), _outline(knit, 2.5))
      ..restore();
  }

  @override
  bool shouldRepaint(_NeedlePainter old) => old.knit != knit;
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.knit);

  final Knit knit;

  @override
  void paint(Canvas canvas, Size size) {
    final head = Offset(8, size.height / 2);
    final wire = Path()
      ..moveTo(head.dx, head.dy - 4)
      ..lineTo(size.width - 8, head.dy - 5)
      ..arcToPoint(
        Offset(size.width - 8, head.dy + 5),
        radius: const Radius.circular(5),
      )
      ..lineTo(head.dx, head.dy + 4);
    canvas
      ..drawPath(wire, _outline(knit, 4.5))
      ..drawPath(wire, _outline(knit, 1.5)..color = knit.envelopeCalm)
      ..drawCircle(head, 7, Paint()..color = knit.glow)
      ..drawCircle(head, 7, _outline(knit, 1.8));
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.knit != knit;
}

Paint _outline(Knit knit, double width) => Paint()
  ..color = knit.outline
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;
