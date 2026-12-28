import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calendar.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/date_patch.dart';
import '../../../core/ui/form_widgets.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/tape_measure.dart';
import '../../../l10n/app_localizations.dart';
import '../application/message_draft.dart';
import 'countdown.dart';
import 'delivery_format.dart';
import 'exact_date_dialog.dart';
import 'opening_date.dart';

/// Chooses when a letter or capsule opens, starting from [initial]: a tape
/// measure to pull, shortcuts, single days, times of day, or an exact date and time.
/// Pops with the device-local time once Done, or with nothing.
class OpeningDateScreen extends ConsumerStatefulWidget {
  const OpeningDateScreen(this.initial, {super.key});

  final DateTime? initial;

  @override
  ConsumerState<OpeningDateScreen> createState() => _OpeningDateScreenState();
}

class _OpeningDateScreenState extends ConsumerState<OpeningDateScreen> {
  /// When the screen opened, so the tape doesn't shift under the finger. Done
  /// checks against the clock again.
  late final DateTime _now = ref.read(clockProvider)();
  late final DateTime _today = addDays(_now, 0);
  late final DateTime _firstDay = firstOpeningDay(_now);

  /// The furthest date that can be picked.
  late final DateTime _lastDay = DateTime(_now.year + 100);

  late DateTime? _at = widget.initial;

  /// The time the user chose, kept while the date changes even if a date in
  /// between can't have it.
  late TimeOfDay? _time = switch (widget.initial) {
    null => null,
    final at => TimeOfDay.fromDateTime(at),
  };
  bool _showErrors = false;

  void _setDate(DateTime date) =>
      setState(() => _at = openingAt(date, _time, _now));

  void _setTime(TimeOfDay time) => setState(() {
    _time = time;
    if (_at case final at?) _at = atTime(at, time);
  });

  /// Moves the date by a day, or from today if none is chosen.
  VoidCallback? _moveDay(int days) {
    final date = addDays(_at ?? _today, days);
    if (date.isAfter(_lastDay)) return null;
    if (date.isBefore(_firstDay)) {
      return days < 0 ? null : () => _setDate(_firstDay);
    }
    return () => _setDate(date);
  }

  Future<void> _pickExact() async {
    final at = await showDialog<DateTime>(
      context: context,
      builder: (_) => ExactDateDialog(
        date: _at,
        time: _shownTime ?? morning,
        firstDate: _today,
        lastDate: _lastDay,
      ),
    );
    if (at == null || !mounted) return;
    setState(() {
      _at = at;
      _time = TimeOfDay.fromDateTime(at);
    });
  }

  void _done() {
    if (validateDeliverAt(_at, ref.read(clockProvider)()) == null) {
      Navigator.pop(context, _at);
    } else {
      setState(() => _showErrors = true);
    }
  }

  TimeOfDay? get _shownTime => switch (_at) {
    null => _time,
    final at => TimeOfDay.fromDateTime(at),
  };

  /// "in 1 year", counted in whole days except for today.
  String? _fromNow(AppLocalizations l10n) {
    final at = _at;
    if (at == null || !at.isAfter(_now)) return null;
    final countdown = DateUtils.isSameDay(at, _now)
        ? countdownBetween(_now, at)
        : countdownBetween(utcDate(_now), utcDate(at));
    return l10n.sealedCountdown(formatCountdown(l10n, countdown));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final at = _at;
    final problem = _showErrors
        ? validateDeliverAt(at, ref.read(clockProvider)())
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.openingDateTitle)),
      body: Woven(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                // Not lazy: a tape still running keeps its date off screen.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: DatePatch(date: at, size: 112)),
                      const SizedBox(height: 16),
                      _Padded(
                        Semantics(
                          liveRegion: true,
                          child: Column(
                            children: [
                              Text(
                                at == null
                                    ? l10n.composePickDateTime
                                    : formatDelivery(context, at),
                                style: theme.textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                              // Kept while empty, so the tape doesn't jump.
                              Text(
                                _fromNow(l10n) ?? '',
                                style: Knit.of(context).letter.copyWith(
                                  color: theme.colorScheme.tertiary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TapeMeasure(
                        today: _today,
                        firstDate: _firstDay,
                        date: at,
                        onChanged: _setDate,
                        label: l10n.openingDateTape,
                        todayLabel: l10n.openingDateToday,
                        yearsLabel: l10n.countdownYears,
                        describe: (date) => date == null
                            ? l10n.composePickDateTime
                            : material.formatFullDate(date),
                      ),
                      const SizedBox(height: 8),
                      _Padded(
                        Text(
                          l10n.openingDateTapeHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _Choices([
                        for (final (label, months) in [
                          (l10n.countdownMonths(1), 1),
                          (l10n.countdownMonths(6), 6),
                          (l10n.countdownYears(1), 12),
                          (l10n.countdownYears(5), 60),
                        ])
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(64, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerLowest,
                              side: BorderSide(
                                color: theme.colorScheme.outline,
                                width: 1.5,
                              ),
                            ),
                            onPressed: () =>
                                _setDate(addMonths(_today, months)),
                            child: Text(label),
                          ),
                      ]),
                      const SizedBox(height: 4),
                      _Choices([
                        TextButton(
                          onPressed: _moveDay(-1),
                          child: Text(l10n.openingDateDayBefore),
                        ),
                        TextButton(
                          onPressed: _moveDay(1),
                          child: Text(l10n.openingDateDayAfter),
                        ),
                        TextButton(
                          onPressed: _pickExact,
                          child: Text(l10n.openingDateExact),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      _Choices([
                        for (final (label, time) in [
                          (l10n.openingDateMorning, morning),
                          (l10n.openingDateAfternoon, afternoon),
                          (l10n.openingDateEvening, evening),
                        ])
                          _TimeOfDayButton(
                            label: label,
                            time: time,
                            selected: _shownTime == time,
                            onPressed:
                                at != null &&
                                    DateUtils.isSameDay(at, _now) &&
                                    !atTime(at, time).isAfter(_now)
                                ? null
                                : () => _setTime(time),
                          ),
                      ]),
                    ],
                  ),
                ),
              ),
              _Padded(
                FormErrorText(
                  problem == null ? null : validationText(l10n, problem),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _done,
                    child: Text(l10n.openingDateDone),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}

/// Buttons in a centered row, or more when they don't fit.
class _Choices extends StatelessWidget {
  const _Choices(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _Padded(
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: children,
    ),
  );
}

/// A stitched patch for a time of day, sage once [selected].
class _TimeOfDayButton extends StatelessWidget {
  const _TimeOfDayButton({
    required this.label,
    required this.time,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final TimeOfDay time;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(92, 64),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            backgroundColor: selected
                ? scheme.secondaryContainer
                : scheme.surfaceContainerLowest,
            foregroundColor: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurface,
            side: BorderSide(
              color: onPressed == null ? scheme.outlineVariant : scheme.outline,
              width: 2,
            ),
            shape: StitchedBorder(
              radius: 18,
              stitch: scheme.outlineVariant,
              inset: 6,
            ),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              Builder(
                builder: (context) => Text(
                  MaterialLocalizations.of(context).formatTimeOfDay(
                    time,
                    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                      context,
                    ),
                  ),
                  // In the button's color, which says if it is selected or off.
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: DefaultTextStyle.of(context).style.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
