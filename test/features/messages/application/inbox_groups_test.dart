import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/application/inbox_groups.dart';
import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';

InboxItem item(
  String id, {
  DateTime? written,
  DateTime? opened,
  DateTime? arrived,
  String? place,
}) => InboxItem(
  id: id,
  createdAt: written ?? DateTime(2024, 6, 1),
  scheduledFor: arrived ?? opened ?? DateTime(2025, 6, 1),
  openedAt: opened ?? DateTime(2025, 6, 1),
  place: place,
);

List<String> ids(InboxGroup g) => [for (final m in g.items) m.id];

void main() {
  group('by year written', () {
    test('years newest first, letters newest first in each', () {
      final groups = groupOpened([
        item('a', written: DateTime(2023, 3, 1)),
        item('b', written: DateTime(2024, 12, 31, 23, 59)),
        item('c', written: DateTime(2025, 1, 1)),
        item('d', written: DateTime(2024, 1, 1)),
      ], InboxGrouping.yearWritten);

      expect(
        [for (final g in groups) g.key],
        [
          'written:2025',
          'written:2024',
          'written:2023',
        ],
      );
      expect(ids(groups[1]), ['b', 'd']);
      expect((groups[1].label as YearGroupLabel).year, 2024);
      expect(groups[1].months, isNull);
    });

    test('a letter goes in the year it was written in local time', () {
      // Late on New Year's Eve in UTC is already the new year east of it,
      // and still the old one west of it.
      final instant = DateTime.utc(2024, 12, 31, 23, 30);
      final local = instant.toLocal();

      final groups = groupOpened([
        item('a', written: local),
      ], InboxGrouping.yearWritten);

      expect(groups.single.key, 'written:${local.year}');
      expect(groups.single.year, local.year);
    });

    test('a year with many letters is split into months, newest first', () {
      final letters = [
        for (var i = 0; i <= monthSplitThreshold; i++)
          item(
            'l$i',
            // Spread over January to March, ending on a month boundary.
            written: DateTime(2024, 1 + i % 3, 1).add(Duration(hours: i)),
          ),
        item('edge', written: DateTime(2024, 3, 31, 23, 59)),
      ];

      final group = groupOpened(
        letters,
        InboxGrouping.yearWritten,
      ).single;

      final months = group.months!;
      expect(
        [for (final m in months) m.month],
        [
          DateTime(2024, 3),
          DateTime(2024, 2),
          DateTime(2024, 1),
        ],
      );
      expect(months.first.items.first.id, 'edge');
      expect(
        months.fold(0, (n, m) => n + m.items.length),
        group.items.length,
      );
    });

    test('a year at the threshold is not split', () {
      final group = groupOpened([
        for (var i = 0; i < monthSplitThreshold; i++)
          item('l$i', written: DateTime(2024, 1 + i % 12)),
      ], InboxGrouping.yearWritten).single;

      expect(group.months, isNull);
    });
  });

  test('by year opened uses the first open', () {
    final groups = groupOpened([
      item('a', written: DateTime(2020), opened: DateTime(2025, 1, 1)),
      item('b', written: DateTime(2024), opened: DateTime(2024, 12, 31, 23)),
    ], InboxGrouping.yearOpened);

    expect([for (final g in groups) g.key], ['opened:2025', 'opened:2024']);
    expect(ids(groups.first), ['a']);
  });

  group('by place', () {
    test('ignores case and spaces, and names a group as its newest letter '
        'writes it', () {
      final groups = groupOpened([
        item('old', place: 'rome', arrived: DateTime(2023)),
        item('new', place: 'Rome ', arrived: DateTime(2025)),
      ], InboxGrouping.place);

      expect(groups.single.key, 'place:rome');
      expect((groups.single.label as PlaceGroupLabel).place, 'Rome');
      expect(ids(groups.single), ['new', 'old']);
      expect(groups.single.year, 2025);
    });

    test('orders places by their newest letter, with no place last', () {
      final groups = groupOpened([
        item('none', arrived: DateTime(2026)),
        item('paris', place: 'Paris', arrived: DateTime(2023)),
        item('rome', place: 'Rome', arrived: DateTime(2025)),
      ], InboxGrouping.place);

      expect(
        [for (final g in groups) g.key],
        [
          'place:rome',
          'place:paris',
          'place:',
        ],
      );
      expect(groups.last.label, isA<NoPlaceGroupLabel>());
      expect(groups.last.year, 2026);
      expect(groups.last.months, isNull);
    });
  });

  test('groups from the current year on start expanded', () {
    final groups = groupOpened([
      item('a', written: DateTime(2025)),
      item('b', written: DateTime(2024)),
    ], InboxGrouping.yearWritten);

    expect([for (final g in groups) g.expandedByDefault(2025)], [true, false]);
  });

  test('nothing opened gives no groups', () {
    for (final grouping in InboxGrouping.values) {
      expect(groupOpened([], grouping), isEmpty);
    }
  });
}
