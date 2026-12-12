import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';

void main() {
  TutorialRepository repository() =>
      TutorialRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('is not seen before it is marked', () async {
    expect(await repository().isSeen(), isFalse);
  });

  test('stays seen once marked', () async {
    await repository().markSeen();

    expect(await repository().isSeen(), isTrue);
  });

  test('the New message arrow stays dismissed once dismissed', () async {
    expect(await repository().isNewMessageHintDismissed(), isFalse);

    await repository().dismissNewMessageHint();

    expect(await repository().isNewMessageHintDismissed(), isTrue);
    expect(await repository().isSeen(), isFalse);
  });

  test('storage failures become app errors', () async {
    final broken = TutorialRepository(_BrokenStorage());

    await expectLater(
      broken.isNewMessageHintDismissed(),
      throwsA(isA<UnexpectedError>()),
    );
    await expectLater(
      broken.dismissNewMessageHint(),
      throwsA(isA<UnexpectedError>()),
    );

    await expectLater(broken.isSeen(), throwsA(isA<UnexpectedError>()));
    await expectLater(broken.markSeen(), throwsA(isA<UnexpectedError>()));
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
