import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'fade_out_bottom.dart';
import 'knit.dart';
import 'stitches.dart';

/// Something with a fabric label sewn to its side, such as a card or a letter
/// on a thread: a tab sticks out at its edge, and tapping it pulls the label
/// out below, with an optional [drawing], [details] and [actions] on it.
///
/// To screen readers the tab is a button that says whether it is expanded.
/// The label shows nothing, also to them, until it is pulled out.
class SewnLabel extends StatefulWidget {
  const SewnLabel({
    super.key,
    required this.open,
    required this.onToggle,
    required this.name,
    this.drawing,
    required this.details,
    required this.actions,
    required this.child,
  });

  final bool open;
  final VoidCallback onToggle;

  /// What the tab is for, and of which letter.
  final String name;

  /// Shown at the top of the label. Decorative.
  final Widget? drawing;

  /// What is written on the label, each with its value.
  final List<(String, String)> details;

  /// Usually [SewnLabelAction]s; may be empty.
  final List<Widget> actions;

  /// What it is sewn to, with no margin and [tabRoom] left free at its end.
  final Widget child;

  static const tabSize = 48.0;

  /// The room around it all.
  static const margin = EdgeInsets.fromLTRB(16, 7, 8, 7);

  /// How far the tab sticks out of [child].
  static const _overhang = 16.0;

  /// How much of the end of [child] the tab covers.
  static const tabRoom = tabSize - _overhang;

  @override
  State<SewnLabel> createState() => _SewnLabelState();
}

class _SewnLabelState extends State<SewnLabel>
    with SingleTickerProviderStateMixin {
  late final _pulled = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.open ? 1 : 0,
  )..addStatusListener(_onStatus);
  late final _curve = CurvedAnimation(
    parent: _pulled,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void didUpdateWidget(SewnLabel old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulled.value = widget.open ? 1 : 0;
    } else {
      unawaited(
        widget.open ? _pulled.forward() : _pulled.reverse(),
      );
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _pulled.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    // Once laid out at its full size, it may reach below the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open) return;
      final box = context.findRenderObject()! as RenderBox;
      box.showOnScreen(
        // Clear of the fade at the end of home's lists.
        rect:
            Offset.zero &
            Size(box.size.width, box.size.height + FadeOutBottom.height),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: SewnLabel.margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: SewnLabel._overhang),
                child: widget.child,
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                child: Center(
                  child: Semantics(
                    container: true,
                    button: true,
                    expanded: widget.open,
                    child: Tooltip(
                      message: widget.name,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: widget.onToggle,
                          borderRadius: _TabPainter.radius,
                          child: CustomPaint(
                            size: const Size.square(SewnLabel.tabSize),
                            painter: _TabPainter(_curve, knit, ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _curve,
            builder: (context, label) => _pulled.isDismissed
                ? const SizedBox.shrink()
                : ClipRect(
                    // Its lower end comes out first.
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: _curve.value,
                      child: label,
                    ),
                  ),
            child: IgnorePointer(
              ignoring: !widget.open,
              child: ExcludeSemantics(
                excluding: !widget.open,
                child: _Label(widget.drawing, widget.details, widget.actions),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Something to do from a [SewnLabel]; off without [onPressed].
class SewnLabelAction extends StatelessWidget {
  const SewnLabelAction({
    super.key,
    required this.icon,
    required this.text,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: colors.onSurface,
        iconColor: colors.primary,
        minimumSize: const Size.square(48),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(text),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.drawing, this.details, this.actions);

  final Widget? drawing;
  final List<(String, String)> details;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20 + SewnLabel._overhang),
      child: CustomPaint(
        painter: _LabelPainter(knit),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            12,
            16,
            8 + _LabelPainter.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (drawing case final drawing?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: drawing,
                ),
              for (final (name, value) in details)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: MergeSemantics(
                    // A value that doesn't fit beside its name goes below it.
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(value, style: theme.textTheme.titleSmall),
                      ],
                    ),
                  ),
                ),
              if (actions.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: CustomPaint(
                    size: const Size(double.infinity, 2),
                    painter: _SeamPainter(knit.stitch),
                  ),
                ),
                Wrap(alignment: WrapAlignment.spaceEvenly, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The tab: a folded piece of the label, sewn on along its left side, with
/// an arrow that turns as the label comes out.
class _TabPainter extends CustomPainter {
  _TabPainter(this.pulled, this.knit, this.ink) : super(repaint: pulled);

  final Animation<double> pulled;
  final Knit knit;

  /// The arrow's color while the tab is plain fabric.
  final Color ink;

  static const radius = BorderRadius.horizontal(
    left: Radius.circular(3),
    right: Radius.circular(8),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = pulled.value;
    final shape = radius.toRRect((Offset.zero & size).deflate(1));
    canvas
      ..drawRRect(shape.shift(const Offset(0, 3)), Paint()..color = knit.shadow)
      ..drawRRect(
        shape,
        Paint()..color = Color.lerp(knit.fabric, knit.patch, t)!,
      )
      ..drawRRect(shape, _outline(knit));
    drawStitches(
      canvas,
      Path()
        ..moveTo(9, 8)
        ..lineTo(9, size.height - 7),
      stitchPaint(knit.stitch),
    );
    final center = Offset(size.width / 2 + 4, size.height / 2);
    final tip = 4 - 8 * t;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - 7, center.dy - tip)
        ..lineTo(center.dx, center.dy + tip)
        ..lineTo(center.dx + 7, center.dy - tip),
      Paint()
        ..color = Color.lerp(ink, knit.outline, t)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.pulled != pulled || old.knit != knit || old.ink != ink;
}

/// The label's fabric.
class _LabelPainter extends CustomPainter {
  const _LabelPainter(this.knit);

  final Knit knit;

  static const shadow = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    const corner = Radius.circular(8);
    final right = size.width - 1;
    final bottom = size.height - shadow - 1;
    final shape = Path()
      ..moveTo(1, 0)
      ..lineTo(1, bottom - 8)
      ..arcToPoint(Offset(9, bottom), radius: corner, clockwise: false)
      ..lineTo(right - 8, bottom)
      ..arcToPoint(Offset(right, bottom - 8), radius: corner, clockwise: false)
      ..lineTo(right, 0)
      ..close();
    canvas
      ..drawPath(
        shape.shift(const Offset(0, shadow)),
        Paint()..color = knit.shadow,
      )
      ..drawPath(shape, Paint()..color = knit.fabric)
      ..drawPath(shape, _outline(knit));
  }

  @override
  bool shouldRepaint(_LabelPainter old) => old.knit != knit;
}

Paint _outline(Knit knit) => Paint()
  ..color = knit.outline
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.5;

class _SeamPainter extends CustomPainter {
  const _SeamPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => drawStitches(
    canvas,
    Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2),
    stitchPaint(color),
  );

  @override
  bool shouldRepaint(_SeamPainter old) => old.color != color;
}
