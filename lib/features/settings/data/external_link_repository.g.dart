// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'external_link_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(externalLinkRepository)
final externalLinkRepositoryProvider = ExternalLinkRepositoryProvider._();

final class ExternalLinkRepositoryProvider
    extends
        $FunctionalProvider<
          ExternalLinkRepository,
          ExternalLinkRepository,
          ExternalLinkRepository
        >
    with $Provider<ExternalLinkRepository> {
  ExternalLinkRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'externalLinkRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$externalLinkRepositoryHash();

  @$internal
  @override
  $ProviderElement<ExternalLinkRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExternalLinkRepository create(Ref ref) {
    return externalLinkRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExternalLinkRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExternalLinkRepository>(value),
    );
  }
}

String _$externalLinkRepositoryHash() =>
    r'8b038b276dd5bdca11d2b34ad8250a307fac93b4';
