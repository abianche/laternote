import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'envelope.dart';
import 'knit.dart';
import 'stitches.dart';

/// The thread before a letter, by the days since the one above it (or since
/// today): it grows evenly between two limits, and a longer wait is a coil.
abstract final class ThreadLength {
  static const min = 64.0;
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
    left => HungLetter.margin.left + _side,
    right => width - HungLetter.margin.right - _side,
  };
}

/// The wait before the next letter on the thread, in days, and where it hangs.
typedef NextOnThread = ({int days, ThreadSpot spot});

/// Where the thread starts: a threaded needle, marked with [label], [days]
/// before the large letter below it.
class ThreadStart extends StatelessWidget {
  const ThreadStart(this.label, {super.key, required this.days});

  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      painter: _NeedlePainter(Knit.of(context), days),
      child: LayoutBuilder(
        builder: (context, constraints) => Container(
          constraints: BoxConstraints(
            minHeight: _NeedlePainter.eye + ThreadLength.of(days),
          ),
          alignment: Alignment.topLeft,
          padding: EdgeInsets.only(
            top: 6,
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

/// [child], a [HungLetter], with the thread that goes on to the [next] one,
/// null for the last. The thread starts behind this envelope and ends behind
/// the next, so it is one line wherever it can be seen.
class HungOnThread extends StatelessWidget {
  const HungOnThread({
    super.key,
    required this.spot,
    required this.next,
    required this.child,
  });

  final ThreadSpot spot;
  final NextOnThread? next;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    // The same widgets also for the last, so that [child] keeps its state when
    // it becomes the last or stops being it.
    return CustomPaint(
      painter: next == null
          ? null
          : _ThreadPainter(Knit.of(context), spot: spot, next: next),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: next == null ? 0 : ThreadLength.of(next.days),
        ),
        child: child,
      ),
    );
  }
}

/// A letter on the thread: its envelope, then what is known about it, beside
/// it or, for the large one in the middle, below. All of it takes a tap.
class HungLetter extends StatelessWidget {
  const HungLetter({
    super.key,
    required this.spot,
    required this.envelope,
    required this.title,
    this.heading,
    this.subtitle,
    this.note,
    required this.onTap,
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
  final VoidCallback onTap;

  /// The room around it; none above, where the thread reaches its envelope.
  static const margin = EdgeInsets.fromLTRB(16, 0, 16, 7);

  static const envelopeWidth = 84.0;
  static const largeWidth = 168.0;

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
    return Padding(
      padding: margin,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: large ? _below(tilted, text) : _beside(tilted, text),
        ),
      ),
    );
  }

  Widget _below(Widget envelope, Widget text) => Padding(
    // Clear of the thread at its side.
    padding: const EdgeInsets.symmetric(horizontal: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: envelope),
        const SizedBox(height: 14),
        text,
      ],
    ),
  );

  Widget _beside(Widget envelope, Widget text) {
    final beside = Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: envelopeWidth * Envelope.body,
        ),
        child: text,
      ),
    );
    return Row(
      // The envelope stays at the top, where the thread reaches it, also next
      // to tall text.
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: spot == ThreadSpot.left
          ? [envelope, beside]
          : [beside, envelope],
    );
  }
}

/// The large letter's thread leaves it at the side, clear of the text below.
const _lane = 28.0;

class _ThreadPainter extends CustomPainter {
  const _ThreadPainter(this.knit, {required this.spot, required this.next});

  final Knit knit;
  final ThreadSpot spot;
  final NextOnThread next;

  /// How round the thread turns from the large letter into its [_lane].
  static const _turn = 40.0;

  @override
  void paint(Canvas canvas, Size size) {
    final x = spot._x(size.width);
    final middle = HungLetter.widthAt(spot) * Envelope.body / 2;
    final path = Path()..moveTo(x, middle);
    if (spot == ThreadSpot.middle) {
      path
        ..lineTo(_lane + _turn, middle)
        ..arcToPoint(
          const Offset(_lane, _turn).translate(0, middle),
          radius: const Radius.circular(_turn),
          clockwise: false,
        );
    }
    _drawThreadTo(
      canvas,
      path,
      knit,
      from: Offset(
        spot == ThreadSpot.middle ? _lane : x,
        size.height - ThreadLength.of(next.days),
      ),
      next: next,
      width: size.width,
    );
  }

  @override
  bool shouldRepaint(_ThreadPainter old) =>
      old.knit != knit || old.spot != spot || old.next != next;
}

/// Continues [path] down to [from], along the wait and to behind the [next]
/// envelope, then draws it.
void _drawThreadTo(
  Canvas canvas,
  Path path,
  Knit knit, {
  required Offset from,
  required NextOnThread next,
  required double width,
}) {
  final (:days, :spot) = next;
  final to = Offset(spot._x(width), from.dy + ThreadLength.of(days));
  path.lineTo(from.dx, from.dy);
  final coils = ThreadLength.coils(days);
  if (!coils) {
    _bend(path, from, to);
  } else if ((to.dx - from.dx).abs() < 2 * _Coil.wide) {
    _Coil.beside(path, from, to);
  } else {
    _Coil.between(path, from, to);
  }
  path.lineTo(to.dx, to.dy + HungLetter.widthAt(spot) * Envelope.body / 2);
  _drawThread(canvas, path, knit, crosses: coils);
}

