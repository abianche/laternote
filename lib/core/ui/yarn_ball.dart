import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'button_seal.dart';
import 'knit.dart';
import 'stitches.dart';

/// Paints a ball of [color] yarn.
void paintYarnBall(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  Knit knit,
) {
  canvas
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
    width: radius / 17,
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
    ..drawCircle(center, radius, stitchPaint(knit.outline, width: 1.5));
}

/// Paints [path] as red yarn.
void paintYarn(Canvas canvas, Path path, Knit knit) => _paintYarn(
  canvas,
  path,
  edge: knit.buttonDeep,
  wool: knit.button,
  stitch: knit.buttonLight,
);

void _paintYarn(
  Canvas canvas,
  Path path, {
  required Color edge,
  required Color wool,
  required Color stitch,
}) {
  canvas
    ..drawPath(path, stitchPaint(edge, width: 5.5))
    ..drawPath(path, stitchPaint(wool, width: 3.5));
  drawStitches(canvas, path, stitchPaint(stitch, width: 1));
}

/// How far apart the swings of a wavy thread are.
const _step = 9.0;

/// The swing of yarn that follows no sound, from 0 to 1.
const _even = 0.35;

/// Adds a soft curve from [from] to [to], level at both ends.
void _swing(Path path, Offset from, Offset to) {
  final middle = (from.dx + to.dx) / 2;
  path.cubicTo(middle, from.dy, middle, to.dy, to.dx, to.dy);
}

/// A ball of yarn that unwinds while recording: its area is the share of the
/// time that is [left], inside a dashed outline of the full ball, and its
/// thread swings with the sound.
///
/// Decorative: say the time in text.
class RecordingYarn extends StatefulWidget {
  const RecordingYarn({super.key, required this.left, required this.levels});

  /// From 1, a full ball, to 0, nothing.
  final double left;

  /// The latest sound levels, from 0 to 1 and newest first: a new list each
  /// time one is measured. Null for an even thread that doesn't move.
  final List<double>? levels;

  /// The ball's radius with [left] of the time to go.
  static double ballRadius(double left) => 31 * sqrt(left.clamp(0, 1));

  @override
  State<RecordingYarn> createState() => _RecordingYarnState();
}

class _RecordingYarnState extends State<RecordingYarn>
    with SingleTickerProviderStateMixin {
  /// Moves the thread by one swing, in about the time between two levels.
  late final _pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
  );

  /// Counts the levels, so that each keeps its side as it moves on.
  int _count = 0;

  @override
  void didUpdateWidget(RecordingYarn old) {
    super.didUpdateWidget(old);
    if (widget.levels == null) {
      _pull.stop();
    } else if (!identical(widget.levels, old.levels)) {
      _count++;
      _pull.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, 76),
      painter: _RecordingPainter(
        Knit.of(context),
        seam: Theme.of(context).colorScheme.onSurfaceVariant,
        left: widget.left,
        levels: widget.levels,
        count: _count,
        pull: _pull,
      ),
    ),
  );
}

class _RecordingPainter extends CustomPainter {
  _RecordingPainter(
    this.knit, {
    required this.seam,
    required this.left,
    required this.levels,
    required this.count,
    required this.pull,
  }) : super(repaint: pull);

  final Knit knit;

  /// The outline of the full ball.
  final Color seam;
  final double left;
  final List<double>? levels;
  final int count;
  final Animation<double> pull;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final center = Offset(36, middle);
    final radius = RecordingYarn.ballRadius(left);
    drawStitches(
      canvas,
      Path()..addOval(Rect.fromCircle(center: center, radius: 35)),
      stitchPaint(seam, width: 1.4),
    );

    final from = center + Offset(radius, radius) * 0.7;
    final start = Offset(84, middle);
    final thread = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(
        from.dx + 12,
        from.dy + 10,
        start.dx - 14,
        start.dy,
        start.dx,
        start.dy,
      );
    final moved = levels == null ? 1.0 : pull.value;
    var last = start;
    for (var i = 0; last.dx < size.width; i++) {
      final x = start.dx + (i + moved) * _step;
      final level = switch (levels) {
        null => _even,
        final levels when i < levels.length => levels[i],
        _ => 0.0,
      };
      // Starts from rest at the ball.
      final swing =
          (1.5 + level * (middle - 6)) *
          min(1, (x - start.dx) / (2 * _step)) *
          ((count - i).isEven ? 1 : -1);
      final next = Offset(x, middle + swing);
      _swing(thread, last, next);
      last = next;
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    paintYarn(canvas, thread, knit);
    canvas.restore();
    if (radius > 0) paintYarnBall(canvas, center, radius, knit.button, knit);
  }

