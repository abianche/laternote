// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_action_routing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Offers the app icon's quick actions and opens the screen of each one
/// used, the one that launched the app and any used while it runs. Until
/// the first-launch tutorial is done with, home shows it and the screen
/// opens once it is.

@ProviderFor(quickActionRouting)
final quickActionRoutingProvider = QuickActionRoutingProvider._();

/// Offers the app icon's quick actions and opens the screen of each one
/// used, the one that launched the app and any used while it runs. Until
/// the first-launch tutorial is done with, home shows it and the screen
/// opens once it is.

final class QuickActionRoutingProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Offers the app icon's quick actions and opens the screen of each one
  /// used, the one that launched the app and any used while it runs. Until
  /// the first-launch tutorial is done with, home shows it and the screen
  /// opens once it is.
  QuickActionRoutingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickActionRoutingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickActionRoutingHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return quickActionRouting(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$quickActionRoutingHash() =>
    r'11cfdcec9c98e0c42838c6b6ee9b712a219fbf90';
