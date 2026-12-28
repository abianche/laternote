import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'knit.dart';

/// Draws [path] as a running stitch: short dashes with gaps.
void drawStitches(
  Canvas canvas,
  Path path,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += dash + gap) {
      canvas.drawPath(
        metric.extractPath(d, min(d + dash, metric.length)),
        paint,
      );
    }
  }
}

Paint stitchPaint(Color color, {double width = 1.6}) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

/// A rounded shape with a running stitch [inset] inside its edge, like a
/// sewn patch. [radius] is capped at half the shortest side, so a large
/// radius gives a pill. An [openBottom] one has no lower edge: it goes on below
/// its box, for a sheet that ends with the screen.
class StitchedBorder extends OutlinedBorder {
  const StitchedBorder({
    super.side,
    this.radius = 20,
    this.stitch = const Color(0x00000000),
    this.inset = 6,
    this.openBottom = false,
  });

  final double radius;
  final Color stitch;
  final double inset;
  final bool openBottom;

  RRect _rrect(Rect rect) => RRect.fromRectAndRadius(
    openBottom
        ? Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom + radius)
        : rect,
    Radius.circular(min(radius, rect.shortestSide / 2)),
  );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect).deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style != BorderStyle.none && side.width > 0) {
      canvas.drawRRect(
        _rrect(rect).deflate(side.strokeInset / 2),
        side.toPaint(),
      );
    }
    if (stitch.a > 0 && rect.shortestSide > inset * 3) {
      drawStitches(
        canvas,
        Path()..addRRect(_rrect(rect).deflate(inset)),
        stitchPaint(stitch),
      );
    }
  }

  @override
  StitchedBorder copyWith({BorderSide? side}) => StitchedBorder(
    side: side ?? this.side,
    radius: radius,
    stitch: stitch,
    inset: inset,
    openBottom: openBottom,
  );

  @override
  StitchedBorder scale(double t) => StitchedBorder(
    side: side.scale(t),
    radius: radius * t,
    stitch: stitch,
    inset: inset * t,
    openBottom: openBottom,
  );

  @override
  bool operator ==(Object other) =>
      other is StitchedBorder &&
      other.side == side &&
      other.radius == radius &&
      other.stitch == stitch &&
      other.inset == inset &&
      other.openBottom == openBottom;

  @override
  int get hashCode => Object.hash(side, radius, stitch, inset, openBottom);
}

/// A seam sewn from start to end: bold up to [value] (0 to 1), faint after.
/// Decorative; say the progress in text.
class StitchedProgress extends StatelessWidget {
  const StitchedProgress(this.value, {super.key});

  final double value;

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    return CustomPaint(
      size: const Size(double.infinity, 4),
      painter: _ProgressPainter(
        value.clamp(0, 1),
        sewn: knit.stitch,
        unsewn: knit.rule,
        direction: Directionality.of(context),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  const _ProgressPainter(
    this.value, {
    required this.sewn,
    required this.unsewn,
    required this.direction,
  });

  final double value;
  final Color sewn;
  final Color unsewn;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final y = size.height / 2;
    final seam = Path()
      ..moveTo(0, y)
      ..lineTo(size.width, y);
    drawStitches(canvas, seam, stitchPaint(unsewn, width: 3), dash: 7, gap: 6);
    canvas.clipRect(
      Rect.fromLTRB(-size.height, 0, size.width * value, size.height),
    );
    if (value > 0) {
      drawStitches(canvas, seam, stitchPaint(sewn, width: 3), dash: 7, gap: 6);
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.value != value ||
      old.sewn != sewn ||
      old.unsewn != unsewn ||
      old.direction != direction;
}

/// A running stitch along the bottom of [child], for something to tap in a
/// line of text.
class StitchedUnderline extends StatelessWidget {
  const StitchedUnderline({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _UnderlinePainter(Knit.of(context).stitch),
    child: Padding(padding: const EdgeInsets.only(bottom: 4), child: child),
  );
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => drawStitches(
    canvas,
    Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, size.height),
    stitchPaint(color),
  );

  @override
  bool shouldRepaint(_UnderlinePainter old) => old.color != color;
}

/// A knitted wool texture behind [child].
class Woven extends StatelessWidget {
  const Woven({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: WeavePainter(Knit.of(context).weave),
    // The paint is only as large as the child, which may shrink to its content.
    child: SizedBox.expand(child: child),
  );
}

/// The weave of [Woven].
class WeavePainter extends CustomPainter {
  const WeavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final warp = Paint()
      ..color = color
      ..strokeWidth = 2;
    final weft = Paint()
      ..color = color.withValues(alpha: color.a * 0.7)
      ..strokeWidth = 2;
    for (var x = 1.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), warp);
    }
    for (var y = 1.0; y < size.height; y += 9) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), weft);
    }
  }

  @override
  bool shouldRepaint(WeavePainter old) => old.color != color;
}
