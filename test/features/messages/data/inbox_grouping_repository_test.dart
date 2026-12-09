import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';

void main() {
  InboxGroupingRepository repository() =>
      InboxGroupingRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('groups by year written, all at their default, at first', () async {
    final prefs = await repository().load();

    expect(prefs.grouping, InboxGrouping.yearWritten);
    expect(prefs.expanded, isEmpty);
  });

  test('remembers the grouping and expanded groups', () async {
    await repository().saveGrouping(InboxGrouping.place);
    await repository().saveExpanded({'written:2024': true, 'place:': false});

    final prefs = await repository().load();

    expect(prefs.grouping, InboxGrouping.place);
    expect(prefs.expanded, {'written:2024': true, 'place:': false});
  });

  for (final (name, stored) in [
    ('an unknown grouping', {'inbox_grouping': 'byMood'}),
    ('groups that are not JSON', {'inbox_expanded': '{'}),
    ('groups that are not flags', {'inbox_expanded': '{"written:2024":1}'}),
  ]) {
    test('$name is an app error', () async {
      FlutterSecureStorage.setMockInitialValues(stored);

      await expectLater(repository().load(), throwsA(isA<UnexpectedError>()));
    });
  }

  test('storage failures become app errors', () async {
    final broken = InboxGroupingRepository(_BrokenStorage());

    await expectLater(broken.load(), throwsA(isA<UnexpectedError>()));
    await expectLater(
      broken.saveGrouping(InboxGrouping.place),
      throwsA(isA<UnexpectedError>()),
    );
    await expectLater(
      broken.saveExpanded({}),
      throwsA(isA<UnexpectedError>()),
    );
  });
}

/// Storage where every call fails.
class _BrokenStorage implements FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) => Future.error(Exception('unavailable'));

  @override
  Future<void> write({
    required String key,
    required String? value,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) => Future.error(Exception('unavailable'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
