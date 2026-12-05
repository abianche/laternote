// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'install_ready.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Completes once a fresh install has been cleaned up. Must finish before
/// anything reads secure storage. A failed check never keeps the app from
/// starting.

@ProviderFor(installReady)
final installReadyProvider = InstallReadyProvider._();

/// Completes once a fresh install has been cleaned up. Must finish before
/// anything reads secure storage. A failed check never keeps the app from
/// starting.

final class InstallReadyProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Completes once a fresh install has been cleaned up. Must finish before
  /// anything reads secure storage. A failed check never keeps the app from
  /// starting.
  InstallReadyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'installReadyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$installReadyHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return installReady(ref);
  }
}

String _$installReadyHash() => r'3c08255c9cb5683d9ab76c1ae0be173ec646a1df';
