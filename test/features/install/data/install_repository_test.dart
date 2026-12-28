import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/install/data/install_repository.dart';

void main() {
  late Directory support;
  const storage = FlutterSecureStorage();

  InstallRepository repository() =>
      InstallRepository(storage, () async => support);

  setUp(() async {
    final temp = await Directory.systemTemp.createTemp('install_test');
    support = Directory('${temp.path}/support');
    FlutterSecureStorage.setMockInitialValues({
      'tutorial_seen': 'true',
      'notifications_asked': 'true',
      'compose_draft': '{"body":"old"}',
    });
    addTearDown(() => temp.delete(recursive: true));
  });

  test('a fresh install clears what an earlier install left', () async {
    await repository().prepare();

    expect(await storage.readAll(), isEmpty);
    expect(File('${support.path}/installed').existsSync(), isTrue);
  });

  test('a later launch keeps secure storage', () async {
    await repository().prepare();
    await storage.write(key: 'tutorial_seen', value: 'true');

    await repository().prepare();

    expect(await storage.read(key: 'tutorial_seen'), 'true');
  });

  test('a later launch forgets which Inbox groups were open, places '
      'included', () async {
    await repository().prepare();
    await storage.write(key: 'inbox_expanded', value: '{"place:rome":true}');
    await storage.write(key: 'inbox_grouping', value: 'place');

    await repository().prepare();

    expect(await storage.readAll(), {'inbox_grouping': 'place'});
  });

  test('storage failures become app errors', () async {
    final broken = InstallRepository(_BrokenStorage(), () async => support);

    await expectLater(broken.prepare(), throwsA(isA<UnexpectedError>()));
    expect(File('${support.path}/installed').existsSync(), isFalse);
  });
}

/// Storage that can't be cleared.
class _BrokenStorage implements FlutterSecureStorage {
  @override
  Future<void> deleteAll({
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
