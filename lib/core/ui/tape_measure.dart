import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../calendar.dart';
import 'button_seal.dart';
import 'knit.dart';
import 'stitches.dart';

/// A tape measure pulled sideways under a fixed needle to choose a date, up
/// to 10 years after [today]. Each big mark is a whole month from [today],
/// and passing one vibrates lightly.
///
/// To screen readers it is a slider that goes from mark to mark.
class TapeMeasure extends StatefulWidget {
  const TapeMeasure({
    super.key,
    required this.today,
    required this.firstDate,
    required this.date,
    required this.onChanged,
    required this.label,
    required this.todayLabel,
    required this.yearsLabel,
    required this.describe,
  });

  /// Where the tape starts.
  final DateTime today;

  /// The earliest date it gives: [today] or later.
  final DateTime firstDate;

  /// The date under the needle. Until one is chosen the tape rests at
  /// [today]; one it doesn't reach leaves it at its end.
  final DateTime? date;

  /// Called with each day, without a time, as it passes under the needle.
  final ValueChanged<DateTime> onChanged;

  /// What it is for, to screen readers.
  final String label;
  final String todayLabel;
  final String Function(int years) yearsLabel;

  /// A date, or none chosen yet, to screen readers.
  final String Function(DateTime? date) describe;

  static const years = 10;

  /// How far the tape is pulled for one day.
  static const dayWidth = 1.0;

  @override
  State<TapeMeasure> createState() => _TapeMeasureState();
}

