import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';

/// In-memory [InboxGroupingRepository]. [grouping] is what survives a
/// restart; [failRead] and [failSave] make storage fail.
class FakeInboxGroupingRepository implements InboxGroupingRepository {
  FakeInboxGroupingRepository({
    this.grouping = InboxGrouping.yearWritten,
    this.failRead = false,
    this.failSave = false,
  });

  InboxGrouping grouping;
  final bool failRead;
  bool failSave;

  @override
  Future<InboxGrouping> load() async {
    if (failRead) throw const UnexpectedError();
    return grouping;
  }

  @override
  Future<void> saveGrouping(InboxGrouping grouping) async {
    if (failSave) throw const UnexpectedError();
    this.grouping = grouping;
  }
}
