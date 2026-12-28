import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'knit.dart';
import 'stitches.dart';

enum _Weave { knitted, gingham, dots, stripes, diagonal }

/// The fabrics a quilt is made of.
enum QuiltFabric {
  sageKnit(_Weave.knitted),
  tomatoKnit(_Weave.knitted),
  mustardKnit(_Weave.knitted),
  sageGingham(_Weave.gingham),
  tomatoGingham(_Weave.gingham),
  mustardDots(_Weave.dots),
  sageDots(_Weave.dots),
  tomatoDots(_Weave.dots),
  peachStripes(_Weave.stripes),
  mustardDiagonal(_Weave.diagonal);

  const QuiltFabric(this._weave);

  /// The fabric for [id]: always the same one, on every device and launch,
  /// so the hash is spelled out here (32-bit FNV-1a) and must not change.
  factory QuiltFabric.of(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return values[hash % values.length];
  }

  final _Weave _weave;

  ({Color base, Color pattern, Color seam}) _colors(Knit k) {
    final ink = k.outline.withValues(alpha: 0.55);
    return switch (this) {
      sageKnit => (
        base: k.stitchCalm,
        pattern: k.outline.withValues(alpha: 0.22),
        seam: k.thread,
      ),
      tomatoKnit => (
        base: k.button,
        pattern: k.buttonDeep.withValues(alpha: 0.6),
        seam: k.thread,
      ),
      mustardKnit => (
        base: k.glow,
        pattern: k.outline.withValues(alpha: 0.22),
        seam: ink,
      ),
      sageGingham => (base: k.envelopeCalm, pattern: k.stitchCalm, seam: ink),
      tomatoGingham => (base: k.envelope, pattern: k.button, seam: ink),
      mustardDots => (base: k.patch, pattern: k.button, seam: ink),
      sageDots => (base: k.stitchCalm, pattern: k.thread, seam: k.thread),
      tomatoDots => (base: k.buttonDeep, pattern: k.thread, seam: k.thread),
      peachStripes => (base: k.envelope, pattern: k.buttonLight, seam: ink),
      mustardDiagonal => (base: k.patch, pattern: k.glow, seam: ink),
    };
  }
}

/// A square of [fabric] sewn into a quilt, with [marks] on a round label in
/// the middle. It fills its box; once [lifted] it comes loose, larger and
/// tilted, over the patches around it.
///
/// Decorative: say what it stands for in a label.
class QuiltPatch extends StatelessWidget {
  const QuiltPatch({
    super.key,
    required this.fabric,
    this.marks = const [],
    this.lifted = false,
  });

  final QuiltFabric fabric;

  /// At most two.
  final List<IconData> marks;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return ExcludeSemantics(
      child: AnimatedRotation(
        turns: lifted ? -0.012 : 0,
        duration: duration,
        child: AnimatedScale(
          scale: lifted ? 1.14 : 1,
          duration: duration,
          child: CustomPaint(
            painter: _PatchPainter(fabric, knit, lifted: lifted),
            child: marks.isEmpty
                ? const SizedBox.expand()
                : Center(child: _Label(marks)),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.marks);

  final List<IconData> marks;

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: knit.fabric,
        shape: StadiumBorder(side: BorderSide(color: knit.outline, width: 1.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mark in marks)
              Icon(
                mark,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }
}

class _PatchPainter extends CustomPainter {
  const _PatchPainter(this.fabric, this.knit, {required this.lifted});

  final QuiltFabric fabric;
  final Knit knit;
  final bool lifted;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final (:base, :pattern, :seam) = fabric._colors(knit);
    if (lifted) {
      canvas.drawRect(rect.translate(0, 3), Paint()..color = knit.shadow);
    }
    canvas
      ..drawRect(rect, Paint()..color = base)
      ..save()
      ..clipRect(rect);
    _paintWeave(canvas, size, pattern);
    canvas.restore();
    drawStitches(
      canvas,
      Path()..addRect(rect.deflate(size.shortestSide * 0.09)),
      stitchPaint(seam, width: 1.4),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = knit.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = lifted ? 3 : 1.2,
    );
  }

  /// Every measure is a share of the patch, so a fabric looks the same at
  /// any size.
  void _paintWeave(Canvas canvas, Size size, Color color) {
    final fill = Paint()..color = color;
    switch (fabric._weave) {
      case _Weave.knitted:
        final w = size.width / 7;
        final h = size.height / 9;
        final stitches = Path();
        for (var row = -1; row < 10; row++) {
          for (var column = 0; column < 7; column++) {
            final x = column * w;
            final y = row * h;
            stitches
              ..moveTo(x + w * 0.1, y)
              ..lineTo(x + w * 0.5, y + h)
              ..lineTo(x + w * 0.9, y);
          }
        }
        canvas.drawPath(
          stitches,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.3,
        );
      case _Weave.gingham:
        final half = Paint()..color = color.withValues(alpha: 0.45);
        final step = size.width / 7;
        for (var i = 1; i < 7; i += 2) {
          canvas
            ..drawRect(Rect.fromLTWH(i * step, 0, step, size.height), half)
            ..drawRect(
              Rect.fromLTWH(0, i * step, size.width, step),
              half,
            );
        }
      case _Weave.dots:
        final step = size.width / 5;
        for (var row = 0; row <= 10; row++) {
          for (var column = 0; column <= 5; column++) {
            canvas.drawCircle(
              Offset((column + (row.isOdd ? 0.5 : 0)) * step, row * step / 2),
              step * 0.14,
              fill,
            );
          }
        }
      case _Weave.stripes:
        final step = size.width / 9;
        for (var i = 1; i < 9; i += 2) {
          canvas.drawRect(Rect.fromLTWH(i * step, 0, step, size.height), fill);
        }
      case _Weave.diagonal:
        final step = size.width / 4;
        final stripe = Paint()
          ..color = color
          ..strokeWidth = step * sqrt1_2 / 1.4;
        for (var i = 0; i <= 8; i++) {
          canvas.drawLine(
            Offset(i * step + step, -step),
            Offset(i * step - size.height - step, size.height + step),
            stripe,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_PatchPainter old) =>
      old.fabric != fabric || old.knit != knit || old.lifted != lifted;
}
