// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'giver_name_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(giverNameRepository)
final giverNameRepositoryProvider = GiverNameRepositoryProvider._();

final class GiverNameRepositoryProvider
    extends
        $FunctionalProvider<
          GiverNameRepository,
          GiverNameRepository,
          GiverNameRepository
        >
    with $Provider<GiverNameRepository> {
  GiverNameRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giverNameRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giverNameRepositoryHash();

  @$internal
  @override
  $ProviderElement<GiverNameRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GiverNameRepository create(Ref ref) {
    return giverNameRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GiverNameRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GiverNameRepository>(value),
    );
  }
}

String _$giverNameRepositoryHash() =>
    r'0abcd1f48f5fce9b5a4ca596017f1c3e64b18342';
