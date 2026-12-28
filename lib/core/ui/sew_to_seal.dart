import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'envelope.dart';
import 'knit.dart';

/// A knitted strip with a needle to drag across it, and an envelope at its
/// end. As the needle moves, the envelope's button is sewn on. Reaching the
/// end calls [onSewn]; letting go earlier pulls the thread out.
///
/// To screen readers and a hardware keyboard it is a button that sews all
/// the way.
class SewToSeal extends StatefulWidget {
  const SewToSeal({
    super.key,
    required this.label,
    required this.instruction,
    required this.sealingLabel,
    required this.onSewn,
    required this.onSealed,
  });

  /// The button's name, to screen readers.
  final String label;

  /// Written above the strip, if not null.
  final String? instruction;

  /// Written there instead once the needle reached the end.
  final String sealingLabel;

  /// Seals, and returns whether it did; if not, the thread comes out. Null
  /// turns the needle off.
  final Future<bool> Function()? onSewn;

  /// Called once it is sealed and the button is sewn on.
  final VoidCallback onSealed;

  /// How far the needle is dragged across a strip of [width].
  static double travel(double width) =>
      width - 2 * _StripPainter.margin - _StripPainter.needleLength;

  @override
  State<SewToSeal> createState() => _SewToSealState();
}

class _SewToSealState extends State<SewToSeal>
    with SingleTickerProviderStateMixin {
  /// How much is sewn, 0 to 1.
  late final _sewn = AnimationController(vsync: this);

  /// Whether the user holds the needle.
  bool _held = false;

  /// From the needle reaching the end until sealing fails, if it does.
  bool _sealing = false;

  /// Whether a hardware keyboard's focus is on the strip.
  bool _focused = false;

  bool get _enabled => widget.onSewn != null && !_sealing;

  @override
  void dispose() {
    _sewn.dispose();
    super.dispose();
  }

  /// Jumps there instead when the OS turns animations off.
  Future<void> _moveTo(double target, Duration duration) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _sewn.value = target;
    } else {
      await _sewn.animateTo(
        target,
        duration: duration,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _pullOut() => _moveTo(
    0,
    Duration(milliseconds: 150 + (450 * _sewn.value).round()),
  );

  /// A tap never seals: the needle only shows that it can be dragged.
  Future<void> _nudge() async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    await _moveTo(0.1, const Duration(milliseconds: 200));
    if (mounted) await _pullOut();
  }

  void _drag(DragUpdateDetails details, double width) {
    if (!_held) return;
    _sewn.value += details.delta.dx / SewToSeal.travel(width);
    if (_sewn.value < 1) return;
    _held = false;
    unawaited(_seal());
  }

  void _letGo() {
    if (!_held) return;
    _held = false;
    unawaited(_pullOut());
  }

  Future<void> _seal() async {
    _held = false;
    setState(() => _sealing = true);
    final sewing = _sewn.value == 1
        ? null
        : _moveTo(1, const Duration(milliseconds: 600));
    final sealed = await widget.onSewn!();
    if (!mounted) return;
    await sewing;
    if (!mounted) return;
    if (sealed) {
      widget.onSealed();
    } else {
      setState(() => _sealing = false);
      await _pullOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final text = _sealing ? widget.sealingLabel : widget.instruction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The button below says it to screen readers, until it is sealing.
        ExcludeSemantics(
          excluding: !_sealing,
          child: text == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      text,
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
        ),
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                enabled: _enabled,
                label: widget.label,
                onTap: _enabled ? _seal : null,
                child: FocusableActionDetector(
                  enabled: _enabled,
                  onShowFocusHighlight: (focused) =>
                      setState(() => _focused = focused),
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) => unawaited(_seal()),
                    ),
                  },
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      // Keeps the needle under the finger from the first touch.
                      dragStartBehavior: DragStartBehavior.down,
                      onTap: _enabled ? _nudge : null,
                      onHorizontalDragStart: _enabled
                          ? (_) {
                              // Also while the thread is still coming out,
                              // so every seal takes the whole drag.
                              _sewn.value = 0;
                              _held = true;
                            }
                          : null,
                      onHorizontalDragUpdate: (details) =>
                          _drag(details, constraints.maxWidth),
                      onHorizontalDragEnd: (_) => _letGo(),
                      child: Opacity(
                        opacity: widget.onSewn == null ? 0.5 : 1,
                        child: CustomPaint(
                          size: const Size(
                            double.infinity,
                            _StripPainter.height,
                          ),
                          painter: _StripPainter(
                            _sewn,
                            knit,
                            focused: _focused,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ShutEnvelope(
              width: 76,
              child: AnimatedBuilder(
                animation: _sewn,
                builder: (_, _) =>
                    Envelope(width: 76, calm: true, sewn: _sewn.value),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.sewn, this.knit, {required this.focused})
    : super(repaint: sewn);

  final Animation<double> sewn;
  final Knit knit;
  final bool focused;

  static const height = 68.0;

  /// Before the first stitch and after the needle's tip at the end. It also
  /// keeps the needle clear of the back gesture at the screen's edge.
  static const margin = 28.0;
  static const needleLength = 52.0;

  /// The width of one cross-stitch, about, and half its height.
  static const _cross = 18.0;
  static const _reach = 11.0;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final strip = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(middle),
    );
    canvas
      ..drawRRect(strip.shift(const Offset(0, 4)), Paint()..color = knit.shadow)
      ..drawRRect(strip, Paint()..color = knit.button)
      ..save()
      ..clipRRect(strip);
    // Rows of knit stitches.
    final wool = Path();
    for (var y = -4.0; y < size.height; y += 8) {
      for (var x = 0.0; x < size.width; x += 10) {
        wool
          ..moveTo(x + 1, y)
          ..lineTo(x + 5, y + 7)
          ..lineTo(x + 9, y);
      }
    }
    canvas
      ..drawPath(wool, _line(knit.buttonDeep.withValues(alpha: 0.45), 2.5))
      ..restore()
      ..drawRRect(
        strip,
        focused ? _line(knit.glow, 4) : _line(knit.outline, 2),
      );

    // The slit to sew shut, with a hole for each stitch.
    final end = size.width - margin;
    canvas.drawLine(
      Offset(margin, middle),
      Offset(end, middle),
      _line(knit.buttonDeep, 3),
    );
    final eye = margin + SewToSeal.travel(size.width) * sewn.value;
    final crosses = max(1, ((end - margin) / _cross).floor());
    final width = (end - margin) / crosses;
    final hole = Paint()..color = knit.buttonDeep;
    final thread = _line(knit.thread, 3);
    for (var i = 0; i <= crosses; i++) {
      final x = margin + width * i;
      canvas
        ..drawCircle(Offset(x, middle - _reach), 2, hole)
        ..drawCircle(Offset(x, middle + _reach), 2, hole);
    }

    // At the end the needle comes off and the last stitches are in place.
    final done = sewn.value == 1;
    final threadEnd = done ? end : eye;
    var last = Offset(margin, middle + _reach);
    for (var i = 0; i < crosses; i++) {
      final from = margin + width * i;
      final to = from + width;
      if (to > threadEnd + 0.1) break;
      canvas
        ..drawLine(
          Offset(from, middle - _reach),
          Offset(to, middle + _reach),
          thread,
        )
        ..drawLine(
          Offset(from, middle + _reach),
          Offset(to, middle - _reach),
          thread,
        );
      last = Offset(to, middle + _reach);
    }
    if (done) return;

    final needle = Path()
      ..moveTo(eye + 5, middle - 5)
      ..lineTo(eye + needleLength * 0.7, middle - 4.5)
      ..quadraticBezierTo(
        eye + needleLength * 0.9,
        middle - 3.5,
        eye + needleLength,
        middle,
      )
      ..quadraticBezierTo(
        eye + needleLength * 0.9,
        middle + 3.5,
        eye + needleLength * 0.7,
        middle + 4.5,
      )
      ..lineTo(eye + 5, middle + 5)
      ..quadraticBezierTo(eye - 2, middle, eye + 5, middle - 5)
      ..close();
    canvas
      ..drawPath(needle, Paint()..color = knit.envelopeCalm)
      ..drawPath(needle, _line(knit.outline, 1.8))
      ..drawLine(
        Offset(eye + 7, middle),
        Offset(eye + 16, middle),
        _line(knit.outline, 2.5),
      )
      ..drawPath(
        Path()
          ..moveTo(last.dx, last.dy)
          ..quadraticBezierTo(eye - 6, middle - 12, eye + 9, middle),
        thread,
      );
  }

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  bool shouldRepaint(_StripPainter old) =>
      old.knit != knit || old.focused != focused;
}
