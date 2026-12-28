import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'inbox_grouping_repository.g.dart';

/// How the Inbox groups opened letters.
enum InboxGrouping { yearWritten, yearOpened, place }

/// Remembers on this device how the Inbox groups opened letters.
class InboxGroupingRepository {
  InboxGroupingRepository(this._storage);

  static const _groupingKey = 'inbox_grouping';

  final FlutterSecureStorage _storage;

  /// The saved choice; by year written when none was made.
  Future<InboxGrouping> load() async {
    try {
      final grouping = await _storage.read(key: _groupingKey);
      return grouping == null
          ? InboxGrouping.yearWritten
          : InboxGrouping.values.byName(grouping);
    } on Object {
      throw const UnexpectedError();
    }
  }

  Future<void> saveGrouping(InboxGrouping grouping) async {
    try {
      await _storage.write(key: _groupingKey, value: grouping.name);
    } on Object {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
InboxGroupingRepository inboxGroupingRepository(Ref ref) =>
    InboxGroupingRepository(
      const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
    );
