// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'install_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(installRepository)
final installRepositoryProvider = InstallRepositoryProvider._();

final class InstallRepositoryProvider
    extends
        $FunctionalProvider<
          InstallRepository,
          InstallRepository,
          InstallRepository
        >
    with $Provider<InstallRepository> {
  InstallRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'installRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$installRepositoryHash();

  @$internal
  @override
  $ProviderElement<InstallRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InstallRepository create(Ref ref) {
    return installRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InstallRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InstallRepository>(value),
    );
  }
}

String _$installRepositoryHash() => r'907bf38ffcc623e99061ee1db26e19225aaa1f1b';
