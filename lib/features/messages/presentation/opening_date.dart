import 'package:material_ui/material_ui.dart';

import '../../../core/calendar.dart';

const morning = TimeOfDay(hour: 9, minute: 0);
const afternoon = TimeOfDay(hour: 15, minute: 0);
const evening = TimeOfDay(hour: 21, minute: 0);

DateTime atTime(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);

/// The first day with a time of day still ahead of [now]: today, or tomorrow
/// from the evening on.
DateTime firstOpeningDay(DateTime now) =>
    atTime(now, evening).isAfter(now) ? addDays(now, 0) : addDays(now, 1);

/// When something opens on [date]: at [time], or in the morning if none is
/// chosen yet. If that has already passed, at the next time of day still
/// ahead.
DateTime openingAt(DateTime date, TimeOfDay? time, DateTime now) {
  final at = atTime(date, time ?? morning);
  if (at.isAfter(now)) return at;
  return [morning, afternoon, evening]
      .map((time) => atTime(date, time))
      .firstWhere((at) => at.isAfter(now), orElse: () => at);
}
