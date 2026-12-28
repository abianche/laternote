import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/presentation/opening_date.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2030);
  final noon = DateTime(2030, 1, 1, 12);

  test('a new date opens in the morning', () {
    expect(
      openingAt(DateTime(2030, 1, 2), null, noon),
      DateTime(2030, 1, 2, 9),
    );
  });

  test('today opens at the next time of day still ahead', () {
    expect(openingAt(today, null, noon), DateTime(2030, 1, 1, 15));
    expect(
      openingAt(today, null, DateTime(2030, 1, 1, 15)),
      DateTime(2030, 1, 1, 21),
    );
  });

  test('a chosen time is kept unless it has passed', () {
    const late = TimeOfDay(hour: 23, minute: 5);
    const early = TimeOfDay(hour: 7, minute: 5);
    expect(openingAt(today, late, noon), DateTime(2030, 1, 1, 23, 5));
    expect(openingAt(today, early, noon), DateTime(2030, 1, 1, 15));
    expect(
      openingAt(DateTime(2030, 1, 2), early, noon),
      DateTime(2030, 1, 2, 7, 5),
    );
  });

  test('from the evening on the first day is tomorrow', () {
    expect(
      firstOpeningDay(DateTime(2030, 1, 31, 20, 59)),
      DateTime(2030, 1, 31),
    );
    expect(firstOpeningDay(DateTime(2030, 1, 31, 21)), DateTime(2030, 2, 1));
  });

  test('times are read on both clocks', () {
    expect(parseTime('21:05'), const TimeOfDay(hour: 21, minute: 5));
    expect(parseTime(' 9.30 '), const TimeOfDay(hour: 9, minute: 30));
    expect(
      parseTime('12:00', period: DayPeriod.am),
      const TimeOfDay(hour: 0, minute: 0),
    );
    expect(
      parseTime('12:15', period: DayPeriod.pm),
      const TimeOfDay(hour: 12, minute: 15),
    );
    expect(
      parseTime('9:00', period: DayPeriod.pm),
      const TimeOfDay(hour: 21, minute: 0),
    );
    for (final text in ['', '9', '24:00', '10:60', '9:5', 'nine']) {
      expect(parseTime(text), isNull, reason: text);
    }
    expect(parseTime('0:30', period: DayPeriod.am), isNull);
    expect(parseTime('13:00', period: DayPeriod.pm), isNull);
  });
}
