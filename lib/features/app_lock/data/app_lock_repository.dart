import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import 'app_cover_api.g.dart';

part 'app_lock_repository.g.dart';

/// How asking for the device's own unlock went.
enum UnlockResult {
  unlocked,

  /// The user or the system dismissed the prompt.
  cancelled,

  /// The device has no passcode or biometrics to ask for.
  noDeviceLock,
}

/// What the system's unlock prompt says.
typedef UnlockPrompt = ({String title, String reason});

/// Remembers on this device whether the app lock is on, and is the only code
/// that asks for the device's own unlock and hides the app in the app
/// switcher (`pigeons/app_cover.dart`). Failures are rethrown as
/// [AppError]s.
class AppLockRepository {
  AppLockRepository(this._storage, this._auth, this._cover);

  static const _key = 'app_lock';

  final FlutterSecureStorage _storage;
  final LocalAuthentication _auth;
  final AppCoverHostApi _cover;

  Future<bool> loadEnabled() async {
    try {
      return await _storage.read(key: _key) == 'true';
    } on Object {
      throw const UnexpectedError();
    }
  }

  Future<void> saveEnabled({required bool enabled}) async {
    try {
      await _storage.write(key: _key, value: '$enabled');
    } on Object {
      throw const UnexpectedError();
    }
  }

  /// Whether the device has a passcode or biometrics to unlock with.
  Future<bool> hasDeviceLock() async {
    try {
      return await _auth.isDeviceSupported();
    } on Object {
      throw const UnexpectedError();
    }
  }

  /// Asks for biometrics, with the device passcode as backup.
  Future<UnlockResult> unlock(UnlockPrompt prompt) async {
    try {
      final unlocked = await _auth.authenticate(
        localizedReason: prompt.reason,
        authMessages: [
          // The hint is an extra line, in English unless it is left out.
          AndroidAuthMessages(signInTitle: prompt.title, signInHint: ''),
        ],
        // A recognized face is enough, without a tap to confirm.
        sensitiveTransaction: false,
      );
      return unlocked ? UnlockResult.unlocked : UnlockResult.cancelled;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet => UnlockResult.noDeviceLock,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout => UnlockResult.cancelled,
        _ => throw const UnlockError(),
      };
    } on Object {
      throw const UnlockError();
    }
  }

  /// Whether the app switcher shows a cover instead of the app.
  Future<void> setCovered({required bool covered}) async {
    try {
      await _cover.setEnabled(covered);
    } on PlatformException {
      throw const UnexpectedError();
    }
  }

  /// Takes the app switcher's cover off, once what is under it may be seen.
  Future<void> uncover() async {
    try {
      await _cover.uncover();
    } on PlatformException {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
AppLockRepository appLockRepository(Ref ref) => AppLockRepository(
  const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  ),
  LocalAuthentication(),
  AppCoverHostApi(),
);
