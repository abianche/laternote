import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/features/app_lock/application/app_lock.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';

import '../fake_app_lock_repository.dart';

void main() {
  const prompt = (title: 'App lock', reason: 'Unlock');

  late FakeAppLockRepository repository;
  late DateTime now;
  late ProviderContainer container;

  AppLock lock() => container.read(appLockProvider.notifier);
  AppLockStatus status() => container.read(appLockProvider).requireValue;

  Future<void> start(FakeAppLockRepository fake) async {
    repository = fake;
    container = ProviderContainer.test(
      overrides: [
        appLockRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    await container.read(appLockProvider.future);
  }

  /// Starts with the lock on and unlocks it.
  Future<void> startUnlocked() async {
    await start(FakeAppLockRepository(enabled: true));
    await lock().unlock(prompt);
    expect(status(), AppLockStatus.unlocked);
  }

  setUp(() => now = DateTime(2026, 12, 13, 12));

  test('starts open when off', () async {
    await start(FakeAppLockRepository());

    expect(status(), AppLockStatus.off);
    expect(repository.covered, isFalse);
  });

  test('starts locked and covered when on', () async {
    await start(FakeAppLockRepository(enabled: true));

    expect(status(), AppLockStatus.locked);
    expect(repository.covered, isTrue);
  });

  test('starts locked when the setting cannot be read', () async {
    await start(FakeAppLockRepository(failRead: true));

    expect(status(), AppLockStatus.locked);
  });

  test('a cancelled or failed unlock stays locked', () async {
    await start(FakeAppLockRepository(enabled: true));

    repository.result = UnlockResult.cancelled;
    await lock().unlock(prompt);
    expect(status(), AppLockStatus.locked);

    repository.error = const UnlockError();
    await expectLater(lock().unlock(prompt), throwsA(isA<UnlockError>()));
    expect(status(), AppLockStatus.locked);
  });

  for (final (name, away, expected) in [
    ('under the timeout', const Duration(seconds: 59), AppLockStatus.unlocked),
    ('at the timeout', appLockTimeout, AppLockStatus.locked),
    ('with the clock moved back', -appLockTimeout, AppLockStatus.locked),
  ]) {
    test('coming back $name is ${expected.name}', () async {
      await startUnlocked();

      lock().left();
      now = now.add(away);
      lock().returned();

      expect(status(), expected);
    });
  }

  test('time away does not add up over several returns', () async {
    await startUnlocked();

    for (var i = 0; i < 3; i++) {
      lock().left();
      now = now.add(const Duration(seconds: 40));
      lock().returned();
      now = now.add(const Duration(minutes: 5));
    }

    expect(status(), AppLockStatus.unlocked);
  });

  test('never locks when off', () async {
    await start(FakeAppLockRepository());

    lock().left();
    now = now.add(const Duration(days: 1));
    lock().returned();

    expect(status(), AppLockStatus.off);
  });

  group('whenOpen', () {
    test('completes at once when open', () async {
      await startUnlocked();

      await expectLater(lock().whenOpen(), completes);
    });

    test('waits for the unlock', () async {
      await start(FakeAppLockRepository(enabled: true));
      var opened = false;
      unawaited(lock().whenOpen().then((_) => opened = true));

      repository.result = UnlockResult.cancelled;
      await lock().unlock(prompt);
      await pumpEventQueue();
      expect(opened, isFalse);

      repository.result = UnlockResult.unlocked;
      await lock().unlock(prompt);
      await pumpEventQueue();
      expect(opened, isTrue);
    });

    test('locks first when asked after a long time away, before the app '
        'knows it is back', () async {
      await startUnlocked();
      lock().left();
      now = now.add(const Duration(minutes: 5));

      var opened = false;
      unawaited(lock().whenOpen().then((_) => opened = true));
      await pumpEventQueue();

      expect(status(), AppLockStatus.locked);
      expect(opened, isFalse);
    });
  });

  group('turning it on and off', () {
    test('needs a successful unlock each way', () async {
      await start(FakeAppLockRepository());

      repository.result = UnlockResult.cancelled;
      await lock().setEnabled(prompt, enabled: true);
      expect(status(), AppLockStatus.off);
      expect(repository.enabled, isFalse);

      repository.result = UnlockResult.unlocked;
      await lock().setEnabled(prompt, enabled: true);
      expect(status(), AppLockStatus.unlocked);
      expect(repository.enabled, isTrue);
      expect(repository.covered, isTrue);

      repository.result = UnlockResult.cancelled;
      await lock().setEnabled(prompt, enabled: false);
      expect(status(), AppLockStatus.unlocked);
      expect(repository.enabled, isTrue);

      repository.result = UnlockResult.unlocked;
      await lock().setEnabled(prompt, enabled: false);
      expect(status(), AppLockStatus.off);
      expect(repository.enabled, isFalse);
      expect(repository.covered, isFalse);
    });

    test('changes nothing when it cannot be saved', () async {
      await start(FakeAppLockRepository(failSave: true));

      await expectLater(
        lock().setEnabled(prompt, enabled: true),
        throwsA(isA<UnexpectedError>()),
      );

      expect(status(), AppLockStatus.off);
      expect(repository.covered, isFalse);
    });

    test('cannot be turned on without a device lock', () async {
      await start(FakeAppLockRepository(deviceLock: false));

      await lock().setEnabled(prompt, enabled: true);

      expect(status(), AppLockStatus.off);
      expect(repository.enabled, isFalse);
    });
  });

  group('a removed device lock', () {
    test('turns the lock off, and opens once that is read', () async {
      await start(FakeAppLockRepository(enabled: true, deviceLock: false));
      var opened = false;
      unawaited(lock().whenOpen().then((_) => opened = true));

      await lock().unlock(prompt);
      await pumpEventQueue();

      expect(status(), AppLockStatus.deviceLockRemoved);
      expect(repository.enabled, isFalse);
      expect(repository.covered, isFalse);
      expect(opened, isFalse);

      lock().acknowledgeRemoved();
      await pumpEventQueue();

      expect(status(), AppLockStatus.off);
      expect(opened, isTrue);
    });

    test('never locks the user out, even if that cannot be saved', () async {
      await start(
        FakeAppLockRepository(enabled: true, deviceLock: false, failSave: true),
      );

      await lock().unlock(prompt);
      lock().acknowledgeRemoved();

      expect(status(), AppLockStatus.off);
    });
  });

  group('confirmOwner', () {
    test('asks nothing when the lock is off', () async {
      await start(FakeAppLockRepository());

      expect(await lock().confirmOwner(prompt), isTrue);
      expect(repository.prompts, isEmpty);
    });

    test('goes ahead only after an unlock when it is on', () async {
      await startUnlocked();
      repository.result = UnlockResult.cancelled;
      expect(await lock().confirmOwner(prompt), isFalse);
      expect(status(), AppLockStatus.unlocked);

      repository.result = UnlockResult.unlocked;
      expect(await lock().confirmOwner(prompt), isTrue);
    });

    test('goes ahead and turns off once the device lock is gone', () async {
      await startUnlocked();
      repository.deviceLock = false;

      expect(await lock().confirmOwner(prompt), isTrue);
      expect(status(), AppLockStatus.deviceLockRemoved);
      expect(repository.enabled, isFalse);
    });
  });
}
