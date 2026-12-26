// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The optional lock that asks for the device's own unlock on launch and
/// after [appLockTimeout] in the background.

@ProviderFor(AppLock)
final appLockProvider = AppLockProvider._();

/// The optional lock that asks for the device's own unlock on launch and
/// after [appLockTimeout] in the background.
final class AppLockProvider
    extends $AsyncNotifierProvider<AppLock, AppLockStatus> {
  /// The optional lock that asks for the device's own unlock on launch and
  /// after [appLockTimeout] in the background.
  AppLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockHash();

  @$internal
  @override
  AppLock create() => AppLock();
}

String _$appLockHash() => r'cca44ab280014060b7cbade08e2c41a8b997ac13';

/// The optional lock that asks for the device's own unlock on launch and
/// after [appLockTimeout] in the background.

abstract class _$AppLock extends $AsyncNotifier<AppLockStatus> {
  FutureOr<AppLockStatus> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AppLockStatus>, AppLockStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AppLockStatus>, AppLockStatus>,
              AsyncValue<AppLockStatus>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the device has a passcode or biometrics, without which the lock
/// can't be turned on.

@ProviderFor(hasDeviceLock)
final hasDeviceLockProvider = HasDeviceLockProvider._();

/// Whether the device has a passcode or biometrics, without which the lock
/// can't be turned on.

final class HasDeviceLockProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the device has a passcode or biometrics, without which the lock
  /// can't be turned on.
  HasDeviceLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hasDeviceLockProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hasDeviceLockHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return hasDeviceLock(ref);
  }
}

String _$hasDeviceLockHash() => r'ba12f59e24d1a2a8414bae24dff637efef761b0b';
