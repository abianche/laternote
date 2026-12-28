import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/growing_scarf.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final sealed = DateTime.utc(2030);
  final opens = DateTime.utc(2030, 1, 11);

  double knitted(DateTime now) =>
      ScarfWait(sealed: sealed, opens: opens, now: now).knitted;

  List<double> stripes(DateTime sealed, DateTime opens) =>
      ScarfWait(sealed: sealed, opens: opens, now: sealed).stripes;

  test('the knitted part is the share of the wait that has passed', () {
    expect(knitted(sealed), 0);
    expect(knitted(DateTime.utc(2030, 1, 6)), 0.5);
    final justBefore = knitted(opens.subtract(const Duration(minutes: 1)));
    expect(justBefore, lessThan(1));
    expect(justBefore, closeTo(1, 0.001));
    expect(knitted(opens), 1);
    expect(knitted(opens.add(const Duration(days: 1))), 1);
  });

  test('nothing is knitted while the clock is before the sealing date', () {
    expect(knitted(DateTime.utc(2029, 12)), 0);
    // Also with an opening date before the sealing one.
    final wait = ScarfWait(
      sealed: opens,
      opens: sealed,
      now: DateTime.utc(2029, 12),
    );
    expect(wait.knitted, 0);
    expect(wait.stripes, [1]);
  });

  test('a stripe is a month, or a year when the wait is over two years', () {
    final start = DateTime.utc(2030, 1, 15, 9);
    expect(stripes(start, DateTime.utc(2032, 1, 14, 9)), hasLength(24));
    expect(stripes(start, DateTime.utc(2032, 1, 15, 9)), hasLength(24));
    // Two whole years and the start of a third.
    final years = stripes(start, DateTime.utc(2032, 1, 16, 9));
    expect(years, hasLength(3));
    expect(years.first, closeTo(365 / 731, 1e-9));
    expect(years.last, 1);
  });

  test('stripes follow calendar months, also from the 31st', () {
    // 28 days to the end of February, then 31 and 30.
    final months = stripes(
      DateTime.utc(2030, 1, 31),
      DateTime.utc(2030, 4, 30),
    );
    expect(months, [
      closeTo(28 / 89, 1e-9),
      closeTo(59 / 89, 1e-9),
      1,
    ]);
    expect(stripes(sealed, opens), [1]);
  });

  test('a yarn never changes for an ID', () {
    // Written down, so a new hash or order of yarns fails here.
    expect(
      [
        for (final id in [
          '0b9d3c52-6f0e-4b43-9c1b-0d6a5a7f1e01',
          '5f2c8a1e-93d7-4e0a-8b65-1c4e9f7d2a02',
          'e7a1f4b8-2c6d-4f9e-a3b0-7d8c5e6f9b03',
        ])
          ScarfYarn.of(id),
      ],
      [ScarfYarn.mustard, ScarfYarn.sage, ScarfYarn.sage],
    );
    expect({
      for (var i = 0; i < 100; i++) ScarfYarn.of('letter-$i'),
    }, ScarfYarn.values.toSet());
  });

  for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    testWidgets('paints in $mode from start to end', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SizedBox(
              width: 208,
              child: ListView(
                children: [
                  for (final yarn in ScarfYarn.values)
                    for (final month in [1, 2, 7, 12, 13])
                      GrowingScarf(
                        yarn: yarn,
                        wait: ScarfWait(
                          sealed: DateTime(2030),
                          opens: DateTime(2031),
                          now: DateTime(2030, month),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