/// Down from [from] and down into [to]: two arcs of the same radius with a
/// straight line between them, so that no point bends more than the arcs.
void _bend(Path path, Offset from, Offset to) {
  final height = to.dy - from.dy;
  final across = (to.dx - from.dx).abs();
  if (across > 0) {
    final right = to.dx > from.dx;
    // Up to half the height would fit; less leaves the line a slope.
    final radius = height * 0.42;
    // The line touches both circles, passing between their centers.
    final centers = Offset(across - 2 * radius, height);
    final turn =
        pi / 2 - centers.direction + asin(2 * radius / centers.distance);
    final arc = Offset(
      (right ? 1 : -1) * radius * (1 - cos(turn)),
      radius * sin(turn),
    );
    final start = from + arc;
    final end = to - arc;
    path
      ..arcToPoint(start, radius: Radius.circular(radius), clockwise: !right)
      ..lineTo(end.dx, end.dy)
      ..arcToPoint(to, radius: Radius.circular(radius), clockwise: right);
  }
}

/// The coil of a long wait. Its half turns down are wider than those back up,
/// so each turn is lower than the one before.
abstract final class _Coil {
  static const _down = 30.0;
  static const _up = 22.0;

  /// The height of the first turn and what the second adds.
  static const _height = 2 * (2 * _down - _up);

  /// From twice this far apart the coil fits between two letters.
  static const wide = (ThreadLength.max - _height) / 2;

  /// The least the thread bends into and out of the coil when [beside].
  static const _reach = 26.0;

  /// A half turn from [at], the top or the bottom of the coil.
  static Offset _half(
    Path path,
    Offset at, {
    required bool down,
    required bool clockwise,
  }) {
    final radius = down ? _down : _up;
    final end = at.translate(0, down ? 2 * radius : -2 * radius);
    path.arcToPoint(
      end,
      radius: Radius.circular(radius),
      clockwise: clockwise,
    );
    return end;
  }

  /// Two turns halfway across.
  static void between(Path path, Offset from, Offset to) {
    final right = to.dx > from.dx;
    final way = right ? 1 : -1;
    var at = Offset((from.dx + to.dx) / 2, from.dy + wide);
    path
      ..arcToPoint(
        Offset(from.dx + way * wide, at.dy),
        radius: const Radius.circular(wide),
        clockwise: !right,
      )
      ..lineTo(at.dx, at.dy);
    for (final down in [true, false, true, false]) {
      at = _half(path, at, down: down, clockwise: right);
    }
    final out = min(60.0, (to.dx - at.dx).abs());
    path
      ..lineTo(to.dx - way * out, at.dy)
      ..arcToPoint(
        Offset(to.dx, at.dy + out),
        radius: Radius.circular(out),
        clockwise: right,
      );
  }

  /// A turn and a half on the right, when [to] is nearly below [from].
  static void beside(Path path, Offset from, Offset to) {
    final x = max(from.dx, to.dx) + _reach;
    final into = x - from.dx;
    final out = x - to.dx;
    var at = Offset(x, to.dy - out - _height);
    path
      ..lineTo(from.dx, at.dy - into)
      ..arcToPoint(at, radius: Radius.circular(into), clockwise: false);
    for (final down in [true, false, true]) {
      at = _half(path, at, down: down, clockwise: true);
    }
    path.arcToPoint(to, radius: Radius.circular(out), clockwise: false);
  }
}

/// Draws [path] as a thick, stitched thread. One that [crosses] itself is then
/// drawn again bit by bit over the whole, so that it passes over what came
/// before.
void _drawThread(
  Canvas canvas,
  Path path,
  Knit knit, {
  required bool crosses,
}) {
  Paint line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;
  final edge = line(knit.buttonDeep, 8);
  final wool = line(knit.button, 5.5);
  final stitch = stitchPaint(knit.buttonLight, width: 1.5);
  const step = 9.0;
  // Shorter than half a turn, and ends between two stitches.
  const bit = 7 * step;
  final metric = path.computeMetrics().single;
  void stitches(double start, double end) {
    for (var d = start; d < end; d += step) {
      canvas.drawPath(
        metric.extractPath(d + 2, min(d + 7, metric.length)),
        stitch,
      );
    }
  }

  canvas
    ..drawPath(path, edge)
    ..drawPath(path, wool);
  stitches(0, metric.length);
  if (!crosses) return;
  for (var d = 0.0; d < metric.length; d += bit) {
    final end = min(d + bit, metric.length);
    canvas
      ..drawPath(metric.extractPath(d, end), edge)
      // Over the ends of the edge, which would show as a line across.
      ..drawPath(metric.extractPath(max(0, d - 1), end + 1), wool);
    stitches(d, end);
  }
}

class _NeedlePainter extends CustomPainter {
  const _NeedlePainter(this.knit, this.days);

  final Knit knit;
  final int days;

  /// How far down the thread leaves the needle.
  static const eye = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final start = Offset(x + 14, eye);
    _drawThreadTo(
      canvas,
      Path()..moveTo(start.dx, start.dy),
      knit,
      from: start,
      next: (days: days, spot: ThreadSpot.middle),
      width: size.width,
    );
    canvas
      ..save()
      ..translate(start.dx, start.dy)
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
  bool shouldRepaint(_NeedlePainter old) =>
      old.knit != knit || old.days != days;
}

Paint _outline(Knit knit, double width) => Paint()
  ..color = knit.outline
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;