  @override
  bool shouldRepaint(_RecordingPainter old) =>
      old.knit != knit ||
      old.seam != seam ||
      old.left != left ||
      old.levels != levels ||
      old.count != count;
}

/// A sewn button that moves along a wavy thread as something plays: red up to
/// [value] (0 to 1), plain after. With [onSeek], dragging along the thread
/// moves the button, whatever [value] is meanwhile, and so does a tap.
///
/// Decorative: say the progress in text, and give screen readers another way
/// to move.
class PlaybackYarn extends StatefulWidget {
  const PlaybackYarn(this.value, {super.key, this.onDrag, this.onSeek});

  final double value;

  /// Called with where the button is as it is dragged, then with null.
  final ValueChanged<double?>? onDrag;

  /// Called once with where the thread was tapped or the button let go.
  final ValueChanged<double>? onSeek;

  @override
  State<PlaybackYarn> createState() => _PlaybackYarnState();
}

class _PlaybackYarnState extends State<PlaybackYarn> {
  /// Where the button is while it is dragged.
  double? _dragged;

  /// The value that puts the button under [position].
  double _at(Offset position) {
    const button = _PlaybackPainter._button;
    final length = context.size!.width - 2 * button;
    return ((position.dx - button) / length).clamp(0, 1);
  }

  void _drag(Offset position) {
    final value = _at(position);
    setState(() => _dragged = value);
    widget.onDrag?.call(value);
  }

  void _letGo() {
    final value = _dragged;
    if (value == null) return;
    setState(() => _dragged = null);
    widget.onSeek?.call(value);
    widget.onDrag?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final seeks = widget.onSeek != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: seeks
          ? (details) => widget.onSeek?.call(_at(details.localPosition))
          : null,
      onHorizontalDragStart: seeks
          ? (details) => _drag(details.localPosition)
          : null,
      onHorizontalDragUpdate: seeks
          ? (details) => _drag(details.localPosition)
          : null,
      onHorizontalDragEnd: seeks ? (_) => _letGo() : null,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _dragged ?? widget.value.clamp(0, 1)),
          // About the time between two positions of the player.
          duration: _dragged != null || MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          builder: (context, value, _) => CustomPaint(
            // High enough to touch.
            size: const Size(double.infinity, kMinInteractiveDimension),
            painter: _PlaybackPainter(
              value,
              Knit.of(context),
              wool: colors.outlineVariant,
              edge: colors.outline,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaybackPainter extends CustomPainter {
  const _PlaybackPainter(
    this.value,
    this.knit, {
    required this.wool,
    required this.edge,
  });

  final double value;
  final Knit knit;

  /// The yarn that hasn't played yet.
  final Color wool;
  final Color edge;

  static const _button = 13.0;

  /// How far the thread swings to each side.
  static const _height = _even * 22.4;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    // Ends under the button once all has played.
    final length = size.width - 3 - _button;
    final swings = max(1, length ~/ _step);
    final step = length / swings;
    var last = Offset(3, middle);
    final thread = Path()..moveTo(last.dx, last.dy);
    for (var i = 1; i <= swings; i++) {
      final next = Offset(
        3 + i * step,
        middle + (i.isEven ? 1 : -1) * _height,
      );
      _swing(thread, last, next);
      last = next;
    }
    final x = _button + (size.width - 2 * _button) * value;
    _paintYarn(canvas, thread, edge: edge, wool: wool, stitch: knit.fabric);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, x, size.height));
    paintYarn(canvas, thread, knit);
    canvas.restore();
    paintButtonSeal(canvas, Offset(x, middle), _button, knit);
  }

  @override
  bool shouldRepaint(_PlaybackPainter old) =>
      old.value != value ||
      old.knit != knit ||
      old.wool != wool ||
      old.edge != edge;
}
