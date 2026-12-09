import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';

/// In-memory [InboxGroupingRepository]. [grouping] and [expanded] are what
/// survives a restart; [failRead] and [failSave] make storage fail.
class FakeInboxGroupingRepository implements InboxGroupingRepository {
  FakeInboxGroupingRepository({
    this.grouping = InboxGrouping.yearWritten,
    Map<String, bool>? expanded,
    this.failRead = false,
    this.failSave = false,
  }) : expanded = expanded ?? {};

  InboxGrouping grouping;
  Map<String, bool> expanded;
  final bool failRead;
  bool failSave;

  @override
  Future<InboxGroupingPrefs> load() async {
    if (failRead) throw const UnexpectedError();
    return (grouping: grouping, expanded: {...expanded});
  }

  @override
  Future<void> saveGrouping(InboxGrouping grouping) async {
    if (failSave) throw const UnexpectedError();
    this.grouping = grouping;
  }

  @override
  Future<void> saveExpanded(Map<String, bool> expanded) async {
    if (failSave) throw const UnexpectedError();
    this.expanded = {...expanded};
  }
}
