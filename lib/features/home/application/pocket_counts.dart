import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../messages/application/capsule_bundles.dart';
import '../../messages/application/inbox.dart';
import '../../messages/application/upcoming_messages.dart';
import '../../messages/data/capsule.dart';

part 'pocket_counts.g.dart';

/// How many letters home's pockets hold, a capsule counting as one: new ones
/// in the Inbox, and sealed ones. Null while unknown: before the list first
/// loads, or after it fails.
typedef PocketCounts = ({int? fresh, int? sealed});

@riverpod
PocketCounts pocketCounts(Ref ref) {
  int? count<T>(AsyncValue<List<T>> letters, Capsule? Function(T) capsuleOf) =>
      switch (letters) {
        AsyncValue(hasError: false, :final value?) => bundleCapsules(
          value,
          capsuleOf,
        ).length,
        _ => null,
      };

  return (
    fresh: count(
      ref
          .watch(availableMessagesProvider)
          .whenData((letters) => letters.where((m) => m.isNew).toList()),
      (m) => m.capsule,
    ),
    sealed: count(ref.watch(upcomingMessagesProvider), (m) => m.capsule),
  );
}
