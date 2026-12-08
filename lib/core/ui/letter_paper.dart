import 'package:material_ui/material_ui.dart';

import 'knit.dart';
import 'stitches.dart';

/// A soft sheet of ruled letter paper with a stitched edge. Rules are spaced
/// to [Knit.letter]'s line height, so a child in that style writes on them
/// when it starts at [padding]'s top.
class LetterPaper extends StatelessWidget {
  const LetterPaper({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 22, 22, 26),
  });

  final Widget child;
  final EdgeInsets padding;

  static const _radius = 22.0;

  @override
  Widget build(BuildContext context) {
    final k = Knit.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: k.fabric,
        shape: StitchedBorder(
          radius: _radius,
          stitch: k.stitchCalm,
          inset: 8,
        ),
        shadows: [
          BoxShadow(
            color: k.shadow.withValues(alpha: k.shadow.a / 2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _RulesPainter(
          rule: k.rule,
          top: padding.top,
          lineHeight: k.letter.fontSize! * k.letter.height!,
          sideInset: 16,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _RulesPainter extends CustomPainter {
  const _RulesPainter({
    required this.rule,
    required this.top,
    required this.lineHeight,
    required this.sideInset,
  });

  final Color rule;
  final double top;
  final double lineHeight;
  final double sideInset;

  @override
  void paint(Canvas canvas, Size size) => paintLetterRules(
    canvas,
    // Inside the stitching.
    Rect.fromLTRB(sideInset, top, size.width - sideInset, size.height - 14),
    color: rule,
    lineHeight: lineHeight,
  );

  @override
  bool shouldRepaint(_RulesPainter old) =>
      old.rule != rule ||
      old.top != top ||
      old.lineHeight != lineHeight ||
      old.sideInset != sideInset;
}

/// Rules [area] for text lines of [lineHeight] that start at its top, each
/// just under a baseline; shared with the printed letter.
void paintLetterRules(
  Canvas canvas,
  Rect area, {
  required Color color,
  required double lineHeight,
}) {
  final pen = Paint()
    ..color = color
    ..strokeWidth = 1.5;
  for (var y = area.top + lineHeight * 0.8; y < area.bottom; y += lineHeight) {
    canvas.drawLine(Offset(area.left, y), Offset(area.right, y), pen);
  }
}
