// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_file_routing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Receives letter files opened with the app, the one that launched it and
/// any opened while it runs, and shows each letter that is added where it
/// now is: Sealed, or the Inbox if it is already ready. While the app is
/// locked letters are still added, so a second file doesn't replace the
/// first, but shown only after the unlock, and likewise while guests
/// have the phone.

@ProviderFor(letterFileRouting)
final letterFileRoutingProvider = LetterFileRoutingProvider._();

/// Receives letter files opened with the app, the one that launched it and
/// any opened while it runs, and shows each letter that is added where it
/// now is: Sealed, or the Inbox if it is already ready. While the app is
/// locked letters are still added, so a second file doesn't replace the
/// first, but shown only after the unlock, and likewise while guests
/// have the phone.

final class LetterFileRoutingProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Receives letter files opened with the app, the one that launched it and
  /// any opened while it runs, and shows each letter that is added where it
  /// now is: Sealed, or the Inbox if it is already ready. While the app is
  /// locked letters are still added, so a second file doesn't replace the
  /// first, but shown only after the unlock, and likewise while guests
  /// have the phone.
  LetterFileRoutingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterFileRoutingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterFileRoutingHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return letterFileRouting(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$letterFileRoutingHash() => r'fe820adac0843b1c74ab23f6cb99ef9108772b68';
