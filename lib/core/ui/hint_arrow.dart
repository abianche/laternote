import 'package:material_ui/material_ui.dart';

import 'knit.dart';
import 'stitches.dart';

/// A stitched arrow curving down to whatever sits below its [tip],
/// nudging toward it a few times. Still when the OS turns animations off;
/// decorative and never takes taps.
class HintArrow extends StatefulWidget {
  const HintArrow({super.key});

  static const size = Size(72, 64);

  /// Where its tip is across its width, 0 to 1.
  static const tip = 0.62;

  /// Times it moves down and back before it rests.
  static const _nudges = 4;

  @override
  State<HintArrow> createState() => _HintArrowState();
}

class _HintArrowState extends State<HintArrow>
    with SingleTickerProviderStateMixin {
  late final _nudge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _nudge.value = 0;
    } else if (!_nudge.isAnimating && _nudge.value == 0) {
      // Down and back count separately. A cancelled ticker (on dispose)
      // never completes this future.
      _nudge.repeat(reverse: true, count: 2 * HintArrow._nudges).then((_) {
        if (mounted) _nudge.value = 0;
      });
    }
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox.fromSize(
          size: HintArrow.size,
          child: AnimatedBuilder(
            animation: _nudge,
            builder: (context, _) => CustomPaint(
              painter: _ArrowPainter(
                color: knit.stitch,
                nudge: Curves.easeInOut.transform(_nudge.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({required this.color, required this.nudge});

  final Color color;

  /// 0 at rest, 1 at the bottom of a nudge.
  final double nudge;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.translate(0, nudge * 6);
    final tip = Offset(w * HintArrow.tip, h * 0.86);
    final thread = Path()
      ..moveTo(w * 0.08, h * 0.24)
      ..cubicTo(w * 0.45, h * 0.16, w * 0.66, h * 0.4, tip.dx, tip.dy);
    final paint = stitchPaint(color, width: 3);
    drawStitches(canvas, thread, paint, dash: 6, gap: 5);
    final head = Path()
      ..moveTo(tip.dx - w * 0.14, tip.dy - h * 0.14)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tip.dx + w * 0.13, tip.dy - h * 0.16);
    canvas.drawPath(head, paint..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.color != color || old.nudge != nudge;
}
