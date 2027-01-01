// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'flavor.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this is a build of the `development` flavor. False in production
/// and when the app is built with no flavor, as in tests.

@ProviderFor(isDevelopment)
final isDevelopmentProvider = IsDevelopmentProvider._();

/// Whether this is a build of the `development` flavor. False in production
/// and when the app is built with no flavor, as in tests.

final class IsDevelopmentProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this is a build of the `development` flavor. False in production
  /// and when the app is built with no flavor, as in tests.
  IsDevelopmentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isDevelopmentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isDevelopmentHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isDevelopment(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isDevelopmentHash() => r'8e514a4e62f3c73beb1e89ea522521d71693ea05';
