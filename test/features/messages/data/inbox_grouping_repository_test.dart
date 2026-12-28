import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';

void main() {
  InboxGroupingRepository repository() =>
      InboxGroupingRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('groups by year written at first', () async {
    expect(await repository().load(), InboxGrouping.yearWritten);
  });

  test('remembers the grouping', () async {
    await repository().saveGrouping(InboxGrouping.place);

    expect(await repository().load(), InboxGrouping.place);
  });

  test('an unknown grouping is an app error', () async {
    FlutterSecureStorage.setMockInitialValues({'inbox_grouping': 'byMood'});

    await expectLater(repository().load(), throwsA(isA<UnexpectedError>()));
  });

  test('storage failures become app errors', () async {
    final broken = InboxGroupingRepository(_BrokenStorage());

    await expectLater(broken.load(), throwsA(isA<UnexpectedError>()));
    await expectLater(
      broken.saveGrouping(InboxGrouping.place),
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
