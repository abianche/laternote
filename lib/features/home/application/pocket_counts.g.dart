// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pocket_counts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pocketCounts)
final pocketCountsProvider = PocketCountsProvider._();

final class PocketCountsProvider
    extends $FunctionalProvider<PocketCounts, PocketCounts, PocketCounts>
    with $Provider<PocketCounts> {
  PocketCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pocketCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pocketCountsHash();

  @$internal
  @override
  $ProviderElement<PocketCounts> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PocketCounts create(Ref ref) {
    return pocketCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PocketCounts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PocketCounts>(value),
    );
  }
}

String _$pocketCountsHash() => r'a368c3bcaf7cb54327742f2f8541921b4fbe9f2c';
