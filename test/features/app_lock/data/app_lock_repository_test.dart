import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/app_lock/data/app_cover_api.g.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';
import 'package:local_auth/local_auth.dart';

void main() {
  late _FakeAuth auth;
  late _FakeCover cover;

  AppLockRepository repository([FlutterSecureStorage? storage]) =>
      AppLockRepository(storage ?? const FlutterSecureStorage(), auth, cover);

  const prompt = (title: 'App lock', reason: 'Unlock');

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    auth = _FakeAuth();
    cover = _FakeCover();
  });

  test('is off until turned on, and remembers both', () async {
    expect(await repository().loadEnabled(), isFalse);

    await repository().saveEnabled(enabled: true);
    expect(await repository().loadEnabled(), isTrue);

    await repository().saveEnabled(enabled: false);
    expect(await repository().loadEnabled(), isFalse);
  });

  test('storage failures become app errors', () async {
    final broken = repository(_BrokenStorage());

    await expectLater(broken.loadEnabled(), throwsA(isA<UnexpectedError>()));
    await expectLater(
      broken.saveEnabled(enabled: true),
      throwsA(isA<UnexpectedError>()),
    );
  });

  test('asks for biometrics with the device passcode as backup', () async {
    expect(await repository().unlock(prompt), UnlockResult.unlocked);
    expect(auth.reason, 'Unlock');
    expect(auth.biometricOnly, isFalse);

    auth.succeeds = false;
    expect(await repository().unlock(prompt), UnlockResult.cancelled);
  });

  for (final (code, result) in [
    (LocalAuthExceptionCode.noCredentialsSet, UnlockResult.noDeviceLock),
    (LocalAuthExceptionCode.userCanceled, UnlockResult.cancelled),
    (LocalAuthExceptionCode.systemCanceled, UnlockResult.cancelled),
    (LocalAuthExceptionCode.timeout, UnlockResult.cancelled),
  ]) {
    test('${code.name} counts as ${result.name}', () async {
      auth.error = LocalAuthException(code: code);

      expect(await repository().unlock(prompt), result);
    });
  }

  for (final error in [
    const LocalAuthException(code: LocalAuthExceptionCode.temporaryLockout),
    PlatformException(code: 'channel-error'),
  ]) {
    test('$error is an unlock error, never an unlock', () async {
      auth.error = error;

      await expectLater(
        repository().unlock(prompt),
        throwsA(isA<UnlockError>()),
      );
    });
  }

  test('tells whether the device has a lock', () async {
    expect(await repository().hasDeviceLock(), isTrue);

    auth.supported = false;
    expect(await repository().hasDeviceLock(), isFalse);

    auth.error = PlatformException(code: 'channel-error');
    await expectLater(
      repository().hasDeviceLock(),
      throwsA(isA<UnexpectedError>()),
    );
  });

  test('passes the cover on, with app errors', () async {
    await repository().setCovered(covered: true);
    await repository().uncover();
    expect(cover.calls, ['enabled: true', 'uncover']);

    cover.fails = true;
    await expectLater(
      repository().setCovered(covered: true),
      throwsA(isA<UnexpectedError>()),
    );
    await expectLater(
      repository().uncover(),
      throwsA(isA<UnexpectedError>()),
    );
  });
}

class _FakeAuth implements LocalAuthentication {
  bool succeeds = true;
  bool supported = true;
  Exception? error;
  String? reason;
  bool? biometricOnly;

  @override
  Future<bool> isDeviceSupported() async {
    if (error case final error?) throw error;
    return supported;
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    reason = localizedReason;
    this.biometricOnly = biometricOnly;
    if (error case final error?) throw error;
    return succeeds;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCover implements AppCoverHostApi {
  final calls = <String>[];
  bool fails = false;

  void _call(String name) {
    if (fails) throw PlatformException(code: 'channel-error');
    calls.add(name);
  }

  @override
  Future<void> setEnabled(bool enabled) async => _call('enabled: $enabled');

  @override
  Future<void> uncover() async => _call('uncover');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Storage where every call fails.
class _BrokenStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw Exception('unavailable');
}
