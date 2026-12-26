// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guest_capsule.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The capsule collecting guests' letters, or null when there is none. Kept
/// on the device until it is sealed or discarded.

@ProviderFor(GuestCapsule)
final guestCapsuleProvider = GuestCapsuleProvider._();

/// The capsule collecting guests' letters, or null when there is none. Kept
/// on the device until it is sealed or discarded.
final class GuestCapsuleProvider
    extends $AsyncNotifierProvider<GuestCapsule, CapsuleDraft?> {
  /// The capsule collecting guests' letters, or null when there is none. Kept
  /// on the device until it is sealed or discarded.
  GuestCapsuleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'guestCapsuleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$guestCapsuleHash();

  @$internal
  @override
  GuestCapsule create() => GuestCapsule();
}

String _$guestCapsuleHash() => r'f6c87452144e8e38cc2b8ebaae911c1c7bd725db';

/// The capsule collecting guests' letters, or null when there is none. Kept
/// on the device until it is sealed or discarded.

abstract class _$GuestCapsule extends $AsyncNotifier<CapsuleDraft?> {
  FutureOr<CapsuleDraft?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<CapsuleDraft?>, CapsuleDraft?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CapsuleDraft?>, CapsuleDraft?>,
              AsyncValue<CapsuleDraft?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Seals the capsule: saves all its letters together, schedules their one
/// notification, backs them up, then forgets the capsule. Holds how it opens
/// once it is sealed.

@ProviderFor(SealCapsuleController)
final sealCapsuleControllerProvider = SealCapsuleControllerProvider._();

/// Seals the capsule: saves all its letters together, schedules their one
/// notification, backs them up, then forgets the capsule. Holds how it opens
/// once it is sealed.
final class SealCapsuleControllerProvider
    extends $AsyncNotifierProvider<SealCapsuleController, LetterOpening?> {
  /// Seals the capsule: saves all its letters together, schedules their one
  /// notification, backs them up, then forgets the capsule. Holds how it opens
  /// once it is sealed.
  SealCapsuleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sealCapsuleControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sealCapsuleControllerHash();

  @$internal
  @override
  SealCapsuleController create() => SealCapsuleController();
}

String _$sealCapsuleControllerHash() =>
    r'396b1a25ce95adc11f6c96a529a22fefa1dfe1a1';

/// Seals the capsule: saves all its letters together, schedules their one
/// notification, backs them up, then forgets the capsule. Holds how it opens
/// once it is sealed.

abstract class _$SealCapsuleController extends $AsyncNotifier<LetterOpening?> {
  FutureOr<LetterOpening?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LetterOpening?>, LetterOpening?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LetterOpening?>, LetterOpening?>,
              AsyncValue<LetterOpening?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
