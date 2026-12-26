import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../data/app_lock_repository.dart';

part 'app_lock.g.dart';

enum AppLockStatus {
  /// The lock is turned off.
  off,

  /// The lock is on and the user has unlocked.
  unlocked,

  /// The lock is on and nothing may be shown.
  locked,

  /// The device has no unlock of its own any more, so the lock turned itself
  /// off; nothing is shown until the user has been told.
  deviceLockRemoved;

  /// Whether the app's content may be shown.
  bool get isOpen => this == off || this == unlocked;

  bool get isOn => this == unlocked || this == locked;
}

/// How long the app can be in the background before it locks.
const appLockTimeout = Duration(minutes: 1);

/// The optional lock that asks for the device's own unlock on launch and
/// after [appLockTimeout] in the background.
@Riverpod(keepAlive: true)
class AppLock extends _$AppLock {
  DateTime? _leftAt;
  Completer<void>? _opened;

  AppLockRepository get _repository => ref.read(appLockRepositoryProvider);

  @override
  Future<AppLockStatus> build() async {
    bool enabled;
    try {
      enabled = await _repository.loadEnabled();
    } on AppError {
      // It may be on, so ask: the device's own unlock always works.
      enabled = true;
    }
    if (!enabled) return AppLockStatus.off;
    await _setCovered(true);
    return AppLockStatus.locked;
  }

  /// Completes once the app's content may be shown.
  Future<void> whenOpen() async {
    await future;
    // A notification tap can arrive before the app knows it is back.
    _lockIfAwayTooLong();
    while (!state.requireValue.isOpen) {
      await (_opened ??= Completer()).future;
    }
  }

  /// The app went to the background.
  void left() => _leftAt = ref.read(clockProvider)();

  /// The app is coming back, before it draws anything.
  void returned() {
    _lockIfAwayTooLong();
    _leftAt = null;
  }

  /// Asks for the device's own unlock to open the app. If the device has none
  /// any more, the lock turns itself off.
  Future<void> unlock(UnlockPrompt prompt) async {
    switch (await _repository.unlock(prompt)) {
      case UnlockResult.unlocked:
        _set(AppLockStatus.unlocked);
      case UnlockResult.cancelled:
        break;
      case UnlockResult.noDeviceLock:
        await _removed();
    }
  }

  /// Asks for the device's own unlock before something only the owner may do,
  /// if the lock is on. Returns whether to go ahead, which a cancelled prompt
  /// doesn't. If the device has no unlock any more, the lock turns itself off
  /// and there is nothing left to ask.
  Future<bool> confirmOwner(UnlockPrompt prompt) async {
    if (!(await future).isOn) return true;
    switch (await _repository.unlock(prompt)) {
      case UnlockResult.unlocked:
        return true;
      case UnlockResult.cancelled:
        return false;
      case UnlockResult.noDeviceLock:
        await _removed();
        return true;
    }
  }

  /// The user has read that the lock turned itself off.
  void acknowledgeRemoved() => _set(AppLockStatus.off);

  /// Turns the lock on or off after a successful unlock; a cancelled one
  /// changes nothing.
  Future<void> setEnabled(UnlockPrompt prompt, {required bool enabled}) async {
    switch (await _repository.unlock(prompt)) {
      case UnlockResult.unlocked:
        await _repository.saveEnabled(enabled: enabled);
        await _setCovered(enabled);
        _set(enabled ? AppLockStatus.unlocked : AppLockStatus.off);
      case UnlockResult.cancelled:
        break;
      case UnlockResult.noDeviceLock:
        ref.invalidate(hasDeviceLockProvider);
        if (!enabled) await _removed();
    }
  }

  void _lockIfAwayTooLong() {
    final leftAt = _leftAt;
    if (leftAt == null || state.value != AppLockStatus.unlocked) return;
    final away = ref.read(clockProvider)().difference(leftAt);
    // A clock moved back doesn't say how long it was.
    if (away >= appLockTimeout || away.isNegative) _set(AppLockStatus.locked);
  }

  Future<void> _removed() async {
    try {
      await _repository.saveEnabled(enabled: false);
    } on AppError {
      // Still on next time, when the same happens again.
    }
    await _setCovered(false);
    _set(AppLockStatus.deviceLockRemoved);
  }

  Future<void> _setCovered(bool covered) async {
    try {
      await _repository.setCovered(covered: covered);
    } on AppError {
      // The lock itself works without the app switcher's cover.
    }
  }

  void _set(AppLockStatus status) {
    state = AsyncData(status);
    if (status.isOpen) {
      _opened?.complete();
      _opened = null;
    }
  }
}

/// Whether the device has a passcode or biometrics, without which the lock
/// can't be turned on.
@riverpod
Future<bool> hasDeviceLock(Ref ref) =>
    ref.watch(appLockRepositoryProvider).hasDeviceLock();
