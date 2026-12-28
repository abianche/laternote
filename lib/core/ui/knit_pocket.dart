import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'envelope.dart';
import 'knit.dart';
import 'stitches.dart';

/// A knitted pocket to tap, with a cloth label sewn on and an envelope
/// peeking out for each of [count], up to [maxEnvelopes]. A selected pocket
/// has a mustard label and sits a little higher.
///
/// Only what is drawn takes taps, so something behind it can be tapped beside
/// the envelopes.
///
/// To screen readers it is one button that reads its label and says whether
/// it is selected.
class KnitPocket extends StatelessWidget {
  const KnitPocket({
    super.key,
    required this.name,
    required this.count,
    required this.countText,
    required this.selected,
    required this.onTap,
    this.calm = false,
    this.flat = false,
  });

  final String name;

  /// How many are inside.
  final int count;

  /// Written under [name]; null while the count isn't known.
  final String? countText;
  final bool selected;
  final VoidCallback onTap;

  /// Sage wool and envelopes, for letters on their way, instead of tomato.
  final bool calm;

  /// Lower, with its label on one line, for a short screen.
  final bool flat;

  static const maxEnvelopes = 5;

  /// How much higher it sits when selected.
  static const _lift = 4.0;

  /// The height of a pocket, with room for its envelopes. The label grows
  /// with the user's text size up to a point; past it the text shrinks to fit.
  static double heightOf(BuildContext context, {required bool flat}) =>
      _peek(flat) + _cuff(flat) + _bodyHeight(context, flat) + _lift;

  static double _peek(bool flat) => flat ? 11 : 18;
  static double _cuff(bool flat) => flat ? 12 : 15;
  static double _labelTop(bool flat) => flat ? 4 : 6;

  static double _labelHeight(BuildContext context, bool flat) =>
      (flat ? 28 : 42) *
      (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1, 1.4);