class _TapeMeasureState extends State<TapeMeasure>
    with SingleTickerProviderStateMixin {
  /// Days from today to each month's mark.
  late final List<int> _marks = [
    for (var month = 0; month <= TapeMeasure.years * 12; month++)
      daysBetween(widget.today, addMonths(utcDate(widget.today), month)),
  ];

  /// The day under the needle, counted from today, with fractions while the
  /// tape moves.
  late final AnimationController _position;

  /// The last whole day under the needle.
  late int _day;

  /// Whether the tape is moved by the user's hand, rather than following a
  /// date chosen elsewhere.
  bool _pulled = false;

  int get _first => daysBetween(widget.today, widget.firstDate);

  /// [TapeMeasure.date] counted from today, also when the tape is shorter.
  int get _chosen => switch (widget.date) {
    null => 0,
    final date => daysBetween(widget.today, date),
  };

  @override
  void initState() {
    super.initState();
    _day = _chosen.clamp(0, _marks.last);
    _position = AnimationController.unbounded(
      vsync: this,
      value: _day.toDouble(),
    )..addListener(_onMoved);
  }

  @override
  void didUpdateWidget(TapeMeasure old) {
    super.didUpdateWidget(old);
    final day = _chosen.clamp(0, _marks.last);
    if (day == _day) return;
    _pulled = false;
    _day = day;
    _slideTo(day, const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _slideTo(int day, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = day.toDouble();
    } else {
      unawaited(
        _position.animateTo(
          day.toDouble(),
          duration: duration,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _onMoved() {
    if (!_pulled) return;
    var day = _position.value.round();
    // Barely moved, or pulled the wrong way: still nothing chosen.
    if (widget.date == null && day == 0) return;
    day = day.clamp(_first, _marks.last);
    final from = _day;
    if (day == from) return;
    _day = day;
    if (_marks.any(
      (mark) =>
          mark != from && mark >= min(from, day) && mark <= max(from, day),
    )) {
      unawaited(HapticFeedback.lightImpact());
    }
    widget.onChanged(addDays(widget.today, day));
  }

  double _onTape(double position) => position.clamp(
    widget.date == null ? 0 : _first.toDouble(),
    _marks.last.toDouble(),
  );

  void _pull(DragUpdateDetails details) {
    _position.value = _onTape(
      _position.value - details.delta.dx / TapeMeasure.dayWidth,
    );
  }

  /// Lets the tape run on after a quick pull, and stop on a whole day.
  void _release(DragEndDetails details) {
    final speed = -details.velocity.pixelsPerSecond.dx / TapeMeasure.dayWidth;
    final target = _onTape(_position.value + speed * 0.4).round();
    final distance = (target - _position.value).abs();
    // The curve starts three times faster than its average, so the tape
    // leaves the finger at the finger's speed.
    final seconds = speed == 0 ? 0.15 : (3 * distance / speed.abs());
    _slideTo(
      target,
      Duration(milliseconds: (seconds.clamp(0.15, 1.5) * 1000).round()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final later = _marks.where((m) => m > _chosen && m >= _first).firstOrNull;
    final earlier = _marks.where((m) => m < _chosen && m >= _first).lastOrNull;
    DateTime dateAt(int day) => addDays(widget.today, day);
    final painter = _TapePainter(
      position: _position,
      marks: _marks,
      knit: knit,
      textScaler: MediaQuery.textScalerOf(context),
      todayLabel: widget.todayLabel,
      yearsLabel: widget.yearsLabel,
    );
    return Semantics(
      container: true,
      slider: true,
      label: widget.label,
      value: widget.describe(widget.date),
      increasedValue: later == null ? null : widget.describe(dateAt(later)),
      decreasedValue: earlier == null ? null : widget.describe(dateAt(earlier)),
      onIncrease: later == null ? null : () => widget.onChanged(dateAt(later)),
      onDecrease: earlier == null
          ? null
          : () => widget.onChanged(dateAt(earlier)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        // A touch stops a tape still running.
        onHorizontalDragDown: (_) => _position.stop(),
        onHorizontalDragCancel: () => _slideTo(_day, Duration.zero),
        onHorizontalDragStart: (_) => _pulled = true,
        onHorizontalDragUpdate: _pull,
        onHorizontalDragEnd: _release,
        child: ClipRect(
          child: CustomPaint(
            size: Size(double.infinity, painter.height),
            painter: painter,
          ),
        ),
      ),
    );
  }
}

class _TapePainter extends CustomPainter {
  _TapePainter({
    required this.position,
    required this.marks,
    required this.knit,
    required this.textScaler,
    required this.todayLabel,
    required this.yearsLabel,
  }) : super(repaint: position);

  final Animation<double> position;
  final List<int> marks;
  final Knit knit;
  final TextScaler textScaler;
  final String todayLabel;
  final String Function(int years) yearsLabel;

  static const _buttonRadius = 14.0;

  /// The tape's upper edge, below the needle's button.
  static const _top = 2 * _buttonRadius + 8;
  static const _markLength = 22.0;

  /// The needle's thread and the shadow, below the tape.
  static const _below = 14.0;

  TextStyle get _monthStyle =>
      fredoka(600, size: 13, height: 1.2).copyWith(color: knit.outline);
  TextStyle get _yearStyle =>
      fredoka(700, size: 21, height: 1.2).copyWith(color: knit.buttonDeep);

  double get _monthsTop => _top + _markLength + 4;
  double get _yearsTop => _monthsTop + textScaler.scale(13) * 1.2;
  double get _bottom => _yearsTop + textScaler.scale(21) * 1.2 + 14;
  double get height => _bottom + _below;

  TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final needle = size.width / 2;
    double x(num day) => needle + (day - position.value) * TapeMeasure.dayWidth;

    final tape = Rect.fromLTRB(
      max(x(0) - 18, -8),
      _top,
      min(x(marks.last) + size.width / 2 + 8, size.width + 8),
      _bottom,
    );
    canvas
      ..drawRect(tape.translate(0, 4), Paint()..color = knit.shadow)
      ..drawRect(tape, Paint()..color = knit.patch)
      ..drawRect(
        tape,
        Paint()
          ..color = knit.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    drawStitches(
      canvas,
      Path()
        ..moveTo(tape.left + 6, _bottom - 7)
        ..lineTo(tape.right, _bottom - 7),
      stitchPaint(knit.outline.withValues(alpha: 0.5)),
    );

    final big = Paint()
      ..color = knit.outline
      ..strokeWidth = 2;
    final small = Paint()
      ..color = knit.outline.withValues(alpha: 0.6)
      ..strokeWidth = 1;

    // Large text names fewer months rather than running together.
    final widest = _text('11', _monthStyle);
    final every = [1, 2, 3, 6].firstWhere(
      (months) => months * 28 * TapeMeasure.dayWidth >= widest.width + 6,
      orElse: () => 6,
    );
    widest.dispose();

    for (final (month, day) in marks.indexed) {
      final at = x(day);
      if (month + 1 < marks.length) {
        final quarter = (marks[month + 1] - day) / 4;
        for (var i = 1; i < 4; i++) {
          final tick = x(day + quarter * i);
          if (tick < 0 || tick > size.width) continue;
          canvas.drawLine(Offset(tick, _top), Offset(tick, _top + 9), small);
        }
      }
      // A year's name runs to the right of its mark.
      if (at < -size.width || at > size.width + 20) continue;
      canvas.drawLine(Offset(at, _top), Offset(at, _top + _markLength), big);
      if (month % 12 == 0) {
        final label = _text(
          month == 0 ? todayLabel : yearsLabel(month ~/ 12),
          _yearStyle,
        );
        label
          ..paint(canvas, Offset(at + 7, _yearsTop))
          ..dispose();
      } else if (month % 12 % every == 0) {
        final label = _text('${month % 12}', _monthStyle);
        label
          ..paint(canvas, Offset(at - label.width / 2, _monthsTop))
          ..dispose();
      }
    }

    canvas.drawLine(
      Offset(needle, _buttonRadius),
      Offset(needle, height - 2),
      Paint()
        ..color = knit.buttonDeep
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    paintButtonSeal(
      canvas,
      Offset(needle, _buttonRadius + 2),
      _buttonRadius,
      knit,
    );
  }

  @override
  bool shouldRepaint(_TapePainter old) =>
      old.knit != knit ||
      old.textScaler != textScaler ||
      old.todayLabel != todayLabel ||
      old.marks != marks;
}
