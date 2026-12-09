import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/available_message.dart';
import '../data/inbox_grouping_repository.dart';
import 'inbox.dart';
import 'inbox_groups.dart';

part 'inbox_grouping.g.dart';

/// How the Inbox groups opened letters, and which groups the user expanded
/// or collapsed. Choices that can't be read count as none made.
///
/// A place group's key holds the place, so it is forgotten once no opened
/// letter has that place, as when its letters are deleted: deleting a letter
/// leaves none of its place behind.
@Riverpod(keepAlive: true)
class InboxGroupingController extends _$InboxGroupingController {
  @override
  Future<InboxGroupingPrefs> build() async {
    ref.listen(availableMessagesProvider, (_, next) {
      if (next.value case final list?) _forgetGonePlaces(list);
    });
    final InboxGroupingPrefs prefs;
    try {
      prefs = await ref.watch(inboxGroupingRepositoryProvider).load();
    } on AppError {
      return (
        grouping: InboxGrouping.yearWritten,
        expanded: const <String, bool>{},
      );
    }
    final list = ref.read(availableMessagesProvider).value;
    if (list == null) return prefs;
    final kept = _withoutGonePlaces(prefs, list);
    if (!identical(kept, prefs)) await _saveQuietly(kept.expanded);
    return kept;
  }

  void _forgetGonePlaces(List<InboxItem> list) {
    final prefs = state.value;
    if (prefs == null) return;
    final kept = _withoutGonePlaces(prefs, list);
    if (identical(kept, prefs)) return;
    state = AsyncData(kept);
    _saveQuietly(kept.expanded);
  }

  /// A failure keeps the gone places stored until the list loads again.
  Future<void> _saveQuietly(Map<String, bool> expanded) async {
    try {
      await ref.read(inboxGroupingRepositoryProvider).saveExpanded(expanded);
    } on AppError {
      // Tried again on the next load.
    }
  }

  /// Applies [grouping] at once, then saves it. If saving fails it stays
  /// until the app closes and the [AppError] is thrown.
  Future<void> choose(InboxGrouping grouping) async {
    final prefs = state.value;
    if (prefs == null) return;
    state = AsyncData((grouping: grouping, expanded: prefs.expanded));
    await ref.read(inboxGroupingRepositoryProvider).saveGrouping(grouping);
  }

  /// Expands or collapses group [key] at once, then saves it. If saving
  /// fails it stays until the app closes and the [AppError] is thrown.
  Future<void> setExpanded(String key, bool expanded) async {
    final prefs = state.value;
    if (prefs == null) return;
    final all = {...prefs.expanded, key: expanded};
    state = AsyncData((grouping: prefs.grouping, expanded: all));
    await ref.read(inboxGroupingRepositoryProvider).saveExpanded(all);
  }
}

/// [prefs] without the place groups no opened letter in [list] has, or
/// [prefs] itself if there are none.
InboxGroupingPrefs _withoutGonePlaces(
  InboxGroupingPrefs prefs,
  List<InboxItem> list,
) {
  final places = {
    for (final m in list)
      if (!m.isNew) placeGroupKey(m),
  };
  bool gone(String key) => isPlaceGroupKey(key) && !places.contains(key);
  if (!prefs.expanded.keys.any(gone)) return prefs;
  return (
    grouping: prefs.grouping,
    expanded: {...prefs.expanded}..removeWhere((key, _) => gone(key)),
  );
}

/// Whether [group] is shown open: as the user left it, or by default only
/// from [currentYear] on.
bool isGroupExpanded(
  InboxGroupingPrefs prefs,
  InboxGroup group,
  int currentYear,
) => prefs.expanded[group.key] ?? group.expandedByDefault(currentYear);

/// The Inbox: new letters, newest first, then the opened ones in groups.
typedef InboxSections = ({List<InboxItem> fresh, List<InboxGroup> groups});

@riverpod
Future<InboxSections> inboxSections(Ref ref) async {
  final grouping = ref.watch(
    inboxGroupingControllerProvider.selectAsync((p) => p.grouping),
  );
  final messages = ref.watch(availableMessagesProvider.future);
  final list = await messages;
  return (
    fresh: [
      for (final m in list)
        if (m.isNew) m,
    ],
    groups: groupOpened(list.where((m) => !m.isNew), await grouping),
  );
}