  static double _bodyHeight(BuildContext context, bool flat) =>
      _labelTop(flat) + _labelHeight(context, flat) + (flat ? 11 : 13);

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final theme = Theme.of(context);
    return TweenAnimationBuilder(
      tween: Tween<double>(end: selected ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, lifted, _) {
        final ink = Color.lerp(
          theme.colorScheme.onSurface,
          knit.outline,
          lifted,
        );
        return Padding(
          padding: EdgeInsets.only(
            top: _lift * (1 - lifted),
            bottom: _lift * lifted,
          ),
          child: MergeSemantics(
            child: Semantics(
              button: true,
              selected: selected,
              inMutuallyExclusiveGroup: true,
              child: CustomPaint(
                painter: _PocketPainter(
                  knit,
                  envelopes: min(count, maxEnvelopes),
                  calm: calm,
                  peek: _peek(flat),
                  cuff: _cuff(flat),
                ),
                child: ClipPath(
                  clipper: _PocketShape(
                    envelopes: min(count, maxEnvelopes),
                    peek: _peek(flat),
                    cuff: _cuff(flat),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: const BorderRadius.all(Radius.circular(22)),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          14,
                          _peek(flat) + _cuff(flat) + _labelTop(flat),
                          14,
                          0,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            height: _labelHeight(context, flat),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: ShapeDecoration(
                              color: Color.lerp(
                                knit.fabric,
                                knit.patch,
                                lifted,
                              ),
                              shape: StitchedBorder(
                                side: BorderSide(
                                  color: knit.outline,
                                  width: 1.5,
                                ),
                                radius: 9,
                                stitch: ink!.withValues(alpha: 0.4),
                                inset: 3.5,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Flex(
                                direction: flat
                                    ? Axis.horizontal
                                    : Axis.vertical,
                                mainAxisSize: MainAxisSize.min,
                                spacing: flat ? 10 : 0,
                                children: [
                                  Text(
                                    name,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: ink,
                                          height: 1.2,
                                        ),
                                  ),
                                  if (countText case final text?)
                                    Text(
                                      text,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: ink,
                                            height: 1.2,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Where the envelopes of a pocket of [size] peek out, those in front last.
/// Each is placed by the middle of its closed top edge.
Iterable<({Offset top, double angle})> _fan(Size size, int count, double peek) {
  final width = _envelopeWidth(size);
  final spread = min((size.width - width) / 2 - 8, width * 0.55);
  final places = [
    for (var i = 0; i < count; i++) count == 1 ? 0.0 : i / (count - 1) * 2 - 1,
  ]..sort((a, b) => b.abs().compareTo(a.abs()));
  return places.map(
    (place) => (
      top: Offset(
        size.width / 2 + place * spread,
        3 + (peek / 4) * place.abs(),
      ),
      angle: count == 1 ? -0.04 : place * 0.09,
    ),
  );
}

double _envelopeWidth(Size size) => min(size.width * 0.55, 88);

/// The knitted part below the cuff, and the cuff.
RRect _bodyShape(Size size, double peek, double cuff) =>
    RRect.fromLTRBAndCorners(
      5,
      peek + cuff / 2,
      size.width - 5,
      size.height - _PocketPainter._shadow - 1,
      bottomLeft: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );

RRect _cuffShape(Size size, double peek, double cuff) => RRect.fromLTRBR(
  1,
  peek,
  size.width - 1,
  peek + cuff,
  Radius.circular(min(8, cuff / 2)),
);

/// The outline of a pocket and its envelopes, which takes the taps.
class _PocketShape extends CustomClipper<Path> {
  const _PocketShape({
    required this.envelopes,
    required this.peek,
    required this.cuff,
  });

  final int envelopes;
  final double peek;
  final double cuff;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..addRRect(_bodyShape(size, peek, cuff))
      ..addRRect(_cuffShape(size, peek, cuff));
    final width = _envelopeWidth(size);
    for (final (:top, :angle) in _fan(size, envelopes, peek)) {
      path.addPath(
        Path()..addRect(Rect.fromLTWH(-width / 2, 0, width, peek)),
        Offset.zero,
        matrix4: (Matrix4.translationValues(
          top.dx,
          top.dy,
          0,
        )..rotateZ(angle)).storage,
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_PocketShape old) =>
      old.envelopes != envelopes || old.peek != peek || old.cuff != cuff;
}

class _PocketPainter extends CustomPainter {
  const _PocketPainter(
    this.knit, {
    required this.envelopes,
    required this.calm,
    required this.peek,
    required this.cuff,
  });

  final Knit knit;
  final int envelopes;
  final bool calm;

  /// Room above the cuff.
  final double peek;
  final double cuff;

  static const _shadow = 3.0;

  // The shape inside takes the taps.
  @override
  bool hitTest(Offset position) => false;

  @override
  void paint(Canvas canvas, Size size) {
    final wool = calm ? knit.stitchCalm : knit.button;
    final edge = Paint()
      ..color = knit.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final cuffShape = _cuffShape(size, peek, cuff);
    final body = _bodyShape(size, peek, cuff);

    _paintEnvelopes(canvas, size);

    canvas
      ..drawRRect(
        body.shift(const Offset(0, _shadow)),
        Paint()..color = knit.shadow,
      )
      ..drawRRect(body, Paint()..color = wool)
      ..save()
      ..clipRRect(body);
    // Knit stitches: rows of little Vs.
    final knots = Path();
    for (var y = body.top; y < body.bottom; y += 7) {
      for (var x = body.left; x < body.right; x += 9) {
        knots
          ..moveTo(x, y)
          ..lineTo(x + 4.5, y + 5)
          ..lineTo(x + 9, y);
      }
    }
    canvas
      ..drawPath(
        knots,
        stitchPaint(knit.outline.withValues(alpha: 0.2), width: 2),
      )
      ..restore();
    final seam = body.deflate(7);
    drawStitches(
      canvas,
      Path()
        ..moveTo(seam.left, peek + cuff + 5)
        ..lineTo(seam.left, seam.bottom - 15)
        ..arcToPoint(
          Offset(seam.left + 15, seam.bottom),
          radius: const Radius.circular(15),
          clockwise: false,
        )
        ..lineTo(seam.right - 15, seam.bottom)
        ..arcToPoint(
          Offset(seam.right, seam.bottom - 15),
          radius: const Radius.circular(15),
          clockwise: false,
        )
        ..lineTo(seam.right, peek + cuff + 5),
      stitchPaint(knit.thread),
    );
    canvas
      ..drawRRect(body, edge)
      ..drawRRect(cuffShape, Paint()..color = wool);
    // The ribbing of the cuff.
    final rib = stitchPaint(knit.outline.withValues(alpha: 0.25), width: 2.5);
    for (var x = cuffShape.left + 7; x < cuffShape.right - 4; x += 7) {
      canvas.drawLine(
        Offset(x, cuffShape.top + 3),
        Offset(x, cuffShape.bottom - 3),
        rib,
      );
    }
    canvas.drawRRect(cuffShape, edge);
  }

  /// A fan of envelopes, the middle one in front.
  void _paintEnvelopes(Canvas canvas, Size size) {
    if (envelopes == 0) return;
    final width = _envelopeWidth(size);
    final painter = EnvelopePainter(
      knit,
      flap: 0,
      sealed: true,
      undone: 0,
      glow: 0,
      stamped: false,
      calm: calm,
      letter: null,
    );
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, peek + cuff / 2));
    for (final (:top, :angle) in _fan(size, envelopes, peek)) {
      canvas
        ..save()
        ..translate(top.dx, top.dy)
        ..rotate(angle)
        // The drawing starts with room for an open flap.
        ..translate(-width / 2, -width * (Envelope.aspect - Envelope.body));
      painter.paint(canvas, Size(width, width * Envelope.aspect));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PocketPainter old) =>
      old.knit != knit ||
      old.envelopes != envelopes ||
      old.calm != calm ||
      old.peek != peek ||
      old.cuff != cuff;
}
