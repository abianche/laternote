import '../data/available_message.dart';
import '../data/inbox_grouping_repository.dart';
import 'capsule_bundles.dart';

/// What a group of opened letters is named after.
sealed class InboxGroupLabel {
  const InboxGroupLabel();
}

final class YearGroupLabel extends InboxGroupLabel {
  const YearGroupLabel(this.year);
  final int year;
}

final class PlaceGroupLabel extends InboxGroupLabel {
  const PlaceGroupLabel(this.place);

  /// As written in the group's newest letter.
  final String place;
}

/// Letters written without a place.
final class NoPlaceGroupLabel extends InboxGroupLabel {
  const NoPlaceGroupLabel();
}

/// A letter, or a capsule's letters together.
typedef InboxRow = ListEntry<InboxItem>;

extension InboxRowId on InboxRow {
  /// The letter's ID, or the capsule's.
  String get id => switch (this) {
    LetterEntry(:final letter) => letter.id,
    CapsuleEntry(:final capsule) => capsule.id,
  };
}

/// Opened letters that share a year or a place, newest first.
class InboxGroup {
  const InboxGroup({
    required this.key,
    required this.label,
    required this.rows,
  });

  /// Unique across groupings.
  final String key;
  final InboxGroupLabel label;
  final List<InboxRow> rows;

  /// How many letters [rows] hold, counting each one in a capsule.
  int get letterCount => rows.fold(
    0,
    (count, row) =>
        count +
        switch (row) {
          LetterEntry() => 1,
          CapsuleEntry(:final letters) => letters.length,
        },
  );
}

/// Groups [opened] letters by [grouping], in device-local time: years newest
/// first, places by their newest letter with "no place" last. A capsule is
/// one row, where its newest letter goes, even if its letters span years.
List<InboxGroup> groupOpened(
  Iterable<InboxItem> opened,
  InboxGrouping grouping,
) => switch (grouping) {
  InboxGrouping.yearWritten => _byYear(opened, 'written', (m) => m.createdAt),
  InboxGrouping.yearOpened => _byYear(opened, 'opened', (m) => m.openedAt!),
  InboxGrouping.place => _byPlace(opened),
};

/// [opened] as rows, newest first by [date].
List<InboxRow> _rows(
  Iterable<InboxItem> opened,
  DateTime Function(InboxItem) date,
) => bundleCapsules(
  opened.toList()..sort((a, b) => date(b).compareTo(date(a))),
  (m) => m.capsule,
);

/// The letter that places [row] in the groups: a capsule's newest.
InboxItem _lead(InboxRow row) => switch (row) {
  LetterEntry(:final letter) => letter,
  CapsuleEntry(:final letters) => letters.first,
};

List<InboxGroup> _byYear(
  Iterable<InboxItem> opened,
  String prefix,
  DateTime Function(InboxItem) date,
) {
  final years = <int, List<InboxRow>>{};
  for (final row in _rows(opened, date)) {
    (years[date(_lead(row)).year] ??= []).add(row);
  }
  return [
    for (final MapEntry(key: year, value: rows) in years.entries)
      InboxGroup(
        key: '$prefix:$year',
        label: YearGroupLabel(year),
        rows: rows,
      ),
  ];
}

/// The key of the place group letter [m] goes in; places match ignoring case
/// and outer spaces, and `place:` holds letters with no place.
String _placeKey(InboxItem m) => 'place:${m.place?.trim().toLowerCase() ?? ''}';

List<InboxGroup> _byPlace(Iterable<InboxItem> opened) {
  final places = <String, List<InboxRow>>{};
  final none = <InboxRow>[];
  for (final row in _rows(opened, (m) => m.scheduledFor)) {
    switch (_placeKey(_lead(row))) {
      case 'place:':
        none.add(row);
      case final key:
        (places[key] ??= []).add(row);
    }
  }
  return [
    for (final MapEntry(key: key, value: rows) in places.entries)
      InboxGroup(
        key: key,
        label: PlaceGroupLabel(_lead(rows.first).place!.trim()),
        rows: rows,
      ),
    if (none.isNotEmpty)
      InboxGroup(
        key: 'place:',
        label: const NoPlaceGroupLabel(),
        rows: none,
      ),
  ];
}
