import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/writing_prompts_repository.dart';

void main() {
  WritingPromptsRepository repository() =>
      WritingPromptsRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('prompts are on until turned off', () async {
    expect(await repository().load(), isTrue);
  });

  test('remembers turning them off and on again', () async {
    await repository().save(enabled: false);
    expect(await repository().load(), isFalse);

    await repository().save(enabled: true);
    expect(await repository().load(), isTrue);
  });

  test('an unknown stored value is an app error', () async {
    FlutterSecureStorage.setMockInitialValues({'writing_prompts': 'maybe'});

    await expectLater(repository().load(), throwsA(isA<UnexpectedError>()));
  });

  test('storage failures become app errors', () async {
    final broken = WritingPromptsRepository(_BrokenStorage());

    await expectLater(broken.load(), throwsA(isA<UnexpectedError>()));
    await expectLater(
      broken.save(enabled: false),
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
