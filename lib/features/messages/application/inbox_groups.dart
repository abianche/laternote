import '../data/available_message.dart';
import '../data/inbox_grouping_repository.dart';

/// A year with more opened letters than this is split into months.
const monthSplitThreshold = 20;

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

/// One month of a split year: [month] is its first day.
typedef InboxMonth = ({DateTime month, List<InboxItem> items});

/// Opened letters that share a year or a place, newest first.
class InboxGroup {
  const InboxGroup({
    required this.key,
    required this.label,
    required this.year,
    required this.items,
    this.months,
  });

  /// Stable across launches and unique across groupings; remembers whether
  /// the group is expanded.
  final String key;
  final InboxGroupLabel label;

  /// The group's year, or the year its newest letter arrived for a place.
  /// Groups from the current year on start expanded.
  final int year;
  final List<InboxItem> items;

  /// [items] by month, newest first; null unless the year is split.
  final List<InboxMonth>? months;

  bool expandedByDefault(int currentYear) => year >= currentYear;
}

/// Groups [opened] letters by [grouping], in device-local time: years newest
/// first, places by their newest letter with "no place" last.
List<InboxGroup> groupOpened(
  Iterable<InboxItem> opened,
  InboxGrouping grouping,
) => switch (grouping) {
  InboxGrouping.yearWritten => _byYear(opened, 'written', (m) => m.createdAt),
  InboxGrouping.yearOpened => _byYear(opened, 'opened', (m) => m.openedAt!),
  InboxGrouping.place => _byPlace(opened),
};

List<InboxGroup> _byYear(
  Iterable<InboxItem> opened,
  String prefix,
  DateTime Function(InboxItem) date,
) {
  final sorted = opened.toList()..sort((a, b) => date(b).compareTo(date(a)));
  final years = <int, List<InboxItem>>{};
  for (final m in sorted) {
    (years[date(m).year] ??= []).add(m);
  }
  return [
    for (final MapEntry(key: year, value: items) in years.entries)
      InboxGroup(
        key: '$prefix:$year',
        label: YearGroupLabel(year),
        year: year,
        items: items,
        months: items.length > monthSplitThreshold
            ? _byMonth(items, date)
            : null,
      ),
  ];
}

List<InboxMonth> _byMonth(
  List<InboxItem> items,
  DateTime Function(InboxItem) date,
) {
  final months = <int, List<InboxItem>>{};
  for (final m in items) {
    (months[date(m).month] ??= []).add(m);
  }
  final year = date(items.first).year;
  return [
    for (final MapEntry(key: month, value: items) in months.entries)
      (month: DateTime(year, month), items: items),
  ];
}

/// The key of the place group letter [m] goes in; places match ignoring case
/// and outer spaces, and `place:` holds letters with no place.
String placeGroupKey(InboxItem m) =>
    'place:${m.place?.trim().toLowerCase() ?? ''}';

/// Whether [key] belongs to a place group.
bool isPlaceGroupKey(String key) => key.startsWith('place:');

List<InboxGroup> _byPlace(Iterable<InboxItem> opened) {
  final sorted = opened.toList()
    ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
  final places = <String, List<InboxItem>>{};
  final none = <InboxItem>[];
  for (final m in sorted) {
    switch (placeGroupKey(m)) {
      case 'place:':
        none.add(m);
      case final key:
        (places[key] ??= []).add(m);
    }
  }
  return [
    for (final MapEntry(key: key, value: items) in places.entries)
      InboxGroup(
        key: key,
        label: PlaceGroupLabel(items.first.place!.trim()),
        year: items.first.scheduledFor.year,
        items: items,
      ),
    if (none.isNotEmpty)
      InboxGroup(
        key: 'place:',
        label: const NoPlaceGroupLabel(),
        year: none.first.scheduledFor.year,
        items: none,
      ),
  ];
}
