import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/calendar.dart';

void main() {
  test('months end on the last day of a shorter month', () {
    expect(addMonths(DateTime(2030, 1, 31), 1), DateTime(2030, 2, 28));
    expect(addMonths(DateTime(2027, 8, 31), 6), DateTime(2028, 2, 29));
    expect(addMonths(DateTime(2028, 2, 29), 12), DateTime(2029, 2, 28));
    expect(addMonths(DateTime(2028, 2, 29), 48), DateTime(2032, 2, 29));
    expect(addMonths(DateTime(2030, 12, 5, 9), 1), DateTime(2031, 1, 5, 9));
  });

  test('days cross month ends and 29 February', () {
    expect(addDays(DateTime(2028, 2, 28, 15), 1), DateTime(2028, 2, 29));
    expect(addDays(DateTime(2028, 2, 28), 2), DateTime(2028, 3, 1));
    expect(addDays(DateTime(2030), -1), DateTime(2029, 12, 31));
  });

  test('days are counted by date, whatever the time or clock changes', () {
    expect(
      daysBetween(DateTime(2030, 1, 1, 23), DateTime(2030, 1, 2, 1)),
      1,
    );
    expect(daysBetween(DateTime(2030), DateTime(2031)), 365);
    for (var days = 0; days < 400; days++) {
      final from = DateTime(2030, 1, 1, 12);
      expect(daysBetween(from, addDays(from, days)), days);
    }
  });
}
