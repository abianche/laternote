import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'inbox_grouping_repository.g.dart';

/// How the Inbox groups opened letters.
enum InboxGrouping { yearWritten, yearOpened, place }

/// The chosen grouping, and the groups the user expanded (true) or collapsed
/// (false), by group key. Groups not in [expanded] keep their default.
typedef InboxGroupingPrefs = ({
  InboxGrouping grouping,
  Map<String, bool> expanded,
});

/// Remembers on this device how the Inbox groups opened letters.
class InboxGroupingRepository {
  InboxGroupingRepository(this._storage);

  static const _groupingKey = 'inbox_grouping';
  static const _expandedKey = 'inbox_expanded';

  final FlutterSecureStorage _storage;

  /// The saved choices; by year written, with every group at its default,
  /// when none were made.
  Future<InboxGroupingPrefs> load() async {
    try {
      final grouping = await _storage.read(key: _groupingKey);
      final expanded = await _storage.read(key: _expandedKey);
      return (
        grouping: grouping == null
            ? InboxGrouping.yearWritten
            : InboxGrouping.values.byName(grouping),
        expanded: expanded == null
            ? <String, bool>{}
            : (jsonDecode(expanded) as Map<String, dynamic>)
                  .cast<String, bool>()
                  // Reads every value now, so a wrong type fails here.
                  .map(MapEntry.new),
      );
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

  Future<void> saveExpanded(Map<String, bool> expanded) async {
    try {
      await _storage.write(key: _expandedKey, value: jsonEncode(expanded));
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
