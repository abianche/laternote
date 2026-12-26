// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capsule_draft_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(capsuleDraftRepository)
final capsuleDraftRepositoryProvider = CapsuleDraftRepositoryProvider._();

final class CapsuleDraftRepositoryProvider
    extends
        $FunctionalProvider<
          CapsuleDraftRepository,
          CapsuleDraftRepository,
          CapsuleDraftRepository
        >
    with $Provider<CapsuleDraftRepository> {
  CapsuleDraftRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'capsuleDraftRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$capsuleDraftRepositoryHash();

  @$internal
  @override
  $ProviderElement<CapsuleDraftRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CapsuleDraftRepository create(Ref ref) {
    return capsuleDraftRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CapsuleDraftRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CapsuleDraftRepository>(value),
    );
  }
}

String _$capsuleDraftRepositoryHash() =>
    r'a7efac5d90908e540dba708cf73899ef46b69b79';
