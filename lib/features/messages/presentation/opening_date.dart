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

/// The time typed as [text], such as "9:30" or "21.05": on a 24-hour clock,
/// or in [period] on a 12-hour one. Null if it isn't one.
TimeOfDay? parseTime(String text, {DayPeriod? period}) {
  final match = RegExp(r'^(\d{1,2})[:.](\d{2})$').firstMatch(text.trim());
  if (match == null) return null;
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  if (minute > 59) return null;
  if (period == null) {
    return hour > 23 ? null : TimeOfDay(hour: hour, minute: minute);
  }
  if (hour < 1 || hour > 12) return null;
  return TimeOfDay(
    hour: hour % 12 + (period == DayPeriod.pm ? 12 : 0),
    minute: minute,
  );
}
