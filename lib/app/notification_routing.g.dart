// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_routing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens the letter whose notification the user tapped, both the one that
/// launched the app and any tapped while it runs, or the inbox if the
/// letter is gone. While the app is locked the letter waits for the unlock,
/// since showing it counts as opening it.

@ProviderFor(notificationRouting)
final notificationRoutingProvider = NotificationRoutingProvider._();

/// Opens the letter whose notification the user tapped, both the one that
/// launched the app and any tapped while it runs, or the inbox if the
/// letter is gone. While the app is locked the letter waits for the unlock,
/// since showing it counts as opening it.

final class NotificationRoutingProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Opens the letter whose notification the user tapped, both the one that
  /// launched the app and any tapped while it runs, or the inbox if the
  /// letter is gone. While the app is locked the letter waits for the unlock,
  /// since showing it counts as opening it.
  NotificationRoutingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationRoutingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationRoutingHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return notificationRouting(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$notificationRoutingHash() =>
    r'1303f0add33df7db025727c31fa3a9bf4d971e76';
