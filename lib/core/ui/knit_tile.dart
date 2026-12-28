import 'package:material_ui/material_ui.dart';

import 'knit.dart';
import 'stitches.dart';
import 'yarn_ball.dart';

/// What is drawn on a [KnitTile].
enum TileDrawing { yarn, photo, place }

/// A stitched tile to press, with a drawing and its name below it, or beside
/// it when [wide]. It looks faded while [onPressed] is null.
class KnitTile extends StatelessWidget {
  const KnitTile({
    super.key,
    required this.drawing,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    this.wide = false,
  });

  final TileDrawing drawing;
  final String label;

  /// What it does, also for screen readers.
  final String tooltip;
  final VoidCallback? onPressed;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(
      size: const Size(56, 48),
      painter: _DrawingPainter(drawing, Knit.of(context)),
    );
    final name = Text(label, style: Theme.of(context).textTheme.titleSmall);
    // The tooltip and the card would each be a node of their own.
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        child: Tooltip(
          message: tooltip,
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Opacity(
                opacity: onPressed == null ? 0.4 : 1,
                child: Padding(
                  padding: wide
                      ? const EdgeInsets.all(18)
                      : const EdgeInsets.fromLTRB(10, 18, 10, 16),
                  child: wide
                      ? Row(
                          children: [
                            art,
                            const SizedBox(width: 16),
                            Expanded(child: name),
                          ],
                        )
                      : Column(
                          children: [art, const SizedBox(height: 8), name],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  const _DrawingPainter(this.drawing, this.knit);

  final TileDrawing drawing;
  final Knit knit;

  Paint get _outline => stitchPaint(knit.outline, width: 1.5);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    switch (drawing) {
      case TileDrawing.yarn:
        _paintYarnBall(canvas);
      case TileDrawing.photo:
        _paintPhoto(canvas);
      case TileDrawing.place:
        _paintPlace(canvas);
    }
  }

  void _paintYarnBall(Canvas canvas) {
    paintYarn(
      canvas,
      Path()
        ..moveTo(6, 14)
        ..cubicTo(12, 24, 20, 20, 25, 14),
      knit,
    );
    paintYarnBall(canvas, const Offset(-4, -1), 20, knit.button, knit);
  }

  /// A print held by a pin.
  void _paintPhoto(Canvas canvas) {
    canvas.rotate(-0.1);
    const print = Rect.fromLTRB(-23, -17, 23, 21);
    const picture = Rect.fromLTRB(-18, -12, 18, 11);
    canvas
      ..drawRect(print, Paint()..color = Palette.cream)
      ..drawRect(picture, Paint()..color = knit.envelopeCalm)
      ..drawPath(
        Path()
          ..moveTo(-18, 11)
          ..lineTo(-7, -3)
          ..lineTo(1, 6)
          ..lineTo(8, 0)
          ..lineTo(18, 11)
          ..close(),
        Paint()..color = knit.stitchCalm,
      )
      ..drawRect(print, _outline)
      ..drawLine(const Offset(0, -18), const Offset(0, -9), _outline)
      ..drawCircle(const Offset(0, -19), 4, Paint()..color = knit.button)
      ..drawCircle(const Offset(0, -19), 4, _outline);
  }

  /// A patch with a map pin sewn on.
  void _paintPlace(Canvas canvas) {
    canvas.rotate(0.07);
    final patch = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 46, height: 42),
      const Radius.circular(9),
    );
    canvas
      ..drawRRect(patch, Paint()..color = knit.patch)
      ..drawRRect(patch, _outline);
    drawStitches(
      canvas,
      Path()..addRRect(patch.deflate(5)),
      stitchPaint(Palette.mustardDeep, width: 1.4),
    );
    final pin = Path()
      ..moveTo(0, 13)
      ..cubicTo(-4, 6, -8, 2, -8, -4)
      ..arcToPoint(const Offset(8, -4), radius: const Radius.circular(8))
      ..cubicTo(8, 2, 4, 6, 0, 13)
      ..close();
    canvas
      ..drawPath(pin, Paint()..color = knit.button)
      ..drawPath(pin, _outline)
      ..drawCircle(const Offset(0, -4), 3, Paint()..color = Palette.cream);
  }

  @override
  bool shouldRepaint(_DrawingPainter old) =>
      old.drawing != drawing || old.knit != knit;
}
