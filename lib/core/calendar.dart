/// [date] moved by whole [months]: the same day of the month, or its last
/// day in a shorter one. The time is kept.
DateTime addMonths(DateTime date, int months) {
  final month = date.month - 1 + months;
  final year = date.year + month ~/ 12;
  final lastDay = DateTime(year, month % 12 + 2, 0).day;
  return date.copyWith(
    year: year,
    month: month % 12 + 1,
    day: date.day > lastDay ? lastDay : date.day,
  );
}

/// The date [days] after [date], without its time.
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Calendar days from [from] to [to], whatever their times. Counted in UTC,
/// where every day has 24 hours.
int daysBetween(DateTime from, DateTime to) =>
    utcDate(to).difference(utcDate(from)).inDays;

/// [date]'s day as a UTC midnight, to compare days across clock changes.
DateTime utcDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);
