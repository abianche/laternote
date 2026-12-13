// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appLockRepository)
final appLockRepositoryProvider = AppLockRepositoryProvider._();

final class AppLockRepositoryProvider
    extends
        $FunctionalProvider<
          AppLockRepository,
          AppLockRepository,
          AppLockRepository
        >
    with $Provider<AppLockRepository> {
  AppLockRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockRepositoryHash();

  @$internal
  @override
  $ProviderElement<AppLockRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppLockRepository create(Ref ref) {
    return appLockRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockRepository>(value),
    );
  }
}

String _$appLockRepositoryHash() => r'ccad1d3e5dda7f186dd6d1dc2d93aef0dc1c0450';
