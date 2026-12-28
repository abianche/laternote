import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/available_message.dart';
import '../data/inbox_grouping_repository.dart';
import 'inbox.dart';
import 'inbox_groups.dart';

part 'inbox_grouping.g.dart';

/// How the Inbox groups opened letters. A choice that can't be read counts
/// as none made.
@Riverpod(keepAlive: true)
class InboxGroupingController extends _$InboxGroupingController {
  @override
  Future<InboxGrouping> build() async {
    try {
      return await ref.watch(inboxGroupingRepositoryProvider).load();
    } on AppError {
      return InboxGrouping.yearWritten;
    }
  }

  /// Applies [grouping] at once, then saves it. If saving fails it stays
  /// until the app closes and the [AppError] is thrown.
  Future<void> choose(InboxGrouping grouping) async {
    state = AsyncData(grouping);
    await ref.read(inboxGroupingRepositoryProvider).saveGrouping(grouping);
  }
}

/// The Inbox: new letters, newest first, then the opened ones in groups.
typedef InboxSections = ({List<InboxItem> fresh, List<InboxGroup> groups});

@riverpod
Future<InboxSections> inboxSections(Ref ref) async {
  final grouping = ref.watch(inboxGroupingControllerProvider.future);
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
