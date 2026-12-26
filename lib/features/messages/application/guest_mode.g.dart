// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guest_mode.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the phone is in guests' hands, to write letters for a capsule.
/// Until the owner ends it nothing else may be opened or told, so guests
/// don't come across the owner's letters.

@ProviderFor(GuestMode)
final guestModeProvider = GuestModeProvider._();

/// Whether the phone is in guests' hands, to write letters for a capsule.
/// Until the owner ends it nothing else may be opened or told, so guests
/// don't come across the owner's letters.
final class GuestModeProvider extends $NotifierProvider<GuestMode, bool> {
  /// Whether the phone is in guests' hands, to write letters for a capsule.
  /// Until the owner ends it nothing else may be opened or told, so guests
  /// don't come across the owner's letters.
  GuestModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'guestModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$guestModeHash();

  @$internal
  @override
  GuestMode create() => GuestMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$guestModeHash() => r'501020e6defc583b20effb8d5f357fb24b877f07';

/// Whether the phone is in guests' hands, to write letters for a capsule.
/// Until the owner ends it nothing else may be opened or told, so guests
/// don't come across the owner's letters.

abstract class _$GuestMode extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
