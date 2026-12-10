import 'package:material_ui/material_ui.dart';

import 'envelope.dart';
import 'knit.dart';
import 'stitches.dart';

/// The production app icon with rounded corners, in the light colors also in
/// dark mode, like the store icons. Decorative to screen readers.
class AppIcon extends StatelessWidget {
  const AppIcon({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      // Follows the stitched rim.
      borderRadius: BorderRadius.circular(size * (_rimInset + _rimRadius)),
      child: CustomPaint(
        size: Size.square(size),
        painter: const _AppIconPainter(),
      ),
    ),
  );
}

class _AppIconPainter extends CustomPainter {
  const _AppIconPainter();

  @override
  void paint(Canvas canvas, Size size) => paintAppIcon(canvas, size.width);

  @override
  bool shouldRepaint(_AppIconPainter old) => false;
}

const _rimInset = 0.07;
const _rimRadius = 0.17;

/// Paints the full icon, [size] square: background, a stitched rim and the
/// mark in [knit]'s colors (light by default). Shared with `tool/branding/`,
/// which paints the development and dark icons in other colors. For another
/// size pass it here: shadows don't shrink with a scaled canvas.
void paintAppIcon(
  Canvas canvas,
  double size, {
  Color background = Palette.oat,
  Color rim = Palette.tan,
  Knit? knit,
}) {
  final s = size;
  final square = Offset.zero & Size.square(s);
  canvas.drawRect(square, Paint()..color = background);
  drawStitches(
    canvas,
    Path()..addRRect(
      RRect.fromRectAndRadius(
        square.deflate(s * _rimInset),
        Radius.circular(s * _rimRadius),
      ),
    ),
    stitchPaint(rim.withValues(alpha: 0.8), width: s / 90),
    dash: s / 28,
    gap: s / 40,
  );
  paintAppIconMark(canvas, size, scale: appIconMarkScale, knit: knit);
}

/// The mark's width on the full icon, as a share of the icon's.
const appIconMarkScale = 0.62;

/// Paints a sealed envelope centred on an icon of [size], [scale] × its width
/// wide, in [knit]'s colors (light by default).
void paintAppIconMark(
  Canvas canvas,
  double size, {
  required double scale,
  Knit? knit,
}) {
  final s = size;
  final w = s * scale;
  final h = w * Envelope.aspect;
  final bodyCenterY = h - w * 0.64 / 2;
  canvas
    ..save()
    ..translate((s - w) / 2, s / 2 - bodyCenterY);
  EnvelopePainter(
    knit ?? Knit.light,
    flap: 0,
    sealed: true,
    undone: 0,
    glow: 0,
    stamped: false,
    calm: false,
    letter: null,
  ).paint(canvas, Size(w, h));
  canvas.restore();
}
